import {
  BadRequestException, Body, ConflictException, Controller, Delete, Get, HttpCode, Injectable, Module, Patch, Put, UnauthorizedException, UseGuards,
} from '@nestjs/common';
import { IsIn, IsInt, IsObject, IsOptional, IsString, Max, MaxLength, Min, MinLength } from 'class-validator';
import { Prisma } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../prisma/prisma.service';
import { Public } from '../common/auth';
import { vnWeekKey } from '../common/vn-time';
import { AppAuthGuard, AppAuthModule, AppPrincipal, CurrentUser, userView } from '../app-auth/app-auth';
import { ProgressJson, progressStats } from './progress-stats';

export class UpdateMeDto {
  @IsOptional() @IsString() @MinLength(1) @MaxLength(60) name?: string;
  @IsOptional() @IsInt() @Min(5) @Max(120) dailyGoalMinutes?: number;
  @IsOptional() @IsIn(['en', 'ja', 'zh'], { each: true }) languages?: ('en' | 'ja' | 'zh')[];
}
export class PutProgressDto {
  /** Phiên bản app đã đọc lần cuối; khác bản trên máy chủ → 409, app tải về gộp rồi gửi lại */
  @IsInt() @Min(0) baseVersion: number;
  @IsObject() progress: Record<string, unknown>;
}
export class DeleteMeDto { @IsString() @MinLength(1) password: string }

const MAX_PROGRESS_BYTES = 2_000_000;

@Injectable()
export class MeService {
  constructor(private readonly prisma: PrismaService) {}

  private async user(id: string) {
    const u = await this.prisma.appUser.findUnique({ where: { id } });
    if (!u) throw new UnauthorizedException();
    return u;
  }

  async me(id: string) {
    const u = await this.prisma.appUser.update({ where: { id }, data: { lastActiveAt: new Date() } });
    return userView(u);
  }

  async update(id: string, dto: UpdateMeDto) {
    return userView(await this.prisma.appUser.update({ where: { id }, data: dto }));
  }

  async getProgress(id: string) {
    const u = await this.user(id);
    return { version: u.progressVersion, progress: u.progress ?? null };
  }

  async putProgress(id: string, dto: PutProgressDto) {
    if (Buffer.byteLength(JSON.stringify(dto.progress)) > MAX_PROGRESS_BYTES) throw new BadRequestException('Dữ liệu tiến độ quá lớn');
    const stats = progressStats(dto.progress as ProgressJson);
    const p = dto.progress as ProgressJson;
    const languages = Array.isArray(p.languages) ? p.languages.filter((l): l is 'en' | 'ja' | 'zh' => ['en', 'ja', 'zh'].includes(l)) : undefined;
    // Cập nhật có điều kiện theo phiên bản: hai máy gửi cùng lúc thì một máy nhận 409
    const res = await this.prisma.appUser.updateMany({
      where: { id, progressVersion: dto.baseVersion },
      data: {
        progress: dto.progress as Prisma.InputJsonValue, progressVersion: { increment: 1 },
        totalXp: stats.totalXp, streakDays: stats.streakDays, masteredWords: stats.masteredWords,
        weekXp: stats.weekXp, weekKey: vnWeekKey(), lastActiveAt: new Date(),
        ...(languages?.length ? { languages } : {}),
        ...(typeof p.dailyGoalMinutes === 'number' && p.dailyGoalMinutes >= 5 && p.dailyGoalMinutes <= 120 ? { dailyGoalMinutes: Math.round(p.dailyGoalMinutes) } : {}),
      },
    });
    const u = await this.user(id);
    if (res.count === 0) throw new ConflictException({ message: 'Tiến độ trên máy chủ mới hơn', version: u.progressVersion });
    return { version: u.progressVersion, user: userView(u) };
  }

  /** Top 20 XP tuần này (giờ Việt Nam) + vị trí của tôi */
  async leaderboard(id: string) {
    const weekKey = vnWeekKey();
    const top = await this.prisma.appUser.findMany({
      where: { weekKey, weekXp: { gt: 0 }, blocked: false }, orderBy: [{ weekXp: 'desc' }, { createdAt: 'asc' }],
      take: 20, select: { id: true, name: true, weekXp: true },
    });
    const me = await this.user(id);
    const myXp = me.weekKey === weekKey ? me.weekXp : 0;
    const entries = top.map((u, i) => ({ rank: i + 1, name: u.name, xp: u.weekXp, isMe: u.id === id }));
    if (!entries.some((e) => e.isMe)) {
      const ahead = await this.prisma.appUser.count({ where: { weekKey, weekXp: { gt: myXp }, blocked: false } });
      entries.push({ rank: ahead + 1, name: me.name, xp: myXp, isMe: true });
    }
    return { week: weekKey, entries };
  }

  async payments(id: string) {
    const rows = await this.prisma.payment.findMany({ where: { userId: id }, orderBy: { createdAt: 'desc' }, take: 100 });
    return rows.map((p) => ({ id: p.id, provider: p.provider, productId: p.productId, amount: p.amount, status: p.status, createdAt: p.createdAt.toISOString() }));
  }

  async bookings(id: string) {
    const rows = await this.prisma.booking.findMany({
      where: { userId: id, OR: [{ status: { not: 'PENDING' } }, { expiresAt: { gt: new Date() } }] },
      orderBy: { startsAt: 'desc' }, take: 50, include: { tutor: { select: { id: true, name: true, language: true } } },
    });
    return rows.map((b) => ({ id: b.id, tutor: b.tutor, startsAt: b.startsAt.toISOString(), status: b.status, amount: b.amount, method: b.method }));
  }

  /** Xoá tài khoản (App Store yêu cầu có chức năng này): xoá hồ sơ, tiến độ, lịch học, lịch sử giao dịch; sự kiện thống kê giữ lại nhưng bỏ liên kết với người dùng */
  async remove(id: string, password: string) {
    const u = await this.user(id);
    if (!u.passwordHash || !(await bcrypt.compare(password, u.passwordHash))) throw new UnauthorizedException('Mật khẩu không đúng');
    await this.prisma.event.updateMany({ where: { userId: id }, data: { userId: null } });
    await this.prisma.appUser.delete({ where: { id } });
  }
}

@Public()
@UseGuards(AppAuthGuard)
@Controller()
export class MeController {
  constructor(private readonly me: MeService) {}
  @Get('me') get(@CurrentUser() u: AppPrincipal) { return this.me.me(u.id); }
  @Patch('me') update(@CurrentUser() u: AppPrincipal, @Body() dto: UpdateMeDto) { return this.me.update(u.id, dto); }
  @Delete('me') @HttpCode(204) async remove(@CurrentUser() u: AppPrincipal, @Body() dto: DeleteMeDto) { await this.me.remove(u.id, dto.password); }
  @Get('me/progress') progress(@CurrentUser() u: AppPrincipal) { return this.me.getProgress(u.id); }
  @Put('me/progress') put(@CurrentUser() u: AppPrincipal, @Body() dto: PutProgressDto) { return this.me.putProgress(u.id, dto); }
  @Get('me/payments') payments(@CurrentUser() u: AppPrincipal) { return this.me.payments(u.id); }
  @Get('me/bookings') bookings(@CurrentUser() u: AppPrincipal) { return this.me.bookings(u.id); }
  @Get('leaderboard') leaderboard(@CurrentUser() u: AppPrincipal) { return this.me.leaderboard(u.id); }
}

@Module({ imports: [AppAuthModule], controllers: [MeController], providers: [MeService] })
export class MeModule {}
