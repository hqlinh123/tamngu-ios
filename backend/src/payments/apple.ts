import { BadRequestException, Body, Controller, HttpCode, Injectable, Module, Post, ServiceUnavailableException, UseGuards } from '@nestjs/common';
import { IsString, MaxLength, MinLength } from 'class-validator';
import { X509Certificate, verify as cryptoVerify } from 'crypto';
import { readFileSync } from 'fs';
import { PrismaService } from '../prisma/prisma.service';
import { Public } from '../common/auth';
import { PlansModule, PlansService } from '../plans/plans';
import { AppAuthGuard, AppAuthModule, AppPrincipal, CurrentUser, userView } from '../app-auth/app-auth';

export class AppleTransactionDto {
  /** Transaction.jwsRepresentation từ StoreKit 2 */
  @IsString() @MinLength(20) @MaxLength(20_000) signedTransaction: string;
}

export interface AppleTransaction {
  transactionId: string; originalTransactionId: string; bundleId: string; productId: string;
  purchaseDate: number; expiresDate?: number; revocationDate?: number; type: string; environment: string;
  price?: number; currency?: string;
}

const b64url = (s: string) => Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64');

/** Đọc chứng chỉ gốc Apple Root CA - G3 (tải từ apple.com/certificateauthority), PEM hoặc DER */
export function loadRoot(path: string) {
  return new X509Certificate(readFileSync(path));
}

/**
 * Xác thực JWS do App Store ký: chuỗi chứng chỉ x5c phải nối về đúng chứng chỉ gốc Apple đã tin cậy,
 * còn hạn, và chữ ký ES256 của lá hợp lệ. Trả về nội dung giao dịch.
 */
export function verifyAppleJws(jws: string, root: X509Certificate, now = new Date()): AppleTransaction {
  const parts = jws.split('.');
  if (parts.length !== 3) throw new Error('JWS sai định dạng');
  const header = JSON.parse(b64url(parts[0]).toString('utf8')) as { alg?: string; x5c?: string[] };
  if (header.alg !== 'ES256' || !Array.isArray(header.x5c) || header.x5c.length < 3) throw new Error('Thiếu chuỗi chứng chỉ');
  const chain = header.x5c.map((c) => new X509Certificate(Buffer.from(c, 'base64')));
  const [leaf, intermediate, top] = chain;
  if (!top.raw.equals(root.raw)) throw new Error('Chứng chỉ gốc không phải của Apple');
  for (const c of chain) {
    if (new Date(c.validFrom) > now || new Date(c.validTo) < now) throw new Error('Chứng chỉ hết hạn');
  }
  if (!intermediate.verify(top.publicKey) || !leaf.verify(intermediate.publicKey)) throw new Error('Chuỗi chứng chỉ không hợp lệ');
  if (!intermediate.ca || !intermediate.checkIssued(top) || !leaf.checkIssued(intermediate)) throw new Error('Chuỗi chứng chỉ không hợp lệ');
  const ok = cryptoVerify('sha256', Buffer.from(`${parts[0]}.${parts[1]}`), { key: leaf.publicKey, dsaEncoding: 'ieee-p1363' }, b64url(parts[2]));
  if (!ok) throw new Error('Chữ ký không hợp lệ');
  return JSON.parse(b64url(parts[1]).toString('utf8')) as AppleTransaction;
}

@Injectable()
export class AppleService {
  private root?: X509Certificate;
  constructor(private readonly prisma: PrismaService, private readonly plans: PlansService) {}

  private trustedRoot() {
    if (this.root) return this.root;
    const path = process.env.APPLE_ROOT_CA_PATH;
    if (!path) throw new ServiceUnavailableException('Máy chủ chưa cấu hình xác thực App Store');
    return (this.root = loadRoot(path));
  }

  async verify(user: AppPrincipal, jws: string) {
    let tx: AppleTransaction;
    try { tx = verifyAppleJws(jws, this.trustedRoot()); } catch (e) {
      if (e instanceof ServiceUnavailableException) throw e;
      throw new BadRequestException(`Giao dịch không hợp lệ: ${(e as Error).message}`);
    }
    const bundleId = process.env.APPLE_BUNDLE_ID ?? 'vn.tamngu.TamNgu';
    if (tx.bundleId !== bundleId) throw new BadRequestException('Giao dịch không thuộc ứng dụng này');
    if (tx.environment !== 'Production' && process.env.APPLE_ALLOW_SANDBOX !== '1') throw new BadRequestException('Giao dịch thử nghiệm không được chấp nhận');
    // Gói đã ngừng bán vẫn được công nhận cho người đã mua
    const products = await this.plans.knownIds();
    if (!products.includes(tx.productId)) throw new BadRequestException('Sản phẩm không phải gói Premium');
    if (tx.revocationDate) throw new BadRequestException('Giao dịch đã được hoàn tiền');
    // Gói không tự gia hạn / trọn đời: không có expiresDate → 100 năm
    const until = new Date(tx.expiresDate ?? Date.now() + 100 * 365 * 86400_000);
    if (until < new Date()) throw new BadRequestException('Gói đã hết hạn');

    const amount = tx.currency === 'VND' && typeof tx.price === 'number' ? Math.round(tx.price / 1000) : 0;
    const externalRef = `apple:${tx.transactionId}`;
    const isNew = await this.prisma.$transaction(async (db) => {
      const seen = await db.payment.findUnique({ where: { externalRef } });
      if (seen && seen.userId !== user.id) throw new BadRequestException('Giao dịch đã gắn với tài khoản khác');
      if (!seen) await db.payment.create({ data: { userId: user.id, provider: 'appstore', productId: tx.productId, amount, externalRef } });
      const u = await db.appUser.findUniqueOrThrow({ where: { id: user.id } });
      const newer = !u.premiumUntil || u.premiumUntil <= until;
      await db.appUser.update({ where: { id: user.id }, data: { plan: 'PREMIUM', premiumUntil: newer ? until : u.premiumUntil,
        ...(newer ? { premiumProductId: tx.productId } : {}) } });
      return !seen;
    });
    if (isNew) await this.prisma.event.create({ data: { deviceId: `user:${user.id}`, userId: user.id, name: 'purchase', props: { productId: tx.productId } } });
    return userView(await this.prisma.appUser.findUniqueOrThrow({ where: { id: user.id } }));
  }
}

@Public()
@UseGuards(AppAuthGuard)
@Controller('me/purchases')
export class AppleController {
  constructor(private readonly apple: AppleService) {}
  @Post('apple') @HttpCode(200)
  verify(@CurrentUser() u: AppPrincipal, @Body() dto: AppleTransactionDto) { return this.apple.verify(u, dto.signedTransaction); }
}

@Module({ imports: [AppAuthModule, PlansModule], controllers: [AppleController], providers: [AppleService] })
export class AppleModule {}
