import {
  BadRequestException, Body, ConflictException, Controller, Get, HttpCode, Injectable, Logger, Module, NotFoundException, Param,
  Post, Query, Req, Res, ServiceUnavailableException, UseGuards,
} from '@nestjs/common';
import { IsIn, IsOptional, IsString, Matches } from 'class-validator';
import { Prisma } from '@prisma/client';
import type { Request, Response } from 'express';
import { PrismaService } from '../prisma/prisma.service';
import { Public } from '../common/auth';
import { isoWeekday, vnDateTime, vnDayKey } from '../common/vn-time';
import { AppAuthGuard, AppAuthModule, AppPrincipal, CurrentUser } from '../app-auth/app-auth';
import {
  GatewayOrder, Method, MomoIpn, gatewayConfig, momoCreate, momoVerifyIpn, vnpayPayUrl, vnpayVerify, zaloCreate, zaloVerifyCallback,
} from './gateways';

export class CreateBookingDto {
  @IsString() tutorId: string;
  @Matches(/^\d{4}-\d{2}-\d{2}$/) day: string;
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/) time: string;
  @IsIn(['momo', 'zalopay', 'vnpay', 'card']) method: Method;
}
class SlotQuery { @Matches(/^\d{4}-\d{2}-\d{2}$/) day: string }
class TutorQuery { @IsOptional() @IsIn(['en', 'ja', 'zh']) language?: 'en' | 'ja' | 'zh' }

/** Phải đặt trước giờ học ít nhất 2 tiếng, tối đa 30 ngày */
const LEAD_MS = 2 * 3600_000;
const HORIZON_DAYS = 30;
const HOLD_MS = 15 * 60_000;

export const tutorView = (t: { id: string; name: string; initial: string; language: string; headline: string; tags: string[]; rating: number; priceVnd: number; sessionMinutes: number }) => ({
  id: t.id, name: t.name, initial: t.initial, language: t.language, headline: t.headline, tags: t.tags, rating: t.rating,
  priceVnd: t.priceVnd, sessionMinutes: t.sessionMinutes,
});

@Injectable()
export class BookingService {
  private readonly log = new Logger('Booking');
  constructor(private readonly prisma: PrismaService) {}

  async tutors(language?: 'en' | 'ja' | 'zh') {
    const rows = await this.prisma.tutor.findMany({ where: { active: true, ...(language ? { language } : {}) }, orderBy: [{ rating: 'desc' }, { name: 'asc' }] });
    return rows.map(tutorView);
  }

  async tutor(id: string) {
    const t = await this.prisma.tutor.findFirst({ where: { id, active: true } });
    if (!t) throw new NotFoundException('Không tìm thấy giáo viên');
    return tutorView(t);
  }

  private times(availability: Prisma.JsonValue, day: string): string[] {
    const map = (availability && typeof availability === 'object' && !Array.isArray(availability) ? availability : {}) as Record<string, unknown>;
    const list = map[String(isoWeekday(day))];
    return Array.isArray(list) ? list.filter((x): x is string => typeof x === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(x)).sort() : [];
  }

  private takenFilter(now: Date) {
    return { OR: [{ status: { in: ['PAID' as const, 'DONE' as const] } }, { status: 'PENDING' as const, expiresAt: { gt: now } }] };
  }

  async slots(tutorId: string, day: string) {
    const t = await this.prisma.tutor.findFirst({ where: { id: tutorId, active: true } });
    if (!t) throw new NotFoundException('Không tìm thấy giáo viên');
    const now = new Date();
    const times = this.times(t.availability, day);
    if (!times.length) return [];
    const from = vnDateTime(day, '00:00'), to = new Date(from.getTime() + 86400_000);
    const taken = await this.prisma.booking.findMany({ where: { tutorId, startsAt: { gte: from, lt: to }, ...this.takenFilter(now) }, select: { startsAt: true } });
    const takenSet = new Set(taken.map((b) => b.startsAt.getTime()));
    const horizon = now.getTime() + HORIZON_DAYS * 86400_000;
    return times.map((time) => {
      const at = vnDateTime(day, time).getTime();
      return { time, available: at >= now.getTime() + LEAD_MS && at <= horizon && !takenSet.has(at) };
    });
  }

  async create(user: AppPrincipal, dto: CreateBookingDto, ip: string, baseUrl: string) {
    const slots = await this.slots(dto.tutorId, dto.day);
    if (!slots.some((s) => s.time === dto.time && s.available)) throw new ConflictException('Giờ này không còn trống, vui lòng chọn giờ khác');
    const tutor = await this.prisma.tutor.findUniqueOrThrow({ where: { id: dto.tutorId } });
    const startsAt = vnDateTime(dto.day, dto.time);
    const cfg = gatewayConfig();

    // Khoá theo giáo viên + giờ để hai người không đặt trùng cùng lúc
    const booking = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${`${dto.tutorId}|${startsAt.toISOString()}`}))`;
      const clash = await tx.booking.count({ where: { tutorId: dto.tutorId, startsAt, ...this.takenFilter(new Date()) } });
      if (clash) throw new ConflictException('Giờ này vừa có người đặt, vui lòng chọn giờ khác');
      return tx.booking.create({
        data: { tutorId: dto.tutorId, userId: user.id, startsAt, amount: tutor.priceVnd, method: dto.method, expiresAt: new Date(Date.now() + HOLD_MS) },
      });
    });

    const order: GatewayOrder = {
      orderRef: booking.orderRef, amount: booking.amount, ip,
      info: `Tam Ngu hoc 1-1 ${tutor.name} ${dto.day} ${dto.time}`,
      returnUrl: `${baseUrl}/v1/payments/return?booking=${booking.id}`,
      ipnUrl: `${baseUrl}/v1/payments/${dto.method === 'card' ? 'vnpay' : dto.method}/ipn`,
    };
    try {
      let paymentUrl: string;
      if (cfg.sandbox) {
        await this.markPaid(booking.orderRef, booking.amount, dto.method, `sandbox:${booking.orderRef}`);
        paymentUrl = `tamngu://payment-result?booking=${booking.id}&status=paid`;
      } else if (dto.method === 'momo' && cfg.momo) paymentUrl = await momoCreate(cfg.momo, order);
      else if (dto.method === 'zalopay' && cfg.zalopay) paymentUrl = await zaloCreate(cfg.zalopay, order);
      else if ((dto.method === 'vnpay' || dto.method === 'card') && cfg.vnpay) paymentUrl = vnpayPayUrl(cfg.vnpay, order, dto.method === 'vnpay' ? 'VNPAYQR' : undefined);
      else throw new ServiceUnavailableException('Phương thức thanh toán này chưa được bật');
      return { bookingId: booking.id, paymentUrl, expiresAt: booking.expiresAt?.toISOString() };
    } catch (e) {
      // Không tạo được đơn ở cổng → nhả giờ học ngay
      await this.prisma.booking.update({ where: { id: booking.id }, data: { status: 'CANCELLED' } });
      if (e instanceof ServiceUnavailableException) throw e;
      this.log.error(`Tạo đơn thanh toán thất bại: ${(e as Error).message}`);
      throw new ServiceUnavailableException('Không kết nối được cổng thanh toán, vui lòng thử lại');
    }
  }

  /** Ghi nhận thanh toán thành công (gọi từ IPN). Chạy lại nhiều lần vẫn chỉ ghi một lần. */
  async markPaid(orderRef: string, amount: number, provider: string, externalRef: string): Promise<'ok' | 'not_found' | 'bad_amount' | 'duplicate'> {
    return this.prisma.$transaction(async (tx) => {
      const b = await tx.booking.findUnique({ where: { orderRef } });
      if (!b) return 'not_found';
      if (b.amount !== amount) return 'bad_amount';
      if (b.status === 'PAID' || b.status === 'DONE') return 'duplicate';
      await tx.booking.update({ where: { id: b.id }, data: { status: 'PAID', paidAt: new Date(), expiresAt: null } });
      await tx.payment.create({ data: { userId: b.userId, provider, productId: `tutor:${b.tutorId}`, amount, externalRef, bookingId: b.id } });
      return 'ok';
    });
  }

  async status(user: AppPrincipal, id: string) {
    const b = await this.prisma.booking.findFirst({ where: { id, userId: user.id }, include: { tutor: { select: { id: true, name: true, language: true } } } });
    if (!b) throw new NotFoundException();
    const expired = b.status === 'PENDING' && b.expiresAt && b.expiresAt < new Date();
    return { id: b.id, status: expired ? 'CANCELLED' : b.status, startsAt: b.startsAt.toISOString(), amount: b.amount, method: b.method, tutor: b.tutor, day: vnDayKey(b.startsAt) };
  }
}

const baseUrl = (req: Request) => process.env.PUBLIC_BASE_URL ?? `${req.protocol}://${req.get('host')}`;

@Public()
@Controller()
export class BookingController {
  constructor(private readonly booking: BookingService) {}

  @Get('tutors') tutors(@Query() q: TutorQuery) { return this.booking.tutors(q.language); }
  @Get('tutors/:id') tutor(@Param('id') id: string) { return this.booking.tutor(id); }
  @Get('tutors/:id/slots') slots(@Param('id') id: string, @Query() q: SlotQuery) { return this.booking.slots(id, q.day); }

  @UseGuards(AppAuthGuard) @Post('bookings')
  create(@CurrentUser() u: AppPrincipal, @Body() dto: CreateBookingDto, @Req() req: Request) {
    return this.booking.create(u, dto, req.ip ?? '127.0.0.1', baseUrl(req));
  }
  @UseGuards(AppAuthGuard) @Get('bookings/:id') status(@CurrentUser() u: AppPrincipal, @Param('id') id: string) { return this.booking.status(u, id); }
}

/** Cổng thanh toán gọi về (không có token — xác thực bằng chữ ký) */
@Public()
@Controller('payments')
export class PaymentCallbackController {
  private readonly log = new Logger('PaymentIPN');
  constructor(private readonly booking: BookingService) {}

  @Get('vnpay/ipn')
  async vnpay(@Query() q: Record<string, string>) {
    const cfg = gatewayConfig().vnpay;
    if (!cfg || !vnpayVerify(cfg, q)) return { RspCode: '97', Message: 'Invalid signature' };
    if (q.vnp_ResponseCode !== '00' || q.vnp_TransactionStatus !== '00') return { RspCode: '00', Message: 'Confirm Success' };
    const r = await this.booking.markPaid(q.vnp_TxnRef, Number(q.vnp_Amount) / 100, 'vnpay', `vnpay:${q.vnp_TransactionNo}`);
    return { ok: { RspCode: '00', Message: 'Confirm Success' }, duplicate: { RspCode: '02', Message: 'Order already confirmed' },
      not_found: { RspCode: '01', Message: 'Order not found' }, bad_amount: { RspCode: '04', Message: 'Invalid amount' } }[r];
  }

  @Post('momo/ipn') @HttpCode(204)
  async momo(@Body() b: MomoIpn) {
    const cfg = gatewayConfig().momo;
    if (!cfg || !momoVerifyIpn(cfg, b)) { this.log.warn('MoMo IPN sai chữ ký'); throw new BadRequestException(); }
    if (Number(b.resultCode) === 0) await this.booking.markPaid(b.orderId, Number(b.amount), 'momo', `momo:${b.transId}`);
  }

  @Post('zalopay/callback') @HttpCode(200)
  async zalo(@Body() b: { data: string; mac: string }) {
    const cfg = gatewayConfig().zalopay;
    if (!cfg || !zaloVerifyCallback(cfg, b?.data, b?.mac)) return { return_code: -1, return_message: 'mac not equal' };
    const data = JSON.parse(b.data) as { app_trans_id: string; amount: number; zp_trans_id: number | string };
    const orderRef = data.app_trans_id.slice(data.app_trans_id.indexOf('_') + 1);
    await this.booking.markPaid(orderRef, Number(data.amount), 'zalopay', `zalopay:${data.zp_trans_id}`);
    return { return_code: 1, return_message: 'success' };
  }

  /** Trình duyệt quay về sau khi thanh toán → mở lại app */
  @Get('return')
  back(@Query('booking') booking: string, @Res() res: Response) {
    const id = /^[a-z0-9]{10,40}$/i.test(booking ?? '') ? booking : '';
    res.redirect(302, `tamngu://payment-result?booking=${id}`);
  }
}

@Module({ imports: [AppAuthModule], controllers: [BookingController, PaymentCallbackController], providers: [BookingService], exports: [BookingService] })
export class BookingModule {}
