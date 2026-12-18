import { BadRequestException, Body, Controller, Get, Injectable, Module, Param, Put } from '@nestjs/common';
import { IsDefined } from 'class-validator';
import { AdminRole, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin, Roles } from '../common/auth';

/** Cấu hình app có thể đổi từ trang quản trị mà không cần phát hành bản mới */
export const DEFAULT_SETTINGS: Record<string, unknown> = {
  aiFreeTurnsPerDay: 5,
  dailyGoalOptions: [10, 20, 30],
  /** Quyền lợi Premium hiển thị trên màn mua gói (sửa ở trang Gói Premium) */
  premiumBenefits: [
    'Học không giới hạn cả 3 ngôn ngữ',
    'Gia sư AI và AI đóng vai không giới hạn',
    'Bộ từ vựng tự làm mới mỗi ngày',
    'Học offline, không quảng cáo',
  ],
  maintenanceMessage: '',
  minAppVersion: '1.0.0',
  supportEmail: 'hotro@tamngu.vn',
};

export class SettingValueDto {
  @IsDefined() value: unknown;
}

@Injectable()
export class SettingsService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  async all() {
    const rows = await this.prisma.setting.findMany();
    return { ...DEFAULT_SETTINGS, ...Object.fromEntries(rows.map((r) => [r.key, r.value])) };
  }

  async set(by: AdminPrincipal, key: string, value: unknown) {
    if (!(key in DEFAULT_SETTINGS)) throw new BadRequestException(`Không có cài đặt "${key}"`);
    const expected = typeof DEFAULT_SETTINGS[key];
    const actual = Array.isArray(DEFAULT_SETTINGS[key]) ? (Array.isArray(value) ? 'object' : typeof value) : typeof value;
    if (actual !== expected) throw new BadRequestException(`Giá trị của "${key}" phải là ${expected}`);
    await this.prisma.setting.upsert({ where: { key }, create: { key, value: value as Prisma.InputJsonValue }, update: { value: value as Prisma.InputJsonValue } });
    await this.audit.log(by.id, 'update', 'setting', key, { value });
    return this.all();
  }
}

@Controller('admin/settings')
export class SettingsController {
  constructor(private readonly settings: SettingsService) {}
  @Get() all() { return this.settings.all(); }
  @Put(':key') @Roles(AdminRole.OWNER, AdminRole.EDITOR)
  set(@CurrentAdmin() by: AdminPrincipal, @Param('key') key: string, @Body() dto: SettingValueDto) { return this.settings.set(by, key, dto.value); }
}

@Module({ controllers: [SettingsController], providers: [SettingsService], exports: [SettingsService] })
export class SettingsModule {}
