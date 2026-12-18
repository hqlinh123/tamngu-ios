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
  /** Mẫu câu thông báo nhắc học — sửa ở trang Thông báo nhắc học */
  reminderTemplates: {
    mainStudy: { title: 'Đến giờ học rồi!', body: 'Còn {phut} phút cho mục tiêu hôm nay. Bài tiếp theo: {bai}.' },
    dueReview: { title: '{the} thẻ sắp quên', body: 'Ôn vài phút bây giờ để nhớ lâu hơn.' },
    quickWords: { title: 'Từ mới: {tu}', body: '{doc} · {nghia} · {tam_ngu}' },
    streakGuard: { title: 'Giữ chuỗi {chuoi} ngày nhé', body: 'Hôm nay bạn chưa học. Chỉ cần 5 phút trước 24:00.' },
    lockScreenWord: { title: '{tu} · {nghia}', body: '{tam_ngu}' },
  },
  /** Cài đặt nhắc học mặc định cho người mới (weekdays: 1 = Chủ Nhật, 2 = Thứ Hai … 7 = Thứ Bảy) */
  reminderDefaults: [
    { kind: 'mainStudy', isOn: true, hour: 20, minute: 0, weekdays: [2, 3, 4, 5, 6] },
    { kind: 'dueReview', isOn: true, hour: 19, minute: 0, weekdays: [1, 2, 3, 4, 5, 6, 7], minDueCards: 10 },
    { kind: 'quickWords', isOn: true, hour: 8, minute: 0, weekdays: [1, 2, 3, 4, 5, 6, 7], times: [480, 750, 1290] },
    { kind: 'streakGuard', isOn: true, hour: 22, minute: 0, weekdays: [1, 2, 3, 4, 5, 6, 7] },
    { kind: 'lockScreenWord', isOn: false, hour: 9, minute: 0, weekdays: [1, 2, 3, 4, 5, 6, 7], everyHours: 2 },
    { kind: 'quietHours', isOn: true, hour: 23, minute: 0, weekdays: [1, 2, 3, 4, 5, 6, 7], endHour: 7, endMinute: 0 },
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
  set(@CurrentAdmin() by: AdminPrincipal, @Param('key') key: string, @Body() dto: SettingValueDto) {
    // Các cài đặt có cấu trúc phải đi qua trang riêng (có kiểm tra dữ liệu)
    if (['reminderTemplates', 'reminderDefaults', 'premiumBenefits'].includes(key)) throw new BadRequestException(`Sửa "${key}" ở trang riêng của nó`);
    return this.settings.set(by, key, dto.value);
  }
}

@Module({ controllers: [SettingsController], providers: [SettingsService], exports: [SettingsService] })
export class SettingsModule {}
