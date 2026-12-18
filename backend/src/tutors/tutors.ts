import { BadRequestException, Body, Controller, Delete, Get, Injectable, Module, NotFoundException, Param, Patch, Post, Query } from '@nestjs/common';
import { ArrayMaxSize, IsArray, IsObject, Validate, ValidatorConstraint, ValidatorConstraintInterface, IsBoolean, IsEnum, IsInt, IsNumber, IsOptional, IsString, Matches, Max, Min, MinLength } from 'class-validator';
import { BookingStatus, Language } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';

/** Lịch rảnh: {"1".."7": ["HH:mm", …]} */
@ValidatorConstraint({ name: 'availability' })
export class AvailabilityShape implements ValidatorConstraintInterface {
  validate(v: unknown) {
    if (!v || typeof v !== 'object' || Array.isArray(v)) return false;
    return Object.entries(v as Record<string, unknown>).every(([k, list]) =>
      /^[1-7]$/.test(k) && Array.isArray(list) && list.length <= 24 && list.every((t) => typeof t === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(t)));
  }
  defaultMessage() { return 'Lịch rảnh phải có dạng {"1": ["19:00"], …} với 1 = Thứ Hai … 7 = Chủ Nhật'; }
}

export class TutorFields {
  @IsOptional() @IsObject() @Validate(AvailabilityShape) availability?: Record<string, string[]>;
  @IsOptional() @IsInt() @Min(15) @Max(180) sessionMinutes?: number;
  @IsString() @MinLength(1) name: string;
  @IsEnum(Language) language: Language;
  @IsString() @MinLength(1) headline: string;
  @IsOptional() @IsArray() @ArrayMaxSize(8) @IsString({ each: true }) tags?: string[];
  @IsOptional() @IsNumber() @Min(0) @Max(5) rating?: number;
  @IsInt() @Min(0) priceVnd: number;
  @IsOptional() @IsBoolean() active?: boolean;
}
export class CreateTutorDto extends TutorFields {
  @Matches(/^[a-z0-9-]{1,40}$/) id: string;
}
export class UpdateTutorDto {
  @IsOptional() @IsString() @MinLength(1) name?: string;
  @IsOptional() @IsEnum(Language) language?: Language;
  @IsOptional() @IsString() headline?: string;
  @IsOptional() @IsArray() @IsString({ each: true }) tags?: string[];
  @IsOptional() @IsNumber() @Min(0) @Max(5) rating?: number;
  @IsOptional() @IsInt() @Min(0) priceVnd?: number;
  @IsOptional() @IsBoolean() active?: boolean;
  @IsOptional() @IsObject() @Validate(AvailabilityShape) availability?: Record<string, string[]>;
  @IsOptional() @IsInt() @Min(15) @Max(180) sessionMinutes?: number;
}
export class UpdateBookingDto {
  @IsEnum(BookingStatus) status: BookingStatus;
}

@Injectable()
export class TutorsService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  list() {
    return this.prisma.tutor.findMany({ orderBy: { createdAt: 'asc' }, include: { _count: { select: { bookings: true } } } });
  }
  async create(by: AdminPrincipal, dto: CreateTutorDto) {
    if (await this.prisma.tutor.findUnique({ where: { id: dto.id } })) throw new BadRequestException('Mã giáo viên đã tồn tại');
    const t = await this.prisma.tutor.create({ data: { ...dto, tags: dto.tags ?? [], initial: dto.name.trim().split(/\s+/).pop()?.[0]?.toUpperCase() ?? '?' } });
    await this.audit.log(by.id, 'create', 'tutor', t.id);
    return t;
  }
  async update(by: AdminPrincipal, id: string, dto: UpdateTutorDto) {
    if (!(await this.prisma.tutor.findUnique({ where: { id } }))) throw new NotFoundException();
    const t = await this.prisma.tutor.update({ where: { id }, data: dto });
    await this.audit.log(by.id, 'update', 'tutor', id, dto);
    return t;
  }
  async remove(by: AdminPrincipal, id: string) {
    if (!(await this.prisma.tutor.findUnique({ where: { id } }))) throw new NotFoundException();
    await this.prisma.tutor.delete({ where: { id } });
    await this.audit.log(by.id, 'delete', 'tutor', id);
    return { ok: true };
  }
  bookings(status?: BookingStatus) {
    return this.prisma.booking.findMany({
      where: { status }, orderBy: { startsAt: 'desc' }, take: 200,
      include: { tutor: { select: { name: true, language: true } }, user: { select: { email: true, name: true } } },
    });
  }
  async updateBooking(by: AdminPrincipal, id: string, status: BookingStatus) {
    if (!(await this.prisma.booking.findUnique({ where: { id } }))) throw new NotFoundException();
    const b = await this.prisma.booking.update({ where: { id }, data: { status } });
    await this.audit.log(by.id, 'update', 'booking', id, { status });
    return b;
  }
}

@Controller('admin')
export class TutorsController {
  constructor(private readonly tutors: TutorsService) {}
  @Get('tutors') list() { return this.tutors.list(); }
  @Post('tutors') create(@CurrentAdmin() by: AdminPrincipal, @Body() dto: CreateTutorDto) { return this.tutors.create(by, dto); }
  @Patch('tutors/:id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateTutorDto) { return this.tutors.update(by, id, dto); }
  @Delete('tutors/:id') remove(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string) { return this.tutors.remove(by, id); }
  @Get('bookings') bookings(@Query('status') status?: BookingStatus) { return this.tutors.bookings(status); }
  @Patch('bookings/:id') updateBooking(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateBookingDto) { return this.tutors.updateBooking(by, id, dto.status); }
}

@Module({ controllers: [TutorsController], providers: [TutorsService] })
export class TutorsModule {}
