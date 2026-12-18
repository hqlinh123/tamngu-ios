import { BadRequestException, Body, Controller, Delete, Get, Injectable, Module, NotFoundException, Param, Patch, Post, Query } from '@nestjs/common';
import { Type } from 'class-transformer';
import { ArrayMinSize, IsArray, IsEnum, IsInt, IsOptional, IsString, Matches, Max, Min, MinLength, ValidateNested } from 'class-validator';
import { ContentStatus, Language, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';

export class ParagraphDto {
  @IsString() @MinLength(1) text: string;
  @IsOptional() @IsString() reading?: string;
  @IsString() @MinLength(1) vietnamese: string;
}
export class ArticleFields {
  @IsEnum(Language) language: Language;
  @IsString() @MinLength(1) title: string;
  @IsString() @MinLength(1) vietnameseTitle: string;
  @IsString() @MinLength(1) level: string;
  @IsOptional() @IsInt() @Min(1) @Max(60) minutes?: number;
  @IsOptional() @IsString() glyph?: string;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
  @IsArray() @ArrayMinSize(1) @ValidateNested({ each: true }) @Type(() => ParagraphDto) paragraphs: ParagraphDto[];
}
export class CreateArticleDto extends ArticleFields {
  @Matches(/^[a-z0-9-]{1,60}$/, { message: 'Mã bài đọc chỉ gồm chữ thường, số và dấu gạch ngang' }) id: string;
}
export class UpdateArticleDto {
  @IsOptional() @IsEnum(Language) language?: Language;
  @IsOptional() @IsString() @MinLength(1) title?: string;
  @IsOptional() @IsString() @MinLength(1) vietnameseTitle?: string;
  @IsOptional() @IsString() level?: string;
  @IsOptional() @IsInt() @Min(1) @Max(60) minutes?: number;
  @IsOptional() @IsString() glyph?: string;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
  @IsOptional() @IsArray() @ArrayMinSize(1) @ValidateNested({ each: true }) @Type(() => ParagraphDto) paragraphs?: ParagraphDto[];
}
export class ArticleQuery {
  @IsOptional() @IsEnum(Language) language?: Language;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
}

const GLYPH: Record<Language, string> = { en: 'A', ja: 'あ', zh: '中' };

@Injectable()
export class ArticlesService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  list(q: ArticleQuery) {
    return this.prisma.article.findMany({ where: { language: q.language, status: q.status }, orderBy: { updatedAt: 'desc' } });
  }
  async get(id: string) {
    const a = await this.prisma.article.findUnique({ where: { id } });
    if (!a) throw new NotFoundException('Không tìm thấy bài đọc');
    return a;
  }
  async create(by: AdminPrincipal | undefined, dto: CreateArticleDto, source = 'manual') {
    if (await this.prisma.article.findUnique({ where: { id: dto.id } })) throw new BadRequestException(`Mã "${dto.id}" đã tồn tại`);
    const a = await this.prisma.article.create({
      data: {
        ...dto, source, glyph: dto.glyph ?? GLYPH[dto.language], minutes: dto.minutes ?? 3,
        paragraphs: dto.paragraphs as unknown as Prisma.InputJsonValue,
      },
    });
    await this.audit.log(by?.id, 'create', 'article', a.id, { title: dto.title });
    return a;
  }
  async update(by: AdminPrincipal, id: string, dto: UpdateArticleDto) {
    await this.get(id);
    const { paragraphs, ...rest } = dto;
    const a = await this.prisma.article.update({
      where: { id }, data: { ...rest, paragraphs: paragraphs ? (paragraphs as unknown as Prisma.InputJsonValue) : undefined },
    });
    await this.audit.log(by.id, 'update', 'article', id, rest);
    return a;
  }
  async remove(by: AdminPrincipal, id: string) {
    await this.get(id);
    await this.prisma.article.delete({ where: { id } });
    await this.audit.log(by.id, 'delete', 'article', id);
    return { ok: true };
  }
}

@Controller('admin/articles')
export class ArticlesController {
  constructor(private readonly articles: ArticlesService) {}
  @Get() list(@Query() q: ArticleQuery) { return this.articles.list(q); }
  @Get(':id') get(@Param('id') id: string) { return this.articles.get(id); }
  @Post() create(@CurrentAdmin() by: AdminPrincipal, @Body() dto: CreateArticleDto) { return this.articles.create(by, dto); }
  @Patch(':id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateArticleDto) { return this.articles.update(by, id, dto); }
  @Delete(':id') remove(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string) { return this.articles.remove(by, id); }
}

@Module({ controllers: [ArticlesController], providers: [ArticlesService], exports: [ArticlesService] })
export class ArticlesModule {}
