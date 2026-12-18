import { BadRequestException, Body, Controller, Get, Injectable, Module, NotFoundException, Param, Patch, Post, Query } from '@nestjs/common';
import { plainToInstance } from 'class-transformer';
import { IsEnum, IsObject, IsOptional, IsString, MinLength, validate } from 'class-validator';
import { AiItemKind, AiItemStatus, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';
import { WordsModule, WordsService, normalizeSentence } from '../words/words';
import { CreateWordDto, SentenceDto } from '../words/dto';
import { ArticlesModule, ArticlesService, CreateArticleDto } from '../articles/articles';

export class CreateAiItemDto {
  @IsEnum(AiItemKind) kind: AiItemKind;
  @IsString() @MinLength(1) title: string;
  @IsString() summary: string;
  @IsObject() payload: Record<string, unknown>;
}
export class UpdateAiItemDto {
  @IsOptional() @IsString() title?: string;
  @IsOptional() @IsString() summary?: string;
  @IsOptional() @IsObject() payload?: Record<string, unknown>;
}
export class ReviewDto {
  @IsOptional() @IsString() note?: string;
}
export class AiQuery {
  @IsOptional() @IsEnum(AiItemStatus) status?: AiItemStatus;
}

class SentenceWithWord extends SentenceDto {
  @IsString() wordId: string;
}

async function check<T extends object>(cls: new () => T, value: unknown, label: string): Promise<T> {
  const obj = plainToInstance(cls, value);
  const errors = await validate(obj as object);
  if (errors.length) {
    const msg = errors.map((e) => Object.values(e.constraints ?? {}).join(', ') || e.property).join('; ');
    throw new BadRequestException(`${label} không hợp lệ: ${msg}`);
  }
  return obj;
}

/** Hàng chờ duyệt nội dung do AI tạo. Duyệt thì nội dung được ghi vào kho (đã duyệt); từ chối thì bỏ. */
@Injectable()
export class AiService {
  constructor(
    private readonly prisma: PrismaService, private readonly audit: AuditService,
    private readonly words: WordsService, private readonly articles: ArticlesService,
  ) {}

  list(q: AiQuery) {
    return this.prisma.aiItem.findMany({ where: { status: q.status ?? 'PENDING' }, orderBy: { createdAt: 'desc' }, take: 200 });
  }

  async get(id: string) {
    const item = await this.prisma.aiItem.findUnique({ where: { id } });
    if (!item) throw new NotFoundException('Không tìm thấy mục');
    return item;
  }

  create(dto: CreateAiItemDto) {
    return this.prisma.aiItem.create({ data: { ...dto, payload: dto.payload as Prisma.InputJsonValue } });
  }

  async update(by: AdminPrincipal, id: string, dto: UpdateAiItemDto) {
    const item = await this.get(id);
    if (item.status !== 'PENDING') throw new BadRequestException('Chỉ sửa được mục đang chờ duyệt');
    const updated = await this.prisma.aiItem.update({
      where: { id }, data: { ...dto, payload: dto.payload ? (dto.payload as Prisma.InputJsonValue) : undefined },
    });
    await this.audit.log(by.id, 'update', 'ai_item', id);
    return updated;
  }

  async approve(by: AdminPrincipal, id: string, note?: string) {
    const item = await this.get(id);
    if (item.status !== 'PENDING') throw new BadRequestException('Mục này đã được xử lý');
    const payload = item.payload as Record<string, unknown>;
    let applied: Record<string, unknown> = {};

    switch (item.kind) {
      case 'WORDS': {
        const list = Array.isArray(payload.words) ? payload.words : [];
        if (!list.length) throw new BadRequestException('Không có từ nào để thêm');
        const dtos = await Promise.all(list.map((w, i) => check(CreateWordDto, w, `Từ thứ ${i + 1}`)));
        const created: string[] = [];
        for (const dto of dtos) created.push((await this.words.create(by, { ...dto, status: 'APPROVED' }, 'ai')).id);
        applied = { words: created };
        break;
      }
      case 'SENTENCES': {
        const list = Array.isArray(payload.sentences) ? payload.sentences : [];
        const dtos = await Promise.all(list.map((s, i) => check(SentenceWithWord, s, `Câu thứ ${i + 1}`)));
        await this.prisma.$transaction(async (tx) => {
          for (const dto of dtos) {
            const s = normalizeSentence(dto);
            if (!(await tx.word.findUnique({ where: { id: dto.wordId }, select: { id: true } }))) {
              throw new BadRequestException(`Không có từ "${dto.wordId}"`);
            }
            await tx.sentence.upsert({ where: { wordId_language: { wordId: dto.wordId, language: s.language } }, create: { ...s, wordId: dto.wordId }, update: s });
          }
        });
        applied = { sentences: dtos.length };
        break;
      }
      case 'ARTICLE': {
        const dto = await check(CreateArticleDto, payload, 'Bài đọc');
        applied = { article: (await this.articles.create(by, { ...dto, status: 'APPROVED' }, 'ai')).id };
        break;
      }
      case 'GAME_SET':
        applied = { games: Array.isArray(payload.games) ? payload.games.length : 0 };
        break;
    }

    const updated = await this.prisma.aiItem.update({
      where: { id }, data: { status: 'APPROVED', note, reviewedById: by.id, reviewedAt: new Date() },
    });
    await this.audit.log(by.id, 'approve', 'ai_item', id, applied);
    return { item: updated, applied };
  }

  async reject(by: AdminPrincipal, id: string, note?: string) {
    const item = await this.get(id);
    if (item.status !== 'PENDING') throw new BadRequestException('Mục này đã được xử lý');
    const updated = await this.prisma.aiItem.update({
      where: { id }, data: { status: 'REJECTED', note, reviewedById: by.id, reviewedAt: new Date() },
    });
    await this.audit.log(by.id, 'reject', 'ai_item', id, { note });
    return updated;
  }
}

@Controller('admin/ai-items')
export class AiController {
  constructor(private readonly ai: AiService) {}
  @Get() list(@Query() q: AiQuery) { return this.ai.list(q); }
  @Get(':id') get(@Param('id') id: string) { return this.ai.get(id); }
  /** Thêm mục vào hàng chờ (bộ tạo nội dung AI ở giai đoạn 3 gọi API này) */
  @Post() create(@Body() dto: CreateAiItemDto) { return this.ai.create(dto); }
  @Patch(':id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateAiItemDto) { return this.ai.update(by, id, dto); }
  @Post(':id/approve') approve(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: ReviewDto) { return this.ai.approve(by, id, dto.note); }
  @Post(':id/reject') reject(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: ReviewDto) { return this.ai.reject(by, id, dto.note); }
}

@Module({ imports: [WordsModule, ArticlesModule], controllers: [AiController], providers: [AiService] })
export class AiModule {}
