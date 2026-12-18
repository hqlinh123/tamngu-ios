import { BadRequestException, Body, Controller, Delete, Get, Injectable, Module, NotFoundException, Param, Patch, Post } from '@nestjs/common';
import { IsEnum, IsOptional, IsString, Matches, MaxLength, MinLength } from 'class-validator';
import { ContentStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';

export class TrapFields {
  @IsString() @MinLength(1) @MaxLength(20) japanese: string;
  @IsString() @MinLength(1) @MaxLength(60) japaneseReading: string;
  @IsString() @MinLength(1) @MaxLength(80) japaneseMeaning: string;
  @IsString() @MinLength(1) @MaxLength(20) chinese: string;
  @IsString() @MinLength(1) @MaxLength(60) chineseReading: string;
  @IsString() @MinLength(1) @MaxLength(80) chineseMeaning: string;
  @IsOptional() @IsString() @MaxLength(300) tip?: string;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
}
export class CreateTrapDto extends TrapFields {
  @Matches(/^[a-z0-9-]{1,40}$/, { message: 'Mã chỉ gồm chữ thường, số và dấu gạch ngang' }) id: string;
}
export class UpdateTrapDto {
  @IsOptional() @IsString() @MinLength(1) @MaxLength(20) japanese?: string;
  @IsOptional() @IsString() @MinLength(1) @MaxLength(60) japaneseReading?: string;
  @IsOptional() @IsString() @MinLength(1) @MaxLength(80) japaneseMeaning?: string;
  @IsOptional() @IsString() @MinLength(1) @MaxLength(20) chinese?: string;
  @IsOptional() @IsString() @MinLength(1) @MaxLength(60) chineseReading?: string;
  @IsOptional() @IsString() @MinLength(1) @MaxLength(80) chineseMeaning?: string;
  @IsOptional() @IsString() @MaxLength(300) tip?: string;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
}

/** Quản lý cặp bẫy Nhật – Trung (trò chơi "Cặp bẫy") */
@Injectable()
export class TrapsService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}
  list() { return this.prisma.trapPair.findMany({ orderBy: { createdAt: 'asc' } }); }
  async create(by: AdminPrincipal, dto: CreateTrapDto) {
    if (await this.prisma.trapPair.findUnique({ where: { id: dto.id } })) throw new BadRequestException(`Mã "${dto.id}" đã tồn tại`);
    const t = await this.prisma.trapPair.create({ data: dto });
    await this.audit.log(by.id, 'create', 'trap', t.id);
    return t;
  }
  async update(by: AdminPrincipal, id: string, dto: UpdateTrapDto) {
    if (!(await this.prisma.trapPair.findUnique({ where: { id } }))) throw new NotFoundException();
    const t = await this.prisma.trapPair.update({ where: { id }, data: dto });
    await this.audit.log(by.id, 'update', 'trap', id, dto);
    return t;
  }
  async remove(by: AdminPrincipal, id: string) {
    if (!(await this.prisma.trapPair.findUnique({ where: { id } }))) throw new NotFoundException();
    await this.prisma.trapPair.delete({ where: { id } });
    await this.audit.log(by.id, 'delete', 'trap', id);
    return { ok: true };
  }
}

@Controller('admin/traps')
export class TrapsController {
  constructor(private readonly traps: TrapsService) {}
  @Get() list() { return this.traps.list(); }
  @Post() create(@CurrentAdmin() by: AdminPrincipal, @Body() dto: CreateTrapDto) { return this.traps.create(by, dto); }
  @Patch(':id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateTrapDto) { return this.traps.update(by, id, dto); }
  @Delete(':id') remove(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string) { return this.traps.remove(by, id); }
}

@Module({ controllers: [TrapsController], providers: [TrapsService] })
export class TrapsModule {}
