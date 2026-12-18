import { BadRequestException, Body, Controller, Delete, Get, Injectable, Module, NotFoundException, Param, Patch, Post, Put } from '@nestjs/common';
import { ArrayMaxSize, IsArray, IsBoolean, IsInt, IsOptional, IsString, Matches, Max, MaxLength, Min, MinLength } from 'class-validator';
import { PremiumProduct } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin, Public } from '../common/auth';
import { SettingsModule, SettingsService } from '../settings/settings';

export class PlanFields {
  @IsString() @MinLength(1) @MaxLength(40) title: string;
  @IsOptional() @IsString() @MaxLength(120) note?: string;
  @IsOptional() @IsString() @MaxLength(24) badge?: string | null;
  @IsOptional() @IsInt() @Min(1) @Max(36) periodMonths?: number | null;
  @IsOptional() @IsInt() @Min(0) @Max(31) trialDays?: number;
  @IsOptional() @IsInt() @Min(0) @Max(50_000_000) referencePriceVnd?: number;
  @IsOptional() @IsInt() @Min(0) @Max(999) sortOrder?: number;
  @IsOptional() @IsBoolean() active?: boolean;
}
export class CreatePlanDto extends PlanFields {
  @Matches(/^[A-Za-z0-9._-]{3,100}$/, { message: 'Product ID chỉ gồm chữ, số, dấu chấm, gạch dưới, gạch ngang — phải giống hệt App Store Connect' })
  id: string;
}
export class UpdatePlanDto {
  @IsOptional() @IsString() @MinLength(1) @MaxLength(40) title?: string;
  @IsOptional() @IsString() @MaxLength(120) note?: string;
  @IsOptional() @IsString() @MaxLength(24) badge?: string | null;
  @IsOptional() @IsInt() @Min(1) @Max(36) periodMonths?: number | null;
  @IsOptional() @IsInt() @Min(0) @Max(31) trialDays?: number;
  @IsOptional() @IsInt() @Min(0) @Max(50_000_000) referencePriceVnd?: number;
  @IsOptional() @IsInt() @Min(0) @Max(999) sortOrder?: number;
  @IsOptional() @IsBoolean() active?: boolean;
}
export class BenefitsDto {
  @IsArray() @ArrayMaxSize(12) @IsString({ each: true }) @MaxLength(80, { each: true }) benefits: string[];
}

/** Dữ liệu gói gửi về app */
export const planView = (p: PremiumProduct) => ({
  id: p.id, title: p.title, note: p.note, badge: p.badge || null, periodMonths: p.periodMonths, trialDays: p.trialDays,
  referencePriceVnd: p.referencePriceVnd,
});

@Injectable()
export class PlansService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService, private readonly settings: SettingsService) {}

  list() { return this.prisma.premiumProduct.findMany({ orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }] }); }

  /** Gói đang bán + quyền lợi Premium — cho app */
  async catalog() {
    const plans = await this.prisma.premiumProduct.findMany({ where: { active: true }, orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }] });
    const benefits = (await this.settings.all()).premiumBenefits as string[];
    return { plans: plans.map(planView), benefits };
  }

  /** Mã mọi gói (kể cả đã ngừng bán) — để công nhận giao dịch của người đã mua */
  async knownIds() { return (await this.prisma.premiumProduct.findMany({ select: { id: true } })).map((p) => p.id); }

  async create(by: AdminPrincipal, dto: CreatePlanDto) {
    if (await this.prisma.premiumProduct.findUnique({ where: { id: dto.id } })) throw new BadRequestException(`Gói "${dto.id}" đã có`);
    const p = await this.prisma.premiumProduct.create({ data: { ...dto, note: dto.note ?? '', badge: dto.badge || null } });
    await this.audit.log(by.id, 'create', 'plan', p.id);
    return p;
  }

  async update(by: AdminPrincipal, id: string, dto: UpdatePlanDto) {
    if (!(await this.prisma.premiumProduct.findUnique({ where: { id } }))) throw new NotFoundException();
    const data = { ...dto, ...(dto.badge !== undefined ? { badge: dto.badge || null } : {}) };
    const p = await this.prisma.premiumProduct.update({ where: { id }, data });
    await this.audit.log(by.id, 'update', 'plan', id, dto);
    return p;
  }

  /** Chỉ xoá được gói chưa ai mua; gói đã có người mua thì tắt "đang bán" */
  async remove(by: AdminPrincipal, id: string) {
    if (!(await this.prisma.premiumProduct.findUnique({ where: { id } }))) throw new NotFoundException();
    const used = await this.prisma.payment.count({ where: { productId: id } });
    if (used) throw new BadRequestException(`Gói đã có ${used} giao dịch — hãy tắt "Đang bán" thay vì xoá`);
    await this.prisma.premiumProduct.delete({ where: { id } });
    await this.audit.log(by.id, 'delete', 'plan', id);
    return { ok: true };
  }

  async setBenefits(by: AdminPrincipal, benefits: string[]) {
    const clean = benefits.map((b) => b.trim()).filter(Boolean);
    await this.settings.set(by, 'premiumBenefits', clean);
    return clean;
  }
}

@Controller('admin/plans')
export class PlansAdminController {
  constructor(private readonly plans: PlansService) {}
  @Get() async list() { return { plans: await this.plans.list(), benefits: (await this.plans.catalog()).benefits }; }
  @Post() create(@CurrentAdmin() by: AdminPrincipal, @Body() dto: CreatePlanDto) { return this.plans.create(by, dto); }
  @Put('benefits') benefits(@CurrentAdmin() by: AdminPrincipal, @Body() dto: BenefitsDto) { return this.plans.setBenefits(by, dto.benefits); }
  @Patch(':id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdatePlanDto) { return this.plans.update(by, id, dto); }
  @Delete(':id') remove(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string) { return this.plans.remove(by, id); }
}

@Public()
@Controller('plans')
export class PlansAppController {
  constructor(private readonly plans: PlansService) {}
  @Get() catalog() { return this.plans.catalog(); }
}

@Module({ imports: [SettingsModule], controllers: [PlansAdminController, PlansAppController], providers: [PlansService], exports: [PlansService] })
export class PlansModule {}
