import { BadRequestException, Body, Controller, Get, Injectable, Module, NotFoundException, Post } from '@nestjs/common';
import { IsOptional, IsString } from 'class-validator';
import { Language, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';

export class PublishDto {
  @IsOptional() @IsString() note?: string;
}

/** Định dạng giống `CourseContent` trong app iOS (Packages/Core/Sources/Domain/Entities/Course.swift) */
export interface CourseContentJson {
  version: number;
  entries: {
    word: Record<string, unknown>;
    sentences: Partial<Record<Language, { text: string; reading?: string; vietnamese: string; tokens: string[] }>>;
  }[];
  units: { id: string; title: string; icon: string; lessons: string[][] }[];
  articles: Record<string, unknown>[];
  traps: Record<string, unknown>[];
}

@Injectable()
export class ReleasesService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  /** Gom nội dung đã duyệt + bộ/bài đã xuất bản thành một bản cho app */
  async build(version: number): Promise<CourseContentJson> {
    const [words, units, articles, traps] = await Promise.all([
      this.prisma.word.findMany({ where: { status: 'APPROVED' }, include: { sentences: true, audio: true }, orderBy: { id: 'asc' } }),
      this.prisma.unit.findMany({
        where: { published: true }, orderBy: { position: 'asc' },
        include: { lessons: { where: { published: true }, orderBy: { position: 'asc' }, include: { words: { orderBy: { position: 'asc' } } } } },
      }),
      this.prisma.article.findMany({ where: { status: 'APPROVED' }, orderBy: { createdAt: 'asc' } }),
      this.prisma.trapPair.findMany({ where: { status: 'APPROVED' }, orderBy: { createdAt: 'asc' } }),
    ]);
    const approved = new Set(words.map((w) => w.id));
    const clean = <T extends Record<string, unknown>>(o: T) => Object.fromEntries(Object.entries(o).filter(([, v]) => v !== null && v !== undefined));
    return {
      version,
      entries: words.map((w) => ({
        word: clean({
          id: w.id, vietnamese: w.vietnamese, english: w.english, ipa: w.ipa, japanese: w.japanese, kana: w.kana, romaji: w.romaji,
          chinese: w.chinese, pinyin: w.pinyin, hanViet: w.hanViet, partOfSpeech: w.partOfSpeech, level: w.level,
          examples: w.sentences.filter((s) => s.language === 'en').map((s) => ({ text: s.text, translation: s.vietnamese })),
          collocations: [], mastery: 'new',
          audio: Object.fromEntries(w.audio.map((a) => [a.language, a.url])),
        }),
        sentences: Object.fromEntries(w.sentences.map((s) => [s.language, clean({ text: s.text, reading: s.reading, vietnamese: s.vietnamese, tokens: s.tokens })])),
      })),
      units: units
        .map((u) => ({
          id: u.id, title: u.title, icon: u.icon,
          lessons: u.lessons.map((l) => l.words.map((lw) => lw.wordId).filter((id) => approved.has(id))).filter((l) => l.length > 0),
        }))
        .filter((u) => u.lessons.length > 0),
      articles: articles.map((a) => ({
        id: a.id, language: a.language, title: a.title, vietnameseTitle: a.vietnameseTitle, level: a.level, minutes: a.minutes, glyph: a.glyph,
        paragraphs: (a.paragraphs as { text: string; reading?: string; vietnamese: string }[]).map((p) => clean({ ...p, tokens: [] })),
      })),
      traps: traps.map((t) => clean({ id: t.id, japanese: t.japanese, japaneseReading: t.japaneseReading, japaneseMeaning: t.japaneseMeaning,
        chinese: t.chinese, chineseReading: t.chineseReading, chineseMeaning: t.chineseMeaning, tip: t.tip })),
    };
  }

  /** Bản xem trước: những gì app sẽ nhận nếu xuất bản ngay */
  async preview() {
    const last = await this.prisma.contentRelease.findFirst({ orderBy: { version: 'desc' } });
    const content = await this.build((last?.version ?? 0) + 1);
    return { version: content.version, words: content.entries.length, units: content.units.length,
             lessons: content.units.reduce((n, u) => n + u.lessons.length, 0), articles: content.articles.length };
  }

  async publish(by: AdminPrincipal, note?: string) {
    const last = await this.prisma.contentRelease.findFirst({ orderBy: { version: 'desc' } });
    const version = (last?.version ?? 0) + 1;
    const content = await this.build(version);
    if (!content.units.length) throw new BadRequestException('Chưa có bộ từ nào được xuất bản và có từ đã duyệt');
    const release = await this.prisma.contentRelease.create({
      data: { version, snapshot: content as unknown as Prisma.InputJsonValue, wordCount: content.entries.length, publishedById: by.id, note },
      select: { version: true, wordCount: true, note: true, createdAt: true },
    });
    await this.audit.log(by.id, 'publish', 'release', String(version), { words: content.entries.length });
    return release;
  }

  list() {
    return this.prisma.contentRelease.findMany({ orderBy: { version: 'desc' }, take: 50, select: { version: true, wordCount: true, note: true, createdAt: true, publishedById: true } });
  }

  async latest() {
    const r = await this.prisma.contentRelease.findFirst({ orderBy: { version: 'desc' } });
    if (!r) throw new NotFoundException('Chưa có nội dung được xuất bản');
    return r;
  }
}

@Controller('admin/releases')
export class ReleasesController {
  constructor(private readonly releases: ReleasesService) {}
  @Get() list() { return this.releases.list(); }
  @Get('preview') preview() { return this.releases.preview(); }
  @Post() publish(@CurrentAdmin() by: AdminPrincipal, @Body() dto: PublishDto) { return this.releases.publish(by, dto.note); }
}

@Module({ controllers: [ReleasesController], providers: [ReleasesService], exports: [ReleasesService] })
export class ReleasesModule {}
