import {
  BadRequestException, Body, CanActivate, ConflictException, Controller, ExecutionContext, ForbiddenException, HttpCode,
  Injectable, Module, Post, Req, UnauthorizedException, createParamDecorator,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { IsEmail, IsIn, IsInt, IsOptional, IsString, Matches, Max, MaxLength, Min, MinLength } from 'class-validator';
import { Transform } from 'class-transformer';
import { AppUser } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { randomInt, createHash, timingSafeEqual } from 'crypto';
import type { Request } from 'express';
import { PrismaService } from '../prisma/prisma.service';
import { Public } from '../common/auth';
import { RateLimiter } from '../common/rate-limit';
import { Mailer } from '../common/mailer';

export interface AppPrincipal { id: string; email: string }

/** Người học đang gọi API (do AppAuthGuard gắn vào request) */
export const CurrentUser = createParamDecorator((_: unknown, ctx: ExecutionContext): AppPrincipal =>
  ctx.switchToHttp().getRequest<Request & { appUser: AppPrincipal }>().appUser);

/** Bảo vệ API của người học. Dùng cùng @Public() để bỏ qua guard quản trị. */
@Injectable()
export class AppAuthGuard implements CanActivate {
  constructor(private readonly jwt: JwtService, private readonly prisma: PrismaService) {}
  async canActivate(ctx: ExecutionContext) {
    const req = ctx.switchToHttp().getRequest<Request & { appUser?: AppPrincipal }>();
    const header = req.headers.authorization ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : undefined;
    if (!token) throw new UnauthorizedException('Chưa đăng nhập');
    let payload: { sub: string; typ?: string; ver?: number };
    try { payload = await this.jwt.verifyAsync(token); } catch { throw new UnauthorizedException('Phiên đăng nhập đã hết hạn'); }
    if (payload.typ !== 'app') throw new UnauthorizedException('Token không hợp lệ');
    const user = await this.prisma.appUser.findUnique({ where: { id: payload.sub }, select: { id: true, email: true, tokenVersion: true, blocked: true } });
    if (!user || user.tokenVersion !== payload.ver) throw new UnauthorizedException('Phiên đăng nhập đã hết hạn');
    if (user.blocked) throw new ForbiddenException('Tài khoản đã bị khoá. Liên hệ hỗ trợ để biết thêm chi tiết.');
    req.appUser = { id: user.id, email: user.email };
    return true;
  }
}

const lower = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim().toLowerCase() : value);

export class SignUpDto {
  @IsString() @MinLength(1) @MaxLength(60) name: string;
  @Transform(lower) @IsEmail() @MaxLength(120) email: string;
  @IsString() @MinLength(8) @MaxLength(100) password: string;
  @IsOptional() @IsInt() @Min(5) @Max(120) dailyGoalMinutes?: number;
  @IsOptional() @IsIn(['en', 'ja', 'zh'], { each: true }) languages?: ('en' | 'ja' | 'zh')[];
}
export class SignInDto {
  @Transform(lower) @IsEmail() email: string;
  @IsString() @MinLength(1) @MaxLength(100) password: string;
}
export class EmailDto { @Transform(lower) @IsEmail() email: string }
export class ResetPasswordDto {
  @Transform(lower) @IsEmail() email: string;
  @Matches(/^\d{6}$/, { message: 'Mã gồm 6 chữ số' }) code: string;
  @IsString() @MinLength(8) @MaxLength(100) newPassword: string;
}

/** Dữ liệu tài khoản gửi về app */
export function userView(u: AppUser) {
  const premiumActive = u.plan === 'PREMIUM' && (!u.premiumUntil || u.premiumUntil > new Date());
  return {
    id: u.id, name: u.name, email: u.email, createdAt: u.createdAt.toISOString(),
    isPremium: premiumActive, premiumUntil: u.premiumUntil?.toISOString() ?? null, premiumProductId: premiumActive ? u.premiumProductId : null,
    streakDays: u.streakDays, masteredWords: u.masteredWords, totalXp: u.totalXp,
    dailyGoalMinutes: u.dailyGoalMinutes, languages: u.languages, referralCode: u.referralCode,
    progressVersion: u.progressVersion,
  };
}

const sha = (s: string) => createHash('sha256').update(s).digest('hex');
const DUMMY_HASH = '$2a$10$CwTycUXWue0Thq9StjUM0uJ8.6Qx5Yk3vDZbXl3s1zV7d1dQ1n2Gq';

@Injectable()
export class AppAuthService {
  private signInLimiter = new RateLimiter(10, 15 * 60_000);
  private resetLimiter = new RateLimiter(3, 15 * 60_000);
  private signUpLimiter = new RateLimiter(10, 60 * 60_000);

  constructor(private readonly prisma: PrismaService, private readonly jwt: JwtService, private readonly mailer: Mailer) {}

  private async session(u: AppUser) {
    const accessToken = await this.jwt.signAsync({ sub: u.id, typ: 'app', ver: u.tokenVersion }, { expiresIn: '60d' });
    return { accessToken, user: userView(u) };
  }

  async signUp(dto: SignUpDto, ip: string) {
    this.signUpLimiter.hit(ip);
    const exists = await this.prisma.appUser.findUnique({ where: { email: dto.email } });
    if (exists) throw new ConflictException('Email này đã có tài khoản. Hãy đăng nhập.');
    const passwordHash = await bcrypt.hash(dto.password, 10);
    const data = { name: dto.name.trim(), passwordHash, dailyGoalMinutes: dto.dailyGoalMinutes ?? 20, languages: dto.languages ?? ['en' as const] };
    const user = await this.prisma.appUser.create({ data: { ...data, email: dto.email } });
    await this.prisma.event.create({ data: { deviceId: `user:${user.id}`, userId: user.id, name: 'signup' } });
    return this.session(user);
  }

  async signIn(dto: SignInDto, ip: string) {
    this.signInLimiter.hit(`${ip}|${dto.email}`);
    const user = await this.prisma.appUser.findUnique({ where: { email: dto.email } });
    const ok = await bcrypt.compare(dto.password, user?.passwordHash ?? DUMMY_HASH);
    if (!user || !user.passwordHash || !ok) throw new UnauthorizedException('Email hoặc mật khẩu không đúng');
    if (user.blocked) throw new ForbiddenException('Tài khoản đã bị khoá. Liên hệ hỗ trợ để biết thêm chi tiết.');
    this.signInLimiter.reset(`${ip}|${dto.email}`);
    const updated = await this.prisma.appUser.update({ where: { id: user.id }, data: { lastActiveAt: new Date() } });
    return this.session(updated);
  }

  /** Luôn trả lời giống nhau dù email có tồn tại hay không, để không lộ ai đã đăng ký */
  async sendResetCode(email: string, ip: string) {
    this.resetLimiter.hit(`${ip}|${email}`);
    const user = await this.prisma.appUser.findUnique({ where: { email } });
    if (!user || !user.passwordHash || user.blocked) return;
    const code = String(randomInt(0, 1_000_000)).padStart(6, '0');
    await this.prisma.passwordReset.create({ data: { userId: user.id, codeHash: sha(`${user.id}:${code}`), expiresAt: new Date(Date.now() + 15 * 60_000) } });
    await this.mailer.send(email, 'Mã đặt lại mật khẩu Tam Ngữ',
      `Mã đặt lại mật khẩu của bạn là ${code}. Mã có hiệu lực trong 15 phút.\nNếu bạn không yêu cầu, hãy bỏ qua thư này.`);
  }

  async resetPassword(dto: ResetPasswordDto) {
    const user = await this.prisma.appUser.findUnique({ where: { email: dto.email } });
    const invalid = new BadRequestException('Mã không đúng hoặc đã hết hạn');
    if (!user) throw invalid;
    const reset = await this.prisma.passwordReset.findFirst({
      where: { userId: user.id, usedAt: null, expiresAt: { gt: new Date() } }, orderBy: { createdAt: 'desc' },
    });
    if (!reset || reset.attempts >= 5) throw invalid;
    const a = Buffer.from(reset.codeHash), b = Buffer.from(sha(`${user.id}:${dto.code}`));
    if (a.length !== b.length || !timingSafeEqual(a, b)) {
      await this.prisma.passwordReset.update({ where: { id: reset.id }, data: { attempts: { increment: 1 } } });
      throw invalid;
    }
    await this.prisma.$transaction([
      this.prisma.passwordReset.update({ where: { id: reset.id }, data: { usedAt: new Date() } }),
      // Đổi mật khẩu → đăng xuất mọi thiết bị
      this.prisma.appUser.update({ where: { id: user.id }, data: { passwordHash: await bcrypt.hash(dto.newPassword, 10), tokenVersion: { increment: 1 } } }),
    ]);
  }
}

const clientIp = (req: Request) => req.ip ?? 'unknown';

@Public()
@Controller('auth')
export class AppAuthController {
  constructor(private readonly auth: AppAuthService) {}
  @Post('sign-up') signUp(@Body() dto: SignUpDto, @Req() req: Request) { return this.auth.signUp(dto, clientIp(req)); }
  @Post('sign-in') @HttpCode(200) signIn(@Body() dto: SignInDto, @Req() req: Request) { return this.auth.signIn(dto, clientIp(req)); }
  @Post('reset-code') @HttpCode(204) async resetCode(@Body() dto: EmailDto, @Req() req: Request) { await this.auth.sendResetCode(dto.email, clientIp(req)); }
  @Post('reset-password') @HttpCode(204) async reset(@Body() dto: ResetPasswordDto) { await this.auth.resetPassword(dto); }
}

@Module({ controllers: [AppAuthController], providers: [AppAuthService, AppAuthGuard, Mailer], exports: [AppAuthGuard, Mailer] })
export class AppAuthModule {}
