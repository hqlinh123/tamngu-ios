import { Body, Controller, Get, HttpCode, Injectable, Module, Post, Query, Res } from '@nestjs/common';
import { Type } from 'class-transformer';
import { ArrayMaxSize, IsArray, IsDate, IsIn, IsObject, IsOptional, IsString, MaxLength, MinLength, ValidateNested } from 'class-validator';
import type { Response } from 'express';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { Public } from '../common/auth';
import { ReleasesModule, ReleasesService } from '../releases/releases';
import { PlansModule, PlansService } from '../plans/plans';
import { SettingsModule, SettingsService } from '../settings/settings';

export const EVENT_NAMES = ['app_open', 'signup', 'lesson_start', 'lesson_complete', 'lesson_abandon', 'purchase', 'review_complete', 'game_play'] as const;

export class EventDto {
  @IsIn(EVENT_NAMES as unknown as string[]) name: string;
  @Type(() => Date) @IsDate() at: Date;
  @IsOptional() @IsString() @MaxLength(80) lessonId?: string;
  @IsOptional() @IsObject() props?: Record<string, unknown>;
}
export class EventBatchDto {
  @IsString() @MinLength(8) @MaxLength(80) deviceId: string;
  @IsOptional() @IsString() userId?: string;
  @IsArray() @ArrayMaxSize(200) @ValidateNested({ each: true }) @Type(() => EventDto) events: EventDto[];
}

@Injectable()
export class EventsService {
  constructor(private readonly prisma: PrismaService) {}
  async ingest(dto: EventBatchDto) {
    const now = Date.now();
    // Bỏ sự kiện có giờ máy lệch quá xa (tương lai > 1 ngày hoặc cũ > 60 ngày)
    const valid = dto.events.filter((e) => e.at.getTime() < now + 86_400_000 && e.at.getTime() > now - 60 * 86_400_000);
    await this.prisma.event.createMany({
      data: valid.map((e) => ({
        deviceId: dto.deviceId, userId: dto.userId ?? null, name: e.name, lessonId: e.lessonId ?? null,
        props: e.props ? (e.props as Prisma.InputJsonValue) : Prisma.JsonNull, createdAt: e.at,
      })),
    });
    if (dto.userId) {
      await this.prisma.appUser.updateMany({ where: { id: dto.userId }, data: { lastActiveAt: new Date() } });
    }
    return { accepted: valid.length };
  }
}

/** API công khai cho app iOS */
@Public()
@Controller()
export class AppApiController {
  constructor(private readonly releases: ReleasesService, private readonly events: EventsService, private readonly settings: SettingsService,
              private readonly plans: PlansService) {}

  /** Nội dung khoá học mới nhất. Truyền ?since=<phiên bản app đang có> để nhận 204 khi không có gì mới. */
  @Get('content/latest')
  async latest(@Query('since') since: string | undefined, @Res({ passthrough: true }) res: Response) {
    const r = await this.releases.latest();
    if (since && Number(since) >= r.version) { res.status(204); return; }
    res.setHeader('Cache-Control', 'public, max-age=300');
    return r.snapshot;
  }

  @Get('config')
  async config() {
    const s = await this.settings.all();
    // Mã gói đang bán, theo thứ tự trang Gói Premium
    const premiumProducts = (await this.plans.catalog()).plans.map((p) => p.id);
    return { aiFreeTurnsPerDay: s.aiFreeTurnsPerDay, dailyGoalOptions: s.dailyGoalOptions, premiumProducts,
             maintenanceMessage: s.maintenanceMessage, minAppVersion: s.minAppVersion, supportEmail: s.supportEmail,
             reminderTemplates: s.reminderTemplates, reminderDefaults: s.reminderDefaults };
  }

  @Post('events') @HttpCode(202)
  ingest(@Body() dto: EventBatchDto) { return this.events.ingest(dto); }
}

@Module({ imports: [ReleasesModule, SettingsModule, PlansModule], controllers: [AppApiController], providers: [EventsService] })
export class AppApiModule {}
