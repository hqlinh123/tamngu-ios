import { Controller, Get, Injectable, Module, Query } from '@nestjs/common';
import { Type } from 'class-transformer';
import { IsIn, IsOptional } from 'class-validator';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

export class AnalyticsQuery {
  @IsOptional() @Type(() => Number) @IsIn([7, 30, 90]) days: number = 30;
}

const RETENTION_DAYS = [0, 1, 3, 7, 14, 30];
const n = (v: unknown) => (typeof v === 'bigint' ? Number(v) : typeof v === 'number' ? v : Number(v ?? 0));

/**
 * Thống kê tính từ bảng Event (app gửi lên qua POST /v1/events) và Payment.
 * "Người học" được đếm theo thiết bị (deviceId) để tính cả người chưa đăng ký.
 */
@Injectable()
export class AnalyticsService {
  constructor(private readonly prisma: PrismaService) {}

  async summary(days: number, now = new Date()) {
    const start = new Date(now.getTime() - days * 86_400_000);
    const [daily, retention, funnel, dropoffs, revenue] = await Promise.all([
      this.dailyActive(start), this.retention(start), this.funnel(start), this.dropoffs(start), this.revenueThisMonth(now),
    ]);
    const lastDay = daily.length ? daily[daily.length - 1].active : 0;
    const avgActive = daily.length ? Math.round(daily.reduce((s, d) => s + d.active, 0) / daily.length) : 0;
    return {
      days,
      activeToday: lastDay,
      avgDailyActive: avgActive,
      d7Retention: retention.find((r) => r.day === 7)?.rate ?? null,
      conversion: funnel.installs ? funnel.premium / funnel.installs : 0,
      revenueMonthVnd: revenue,
      daily, retention, funnel, dropoffs,
    };
  }

  async dailyActive(start: Date) {
    const rows = await this.prisma.$queryRaw<{ day: Date; active: bigint }[]>(Prisma.sql`
      SELECT date_trunc('day', "createdAt") AS day, COUNT(DISTINCT "deviceId") AS active
      FROM "Event" WHERE "createdAt" >= ${start}
      GROUP BY 1 ORDER BY 1`);
    return rows.map((r) => ({ day: r.day.toISOString().slice(0, 10), active: n(r.active) }));
  }

  /** % thiết bị còn hoạt động đúng N ngày sau lần đầu mở app (chỉ tính nhóm đã đủ N ngày) */
  async retention(start: Date) {
    const rows = await this.prisma.$queryRaw<{ day: number; cohort: bigint; retained: bigint }[]>(Prisma.sql`
      WITH first_seen AS (
        SELECT "deviceId", MIN("createdAt")::date AS d0 FROM "Event" GROUP BY 1 HAVING MIN("createdAt") >= ${start}
      ), active AS (
        SELECT DISTINCT "deviceId", "createdAt"::date AS d FROM "Event" WHERE "createdAt" >= ${start}
      ), days AS (SELECT unnest(${RETENTION_DAYS}::int[]) AS day)
      SELECT days.day,
        COUNT(DISTINCT f."deviceId") AS cohort,
        COUNT(DISTINCT a."deviceId") AS retained
      FROM days
      JOIN first_seen f ON f.d0 + days.day <= CURRENT_DATE
      LEFT JOIN active a ON a."deviceId" = f."deviceId" AND a.d = f.d0 + days.day
      GROUP BY days.day ORDER BY days.day`);
    return RETENTION_DAYS.map((day) => {
      const r = rows.find((x) => n(x.day) === day);
      const cohort = r ? n(r.cohort) : 0;
      return { day, cohort, rate: cohort ? n(r!.retained) / cohort : null };
    });
  }

  /** Phễu: tải app → đăng ký → học xong bài đầu → còn học ngày 7 → mua Premium */
  async funnel(start: Date) {
    const [row] = await this.prisma.$queryRaw<Record<string, bigint>[]>(Prisma.sql`
      WITH first_seen AS (
        SELECT "deviceId", MIN("createdAt") AS t0 FROM "Event" GROUP BY 1 HAVING MIN("createdAt") >= ${start}
      )
      SELECT
        (SELECT COUNT(*) FROM first_seen) AS installs,
        (SELECT COUNT(DISTINCT e."deviceId") FROM "Event" e JOIN first_seen f USING ("deviceId") WHERE e.name = 'signup') AS signups,
        (SELECT COUNT(DISTINCT e."deviceId") FROM "Event" e JOIN first_seen f USING ("deviceId") WHERE e.name = 'lesson_complete') AS "firstLesson",
        (SELECT COUNT(DISTINCT e."deviceId") FROM "Event" e JOIN first_seen f USING ("deviceId") WHERE e."createdAt" >= f.t0 + interval '7 days') AS "activeD7",
        (SELECT COUNT(DISTINCT e."deviceId") FROM "Event" e JOIN first_seen f USING ("deviceId") WHERE e.name = 'purchase') AS premium`);
    return {
      installs: n(row?.installs), signups: n(row?.signups), firstLesson: n(row?.firstLesson),
      activeD7: n(row?.activeD7), premium: n(row?.premium),
    };
  }

  /** Bài hay bị bỏ dở: tỉ lệ bỏ = lượt bỏ / lượt bắt đầu, kèm câu hỏi người học bỏ nhiều nhất */
  async dropoffs(start: Date, limit = 10) {
    const rows = await this.prisma.$queryRaw<{ lessonId: string; starts: bigint; abandons: bigint; question: string | null }[]>(Prisma.sql`
      WITH s AS (
        SELECT "lessonId",
          COUNT(*) FILTER (WHERE name = 'lesson_start') AS starts,
          COUNT(*) FILTER (WHERE name = 'lesson_abandon') AS abandons
        FROM "Event" WHERE "createdAt" >= ${start} AND "lessonId" IS NOT NULL
        GROUP BY 1
      ), q AS (
        SELECT DISTINCT ON ("lessonId") "lessonId",
          CONCAT('Câu ', props->>'questionIndex', ' · ', props->>'kind') AS question
        FROM "Event" WHERE name = 'lesson_abandon' AND "createdAt" >= ${start} AND "lessonId" IS NOT NULL
        GROUP BY "lessonId", props->>'questionIndex', props->>'kind'
        ORDER BY "lessonId", COUNT(*) DESC
      )
      SELECT s."lessonId", s.starts, s.abandons, q.question FROM s LEFT JOIN q USING ("lessonId")
      WHERE s.starts > 0 ORDER BY s.abandons::float / s.starts DESC, s.starts DESC LIMIT ${limit}`);
    const units = await this.prisma.unit.findMany({ select: { id: true, title: true, position: true } });
    const langName: Record<string, string> = { en: 'Anh', ja: 'Nhật', zh: 'Trung' };
    return rows.map((r) => {
      const [lang, unitId, index] = r.lessonId.split('.');
      const unit = units.find((u) => u.id === unitId);
      return {
        lessonId: r.lessonId,
        title: unit ? `Unit ${unit.position} · ${unit.title} · Bài ${index}` : r.lessonId,
        language: langName[lang] ?? lang,
        starts: n(r.starts),
        abandonRate: n(r.starts) ? n(r.abandons) / n(r.starts) : 0,
        topQuestion: r.question,
      };
    });
  }

  async revenueThisMonth(now: Date) {
    const start = new Date(now.getFullYear(), now.getMonth(), 1);
    const r = await this.prisma.payment.aggregate({ where: { status: 'PAID', createdAt: { gte: start } }, _sum: { amount: true } });
    return r._sum.amount ?? 0;
  }
}

@Controller('admin/analytics')
export class AnalyticsController {
  constructor(private readonly analytics: AnalyticsService) {}
  @Get() summary(@Query() q: AnalyticsQuery) { return this.analytics.summary(q.days); }
}

@Module({ controllers: [AnalyticsController], providers: [AnalyticsService], exports: [AnalyticsService] })
export class AnalyticsModule {}
