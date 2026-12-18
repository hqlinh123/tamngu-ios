import { BadRequestException, Body, Controller, Get, Injectable, Module, Put } from '@nestjs/common';
import { IsArray, IsObject } from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';
import { SettingsModule, SettingsService } from '../settings/settings';

/**
 * Nhắc học: thông báo do iPhone tự đặt (chạy cả khi không có mạng). Máy chủ / trang quản trị quyết định
 * câu chữ thông báo và cài đặt mặc định cho người mới; cài đặt riêng của từng người đồng bộ trong tiến độ học.
 */
export const REMINDER_KINDS = ['mainStudy', 'dueReview', 'quickWords', 'streakGuard', 'lockScreenWord', 'quietHours'] as const;
export const TEMPLATE_KINDS = REMINDER_KINDS.filter((k) => k !== 'quietHours');
export const PLACEHOLDERS = ['phut', 'bai', 'the', 'chuoi', 'tu', 'doc', 'nghia', 'tam_ngu'];

export class TemplatesDto { @IsObject() templates: Record<string, { title: string; body: string }> }
export class DefaultsDto { @IsArray() defaults: Record<string, unknown>[] }

type Template = { title: string; body: string };

export function validateTemplates(input: Record<string, unknown>): Record<string, Template> {
  const out: Record<string, Template> = {};
  for (const [kind, raw] of Object.entries(input)) {
    if (!(TEMPLATE_KINDS as readonly string[]).includes(kind)) throw new BadRequestException(`Không có loại nhắc "${kind}"`);
    const t = raw as Partial<Template>;
    const title = typeof t?.title === 'string' ? t.title.trim() : '';
    const body = typeof t?.body === 'string' ? t.body.trim() : '';
    if (!title || title.length > 60) throw new BadRequestException(`Tiêu đề "${kind}" cần 1–60 ký tự`);
    if (body.length > 180) throw new BadRequestException(`Nội dung "${kind}" tối đa 180 ký tự`);
    const unknown = [...`${title} ${body}`.matchAll(/\{([^}]*)\}/g)].map((m) => m[1]).filter((p) => !PLACEHOLDERS.includes(p));
    if (unknown.length) throw new BadRequestException(`Biến không hợp lệ: ${[...new Set(unknown)].map((u) => `{${u}}`).join(', ')}`);
    out[kind] = { title, body };
  }
  return out;
}

const int = (v: unknown, min: number, max: number) => typeof v === 'number' && Number.isInteger(v) && v >= min && v <= max;

export function validateDefaults(list: Record<string, unknown>[]) {
  const seen = new Set<string>();
  return list.map((r) => {
    const kind = String(r.kind);
    if (!(REMINDER_KINDS as readonly string[]).includes(kind)) throw new BadRequestException(`Không có loại nhắc "${kind}"`);
    if (seen.has(kind)) throw new BadRequestException(`Loại nhắc "${kind}" bị lặp`);
    seen.add(kind);
    if (typeof r.isOn !== 'boolean' || !int(r.hour, 0, 23) || !int(r.minute, 0, 59)) throw new BadRequestException(`Giờ của "${kind}" không hợp lệ`);
    const weekdays = Array.isArray(r.weekdays) ? r.weekdays : [];
    if (!weekdays.every((d) => int(d, 1, 7))) throw new BadRequestException(`Ngày trong tuần của "${kind}" phải từ 1 (CN) đến 7 (T7)`);
    const out: Record<string, unknown> = { kind, isOn: r.isOn, hour: r.hour, minute: r.minute, weekdays: [...new Set(weekdays as number[])].sort() };
    if (kind === 'quietHours') {
      if (!int(r.endHour, 0, 23) || !int(r.endMinute ?? 0, 0, 59)) throw new BadRequestException('Giờ kết thúc không làm phiền không hợp lệ');
      out.endHour = r.endHour; out.endMinute = r.endMinute ?? 0;
    }
    if (kind === 'quickWords') {
      const times = Array.isArray(r.times) ? r.times : [];
      if (times.length < 1 || times.length > 6 || !times.every((t) => int(t, 0, 1439))) throw new BadRequestException('Luyện từ nhanh cần 1–6 mốc giờ');
      out.times = [...new Set(times as number[])].sort((a, b) => a - b);
    }
    if (kind === 'dueReview') { if (!int(r.minDueCards ?? 10, 1, 100)) throw new BadRequestException('Số thẻ tối thiểu từ 1 đến 100'); out.minDueCards = r.minDueCards ?? 10; }
    if (kind === 'lockScreenWord') { if (!int(r.everyHours ?? 2, 1, 6)) throw new BadRequestException('Khoảng cách từ 1 đến 6 giờ'); out.everyHours = r.everyHours ?? 2; }
    return out;
  });
}

@Injectable()
export class RemindersService {
  constructor(private readonly prisma: PrismaService, private readonly settings: SettingsService) {}

  /** Người học đã lưu cài đặt nhắc (đồng bộ trong tiến độ) — bao nhiêu người bật từng loại, giờ học chính phổ biến */
  async stats() {
    const rows = await this.prisma.$queryRaw<{ kind: string; on: boolean; hour: number; n: number }[]>`
      SELECT r->>'kind' AS kind, (r->>'isOn')::boolean AS "on", (r->>'hour')::int AS hour, count(*)::int AS n
      FROM "AppUser" u, jsonb_array_elements(u.progress->'reminders') r
      WHERE jsonb_typeof(u.progress->'reminders') = 'array'
      GROUP BY 1, 2, 3`;
    const [{ saved, total }] = await this.prisma.$queryRaw<{ saved: number; total: number }[]>`
      SELECT count(*) FILTER (WHERE jsonb_typeof(progress->'reminders') = 'array')::int AS saved,
             count(*) FILTER (WHERE progress IS NOT NULL)::int AS total
      FROM "AppUser"`;
    const enabled = Object.fromEntries(REMINDER_KINDS.map((k) => [k, rows.filter((r) => r.kind === k && r.on).reduce((s, r) => s + r.n, 0)]));
    const studyHours = Array.from({ length: 24 }, (_, h) => ({
      hour: h, users: rows.filter((r) => r.kind === 'mainStudy' && r.on && r.hour === h).reduce((s, r) => s + r.n, 0),
    }));
    return { usersWithProgress: total, usersWithReminders: saved, enabled, studyHours };
  }

  async get() {
    const s = await this.settings.all();
    return { templates: s.reminderTemplates, defaults: s.reminderDefaults, placeholders: PLACEHOLDERS, stats: await this.stats() };
  }

  async setTemplates(by: AdminPrincipal, input: Record<string, unknown>) {
    const current = (await this.settings.all()).reminderTemplates as Record<string, Template>;
    const merged = { ...current, ...validateTemplates(input) };
    await this.settings.set(by, 'reminderTemplates', merged);
    return merged;
  }

  async setDefaults(by: AdminPrincipal, list: Record<string, unknown>[]) {
    const clean = validateDefaults(list);
    await this.settings.set(by, 'reminderDefaults', clean);
    return clean;
  }
}

@Controller('admin/reminders')
export class RemindersController {
  constructor(private readonly reminders: RemindersService) {}
  @Get() get() { return this.reminders.get(); }
  @Put('templates') templates(@CurrentAdmin() by: AdminPrincipal, @Body() dto: TemplatesDto) { return this.reminders.setTemplates(by, dto.templates); }
  @Put('defaults') defaults(@CurrentAdmin() by: AdminPrincipal, @Body() dto: DefaultsDto) { return this.reminders.setDefaults(by, dto.defaults); }
}

@Module({ imports: [SettingsModule], controllers: [RemindersController], providers: [RemindersService] })
export class RemindersModule {}
