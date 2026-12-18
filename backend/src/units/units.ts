import {
  BadRequestException, Body, Controller, Delete, Get, Injectable, Module, NotFoundException, Param, Patch, Post,
} from '@nestjs/common';
import { ArrayMaxSize, IsArray, IsBoolean, IsInt, IsOptional, IsString, Matches, Min, MinLength } from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';

export class CreateUnitDto {
  @Matches(/^[a-z0-9-]{1,40}$/, { message: 'Mã bộ chỉ gồm chữ thường, số và dấu gạch ngang' }) id: string;
  @IsString() @MinLength(1) title: string;
  @IsOptional() @IsString() icon?: string;
  @IsOptional() @IsBoolean() published?: boolean;
}
export class UpdateUnitDto {
  @IsOptional() @IsString() @MinLength(1) title?: string;
  @IsOptional() @IsString() icon?: string;
  @IsOptional() @IsBoolean() published?: boolean;
}
export class ReorderDto {
  @IsArray() @IsString({ each: true }) ids: string[];
}
export class LessonDto {
  @IsOptional() @IsString() title?: string;
  @IsOptional() @IsBoolean() published?: boolean;
  /** Danh sách mã từ theo thứ tự (4–8 từ mỗi bài là vừa) */
  @IsOptional() @IsArray() @ArrayMaxSize(12) @IsString({ each: true }) wordIds?: string[];
}
export class MoveLessonDto {
  @IsInt() @Min(1) position: number;
}

const unitInclude = {
  lessons: {
    orderBy: { position: 'asc' as const },
    include: { words: { orderBy: { position: 'asc' as const }, include: { word: { select: { id: true, vietnamese: true, english: true, japanese: true, chinese: true, status: true } } } } },
  },
  _count: { select: { words: true } },
};

@Injectable()
export class UnitsService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  list() {
    return this.prisma.unit.findMany({ orderBy: { position: 'asc' }, include: unitInclude });
  }

  async get(id: string) {
    const u = await this.prisma.unit.findUnique({ where: { id }, include: unitInclude });
    if (!u) throw new NotFoundException('Không tìm thấy bộ từ');
    return u;
  }

  async create(by: AdminPrincipal, dto: CreateUnitDto) {
    if (await this.prisma.unit.findUnique({ where: { id: dto.id } })) throw new BadRequestException(`Mã bộ "${dto.id}" đã tồn tại`);
    const last = await this.prisma.unit.aggregate({ _max: { position: true } });
    const unit = await this.prisma.unit.create({ data: { ...dto, position: (last._max.position ?? 0) + 1 } });
    await this.audit.log(by.id, 'create', 'unit', unit.id, dto);
    return this.get(unit.id);
  }

  async update(by: AdminPrincipal, id: string, dto: UpdateUnitDto) {
    await this.get(id);
    await this.prisma.unit.update({ where: { id }, data: dto });
    await this.audit.log(by.id, 'update', 'unit', id, dto);
    return this.get(id);
  }

  async remove(by: AdminPrincipal, id: string) {
    await this.get(id);
    await this.prisma.unit.delete({ where: { id } });
    await this.audit.log(by.id, 'delete', 'unit', id);
    return { ok: true };
  }

  async reorder(by: AdminPrincipal, ids: string[]) {
    const all = await this.prisma.unit.findMany({ select: { id: true } });
    if (ids.length !== all.length || !all.every((u) => ids.includes(u.id))) throw new BadRequestException('Danh sách bộ không đầy đủ');
    await this.prisma.$transaction(ids.map((id, i) => this.prisma.unit.update({ where: { id }, data: { position: i + 1 } })));
    await this.audit.log(by.id, 'update', 'unit', undefined, { order: ids });
    return this.list();
  }

  private async checkWords(ids: string[]) {
    if (new Set(ids).size !== ids.length) throw new BadRequestException('Một từ bị lặp trong bài');
    const found = await this.prisma.word.findMany({ where: { id: { in: ids } }, select: { id: true } });
    const missing = ids.filter((id) => !found.some((w) => w.id === id));
    if (missing.length) throw new BadRequestException(`Không có từ: ${missing.join(', ')}`);
  }

  async addLesson(by: AdminPrincipal, unitId: string, dto: LessonDto) {
    await this.get(unitId);
    if (dto.wordIds) await this.checkWords(dto.wordIds);
    const last = await this.prisma.lesson.aggregate({ where: { unitId }, _max: { position: true } });
    const lesson = await this.prisma.lesson.create({
      data: {
        unitId, position: (last._max.position ?? 0) + 1, title: dto.title, published: dto.published ?? true,
        words: dto.wordIds ? { create: dto.wordIds.map((wordId, i) => ({ wordId, position: i + 1 })) } : undefined,
      },
    });
    await this.audit.log(by.id, 'create', 'lesson', lesson.id, { unitId, ...dto });
    return this.get(unitId);
  }

  async updateLesson(by: AdminPrincipal, id: string, dto: LessonDto) {
    const lesson = await this.prisma.lesson.findUnique({ where: { id } });
    if (!lesson) throw new NotFoundException('Không tìm thấy bài');
    if (dto.wordIds) await this.checkWords(dto.wordIds);
    await this.prisma.$transaction(async (tx) => {
      await tx.lesson.update({ where: { id }, data: { title: dto.title, published: dto.published } });
      if (dto.wordIds) {
        await tx.lessonWord.deleteMany({ where: { lessonId: id } });
        await tx.lessonWord.createMany({ data: dto.wordIds.map((wordId, i) => ({ lessonId: id, wordId, position: i + 1 })) });
        // Từ được xếp vào bài thì thuộc bộ của bài
        await tx.word.updateMany({ where: { id: { in: dto.wordIds }, unitId: null }, data: { unitId: lesson.unitId } });
      }
    });
    await this.audit.log(by.id, 'update', 'lesson', id, dto);
    return this.get(lesson.unitId);
  }

  /** Đổi vị trí bài trong bộ, các bài khác dồn lại */
  async moveLesson(by: AdminPrincipal, id: string, position: number) {
    const lesson = await this.prisma.lesson.findUnique({ where: { id } });
    if (!lesson) throw new NotFoundException('Không tìm thấy bài');
    const lessons = await this.prisma.lesson.findMany({ where: { unitId: lesson.unitId }, orderBy: { position: 'asc' } });
    const order = lessons.filter((l) => l.id !== id);
    order.splice(Math.min(position, lessons.length) - 1, 0, lesson);
    await this.prisma.$transaction([
      // Đặt tạm vị trí âm để tránh trùng khoá (unitId, position)
      ...order.map((l, i) => this.prisma.lesson.update({ where: { id: l.id }, data: { position: -(i + 1) } })),
      ...order.map((l, i) => this.prisma.lesson.update({ where: { id: l.id }, data: { position: i + 1 } })),
    ]);
    await this.audit.log(by.id, 'update', 'lesson', id, { position });
    return this.get(lesson.unitId);
  }

  async removeLesson(by: AdminPrincipal, id: string) {
    const lesson = await this.prisma.lesson.findUnique({ where: { id } });
    if (!lesson) throw new NotFoundException('Không tìm thấy bài');
    await this.prisma.lesson.delete({ where: { id } });
    const rest = await this.prisma.lesson.findMany({ where: { unitId: lesson.unitId }, orderBy: { position: 'asc' } });
    await this.prisma.$transaction([
      ...rest.map((l, i) => this.prisma.lesson.update({ where: { id: l.id }, data: { position: -(i + 1) } })),
      ...rest.map((l, i) => this.prisma.lesson.update({ where: { id: l.id }, data: { position: i + 1 } })),
    ]);
    await this.audit.log(by.id, 'delete', 'lesson', id);
    return this.get(lesson.unitId);
  }
}

@Controller('admin')
export class UnitsController {
  constructor(private readonly units: UnitsService) {}

  @Get('units') list() { return this.units.list(); }
  @Get('units/:id') get(@Param('id') id: string) { return this.units.get(id); }
  @Post('units') create(@CurrentAdmin() by: AdminPrincipal, @Body() dto: CreateUnitDto) { return this.units.create(by, dto); }
  @Post('units/reorder') reorder(@CurrentAdmin() by: AdminPrincipal, @Body() dto: ReorderDto) { return this.units.reorder(by, dto.ids); }
  @Patch('units/:id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateUnitDto) { return this.units.update(by, id, dto); }
  @Delete('units/:id') remove(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string) { return this.units.remove(by, id); }

  @Post('units/:id/lessons') addLesson(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: LessonDto) { return this.units.addLesson(by, id, dto); }
  @Patch('lessons/:id') updateLesson(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: LessonDto) { return this.units.updateLesson(by, id, dto); }
  @Post('lessons/:id/move') move(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: MoveLessonDto) { return this.units.moveLesson(by, id, dto.position); }
  @Delete('lessons/:id') removeLesson(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string) { return this.units.removeLesson(by, id); }
}

@Module({ controllers: [UnitsController], providers: [UnitsService] })
export class UnitsModule {}
