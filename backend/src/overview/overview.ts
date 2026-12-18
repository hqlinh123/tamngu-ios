import { Controller, Get, Injectable, Module } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { WordsModule, WordsService } from '../words/words';
import { AnalyticsModule, AnalyticsService } from '../analytics/analytics';

/** Trang Tổng quan */
@Injectable()
export class OverviewService {
  constructor(
    private readonly prisma: PrismaService, private readonly audit: AuditService,
    private readonly words: WordsService, private readonly analytics: AnalyticsService,
  ) {}

  async get() {
    const now = new Date();
    const weekAgo = new Date(now.getTime() - 7 * 86_400_000);
    const [content, users, premium, newUsers, articles, units, lastRelease, revenue, daily, recent] = await Promise.all([
      this.words.stats(),
      this.prisma.appUser.count(),
      this.prisma.appUser.count({ where: { plan: 'PREMIUM' } }),
      this.prisma.appUser.count({ where: { createdAt: { gte: weekAgo } } }),
      this.prisma.article.count(),
      this.prisma.unit.count(),
      this.prisma.contentRelease.findFirst({ orderBy: { version: 'desc' }, select: { version: true, createdAt: true, wordCount: true } }),
      this.analytics.revenueThisMonth(now),
      this.analytics.dailyActive(weekAgo),
      this.audit.list(10),
    ]);
    return {
      content, articles, units, lastRelease,
      users: { total: users, premium, newThisWeek: newUsers },
      revenueMonthVnd: revenue,
      dailyActive: daily,
      recentActivity: recent,
    };
  }
}

@Controller('admin')
export class OverviewController {
  constructor(private readonly overview: OverviewService, private readonly audit: AuditService) {}
  @Get('overview') get() { return this.overview.get(); }
  @Get('audit') auditLog() { return this.audit.list(100); }
}

@Module({ imports: [WordsModule, AnalyticsModule], controllers: [OverviewController], providers: [OverviewService] })
export class OverviewModule {}
