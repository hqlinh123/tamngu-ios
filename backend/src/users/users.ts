import { Body, Controller, Get, Injectable, Module, NotFoundException, Param, Patch, Query } from '@nestjs/common';
import { Type } from 'class-transformer';
import { IsBoolean, IsDate, IsEnum, IsOptional } from 'class-validator';
import { Plan, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';
import { PageQuery, paging } from '../common/pagination';

export class UserQuery extends PageQuery {
  @IsOptional() @IsEnum(Plan) plan?: Plan;
  @IsOptional() @Type(() => Boolean) @IsBoolean() blocked?: boolean;
}
export class UpdateUserDto {
  @IsOptional() @IsEnum(Plan) plan?: Plan;
  /** Hạn Premium (cấp tặng / gia hạn thủ công) */
  @IsOptional() @Type(() => Date) @IsDate() premiumUntil?: Date | null;
  @IsOptional() @IsBoolean() blocked?: boolean;
}
export class PaymentQuery extends PageQuery {
  @IsOptional() provider?: string;
}

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  async list(q: UserQuery) {
    const where: Prisma.AppUserWhereInput = {
      plan: q.plan, blocked: q.blocked,
      OR: q.q?.trim() ? [{ email: { contains: q.q.trim(), mode: 'insensitive' } }, { name: { contains: q.q.trim(), mode: 'insensitive' } }] : undefined,
    };
    const [items, total] = await this.prisma.$transaction([
      this.prisma.appUser.findMany({ where, orderBy: { createdAt: 'desc' }, ...paging(q) }),
      this.prisma.appUser.count({ where }),
    ]);
    return { items, total, page: q.page, pageSize: q.pageSize };
  }

  async get(id: string) {
    const user = await this.prisma.appUser.findUnique({
      where: { id },
      include: { payments: { orderBy: { createdAt: 'desc' }, take: 20 }, bookings: { orderBy: { startsAt: 'desc' }, take: 20, include: { tutor: { select: { name: true } } } } },
    });
    if (!user) throw new NotFoundException('Không tìm thấy người dùng');
    const since = new Date(Date.now() - 30 * 86_400_000);
    const activity = await this.prisma.event.groupBy({
      by: ['name'], where: { userId: id, createdAt: { gte: since } }, _count: { _all: true }, orderBy: { name: 'asc' },
    });
    return { ...user, activity30d: Object.fromEntries(activity.map((a) => [a.name, a._count._all])) };
  }

  async update(by: AdminPrincipal, id: string, dto: UpdateUserDto) {
    await this.get(id);
    const user = await this.prisma.appUser.update({ where: { id }, data: dto });
    await this.audit.log(by.id, 'update', 'app_user', id, dto);
    return user;
  }

  async payments(q: PaymentQuery) {
    const where: Prisma.PaymentWhereInput = { provider: q.provider };
    const [items, total, sum] = await this.prisma.$transaction([
      this.prisma.payment.findMany({ where, orderBy: { createdAt: 'desc' }, include: { user: { select: { email: true, name: true } } }, ...paging(q) }),
      this.prisma.payment.count({ where }),
      this.prisma.payment.aggregate({ where: { ...where, status: 'PAID' }, _sum: { amount: true } }),
    ]);
    return { items, total, page: q.page, pageSize: q.pageSize, totalPaid: sum._sum.amount ?? 0 };
  }
}

@Controller('admin')
export class UsersController {
  constructor(private readonly users: UsersService) {}
  @Get('users') list(@Query() q: UserQuery) { return this.users.list(q); }
  @Get('users/:id') get(@Param('id') id: string) { return this.users.get(id); }
  @Patch('users/:id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateUserDto) { return this.users.update(by, id, dto); }
  @Get('payments') payments(@Query() q: PaymentQuery) { return this.users.payments(q); }
}

@Module({ controllers: [UsersController], providers: [UsersService] })
export class UsersModule {}
