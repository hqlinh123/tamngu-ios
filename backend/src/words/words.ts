import {
  BadRequestException, Body, Controller, Delete, Get, Header, Injectable, Module, NotFoundException, Param, Patch, Post, Query,
} from '@nestjs/common';
import { ContentStatus, Language, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';
import { Page, paging } from '../common/pagination';
import { BulkStatusDto, CreateWordDto, ImportCsvDto, SentenceDto, UpdateWordDto, WordQuery } from './dto';
import { WORD_CSV_COLUMNS, parseCsv, slugify, toCsv } from './csv';

const LANGS: Language[] = ['en', 'ja', 'zh'];
const include = { sentences: true, audio: { select: { language: true, url: true } }, unit: { select: { id: true, title: true } } } as const;
type WordWithRelations = Prisma.WordGetPayload<{ include: typeof include }>;

/** Tách câu thành mảnh cho bài sắp xếp câu, và kiểm tra ghép lại đúng câu gốc */
export function normalizeSentence(s: SentenceDto) {
  const tokens = s.tokens && s.tokens.length ? s.tokens : s.language === 'en' ? s.text.split(/\s+/).filter(Boolean) : [s.text];
  const joined = s.language === 'en' ? tokens.join(' ') : tokens.join('');
  if (joined !== s.text.trim()) {
    throw new BadRequestException(`Câu ${s.language}: các mảnh ghép lại "${joined}" không khớp câu "${s.text}"`);
  }
  if (new Set(tokens).size !== tokens.length) throw new BadRequestException(`Câu ${s.language}: có mảnh bị trùng`);
  return { language: s.language, text: s.text.trim(), reading: s.reading || null, vietnamese: s.vietnamese, tokens };
}

export function presentWord(w: WordWithRelations) {
  const audioLanguages = w.audio.map((a) => a.language);
  return {
    ...w,
    audioLanguages,
    missingAudio: LANGS.filter((l) => !audioLanguages.includes(l)),
  };
}

@Injectable()
export class WordsService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  where(q: WordQuery): Prisma.WordWhereInput {
    const and: Prisma.WordWhereInput[] = [];
    if (q.unitId) and.push({ unitId: q.unitId });
    if (q.level) and.push({ level: q.level });
    if (q.status) and.push({ status: q.status });
    if (q.source) and.push({ source: q.source });
    if (q.missingAudio) and.push({ OR: LANGS.map((language) => ({ audio: { none: { language } } })) });
    if (q.q?.trim()) {
      const t = q.q.trim();
      and.push({
        OR: (['id', 'vietnamese', 'english', 'japanese', 'kana', 'romaji', 'chinese', 'pinyin', 'hanViet'] as const)
          .map((f) => ({ [f]: { contains: t, mode: 'insensitive' } }) as Prisma.WordWhereInput),
      });
    }
    return and.length ? { AND: and } : {};
  }

  async list(q: WordQuery): Promise<Page<ReturnType<typeof presentWord>>> {
    const where = this.where(q);
    const [items, total] = await this.prisma.$transaction([
      this.prisma.word.findMany({ where, include, orderBy: [{ updatedAt: 'desc' }, { id: 'asc' }], ...paging(q) }),
      this.prisma.word.count({ where }),
    ]);
    return { items: items.map(presentWord), total, page: q.page, pageSize: q.pageSize };
  }

  async stats() {
    const startOfDay = new Date(); startOfDay.setHours(0, 0, 0, 0);
    const [total, missingAudio, pendingAi, updatedToday, byStatus] = await Promise.all([
      this.prisma.word.count(),
      this.prisma.word.count({ where: { OR: LANGS.map((language) => ({ audio: { none: { language } } })) } }),
      this.prisma.aiItem.count({ where: { status: 'PENDING' } }),
      this.prisma.word.count({ where: { updatedAt: { gte: startOfDay } } }),
      this.prisma.word.groupBy({ by: ['status'], _count: { _all: true }, orderBy: { status: 'asc' } }),
    ]);
    return {
      total, missingAudio, pendingAi, updatedToday,
      byStatus: Object.fromEntries(byStatus.map((s) => [s.status, s._count._all])),
    };
  }

  async get(id: string) {
    const w = await this.prisma.word.findUnique({ where: { id }, include });
    if (!w) throw new NotFoundException('Không tìm thấy từ');
    return presentWord(w);
  }

  private async uniqueId(base: string) {
    let id = slugify(base), n = 2;
    while (await this.prisma.word.findUnique({ where: { id }, select: { id: true } })) id = `${slugify(base)}-${n++}`;
    return id;
  }

  async create(by: AdminPrincipal | undefined, dto: CreateWordDto, source = 'manual') {
    const id = dto.id ?? (await this.uniqueId(dto.english));
    if (dto.id && (await this.prisma.word.findUnique({ where: { id: dto.id } }))) throw new BadRequestException(`Mã từ "${dto.id}" đã tồn tại`);
    if (dto.unitId && !(await this.prisma.unit.findUnique({ where: { id: dto.unitId } }))) throw new BadRequestException('Bộ từ không tồn tại');
    const { sentences, ...fields } = dto;
    const word = await this.prisma.word.create({
      data: {
        ...fields, id, source, unitId: dto.unitId ?? null,
        sentences: sentences?.length ? { create: sentences.map(normalizeSentence) } : undefined,
      },
      include,
    });
    await this.audit.log(by?.id, 'create', 'word', id, { vietnamese: dto.vietnamese, source });
    return presentWord(word);
  }

  async update(by: AdminPrincipal, id: string, dto: UpdateWordDto) {
    await this.get(id);
    if (dto.unitId && !(await this.prisma.unit.findUnique({ where: { id: dto.unitId } }))) throw new BadRequestException('Bộ từ không tồn tại');
    const { sentences, ...fields } = dto;
    const normalized = sentences?.map(normalizeSentence);
    const word = await this.prisma.$transaction(async (tx) => {
      if (normalized) {
        for (const s of normalized) {
          await tx.sentence.upsert({ where: { wordId_language: { wordId: id, language: s.language } }, create: { ...s, wordId: id }, update: s });
        }
      }
      return tx.word.update({ where: { id }, data: fields, include });
    });
    await this.audit.log(by.id, 'update', 'word', id, dto);
    return presentWord(word);
  }

  async remove(by: AdminPrincipal, id: string) {
    await this.get(id);
    await this.prisma.word.delete({ where: { id } });
    await this.audit.log(by.id, 'delete', 'word', id);
    return { ok: true };
  }

  async bulkStatus(by: AdminPrincipal, dto: BulkStatusDto) {
    const r = await this.prisma.word.updateMany({ where: { id: { in: dto.ids } }, data: { status: dto.status } });
    await this.audit.log(by.id, 'update', 'word', undefined, { ids: dto.ids, status: dto.status });
    return { updated: r.count };
  }

  /** Nhập từ CSV: dòng đầu là tên cột (xem WORD_CSV_COLUMNS). Có mã từ trùng thì cập nhật. */
  async importCsv(by: AdminPrincipal, dto: ImportCsvDto) {
    const rows = parseCsv(dto.csv);
    if (rows.length < 2) throw new BadRequestException('File CSV cần dòng tiêu đề và ít nhất một dòng dữ liệu');
    const header = rows[0].map((h) => h.trim());
    for (const col of ['vietnamese', 'english', 'japanese', 'chinese']) {
      if (!header.includes(col)) throw new BadRequestException(`Thiếu cột bắt buộc "${col}"`);
    }
    const errors: { line: number; message: string }[] = [];
    let created = 0, updated = 0;
    const units = new Set((await this.prisma.unit.findMany({ select: { id: true } })).map((u) => u.id));

    for (let i = 1; i < rows.length; i++) {
      const line = i + 1;
      const rec: Record<string, string> = {};
      header.forEach((h, j) => { rec[h] = (rows[i][j] ?? '').trim(); });
      try {
        for (const col of ['vietnamese', 'english', 'japanese', 'chinese']) if (!rec[col]) throw new Error(`thiếu "${col}"`);
        if (rec.unitId && !units.has(rec.unitId)) throw new Error(`bộ từ "${rec.unitId}" không tồn tại`);
        if (rec.level && !['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].includes(rec.level)) throw new Error(`cấp độ "${rec.level}" không hợp lệ`);
        if (rec.status && !Object.values(ContentStatus).includes(rec.status as ContentStatus)) throw new Error(`trạng thái "${rec.status}" không hợp lệ`);
        const sentences: SentenceDto[] = [];
        if (rec.en_sentence) sentences.push({ language: 'en', text: rec.en_sentence, vietnamese: rec.en_vietnamese || rec.vietnamese });
        if (rec.ja_sentence) sentences.push({ language: 'ja', text: rec.ja_sentence, reading: rec.ja_reading, vietnamese: rec.ja_vietnamese || rec.vietnamese, tokens: rec.ja_tokens ? rec.ja_tokens.split('|') : undefined });
        if (rec.zh_sentence) sentences.push({ language: 'zh', text: rec.zh_sentence, reading: rec.zh_reading, vietnamese: rec.zh_vietnamese || rec.vietnamese, tokens: rec.zh_tokens ? rec.zh_tokens.split('|') : undefined });
        const normalized = sentences.map(normalizeSentence);
        const fields = {
          vietnamese: rec.vietnamese, english: rec.english, ipa: rec.ipa || null, japanese: rec.japanese, kana: rec.kana || null,
          romaji: rec.romaji || null, chinese: rec.chinese, pinyin: rec.pinyin || null, hanViet: rec.hanViet || null,
          partOfSpeech: rec.partOfSpeech || null, level: rec.level || 'A1', unitId: rec.unitId || null,
          status: (rec.status as ContentStatus) || ContentStatus.DRAFT,
        };
        const id = rec.id ? slugify(rec.id) : slugify(rec.english);
        const exists = await this.prisma.word.findUnique({ where: { id }, select: { id: true } });
        if (dto.dryRun) { exists ? updated++ : created++; continue; }
        await this.prisma.$transaction(async (tx) => {
          await tx.word.upsert({ where: { id }, create: { id, ...fields, source: 'csv' }, update: fields });
          for (const s of normalized) {
            await tx.sentence.upsert({ where: { wordId_language: { wordId: id, language: s.language } }, create: { ...s, wordId: id }, update: s });
          }
        });
        exists ? updated++ : created++;
      } catch (e) {
        errors.push({ line, message: e instanceof Error ? e.message : String(e) });
      }
    }
    if (!dto.dryRun) await this.audit.log(by.id, 'import', 'word', undefined, { created, updated, errors: errors.length });
    return { created, updated, errors, dryRun: !!dto.dryRun };
  }

  async exportCsv(q: WordQuery) {
    const words = await this.prisma.word.findMany({ where: this.where(q), include, orderBy: { id: 'asc' } });
    const rows: (string | null)[][] = [WORD_CSV_COLUMNS.slice()];
    for (const w of words) {
      const s = (l: Language) => w.sentences.find((x) => x.language === l);
      rows.push([
        w.id, w.vietnamese, w.english, w.ipa, w.japanese, w.kana, w.romaji, w.chinese, w.pinyin, w.hanViet, w.partOfSpeech,
        w.level, w.unitId, w.status,
        s('en')?.text ?? '', s('en')?.vietnamese ?? '',
        s('ja')?.text ?? '', s('ja')?.reading ?? '', s('ja')?.vietnamese ?? '', s('ja')?.tokens.join('|') ?? '',
        s('zh')?.text ?? '', s('zh')?.reading ?? '', s('zh')?.vietnamese ?? '', s('zh')?.tokens.join('|') ?? '',
      ]);
    }
    return toCsv(rows);
  }
}

@Controller('admin/words')
export class WordsController {
  constructor(private readonly words: WordsService) {}

  @Get() list(@Query() q: WordQuery) { return this.words.list(q); }
  @Get('stats') stats() { return this.words.stats(); }
  @Get('export.csv') @Header('Content-Type', 'text/csv; charset=utf-8') @Header('Content-Disposition', 'attachment; filename="tu-vung.csv"')
  export(@Query() q: WordQuery) { return this.words.exportCsv(q); }
  @Get(':id') get(@Param('id') id: string) { return this.words.get(id); }
  @Post() create(@CurrentAdmin() by: AdminPrincipal, @Body() dto: CreateWordDto) { return this.words.create(by, dto); }
  @Post('import') import(@CurrentAdmin() by: AdminPrincipal, @Body() dto: ImportCsvDto) { return this.words.importCsv(by, dto); }
  @Post('bulk-status') bulk(@CurrentAdmin() by: AdminPrincipal, @Body() dto: BulkStatusDto) { return this.words.bulkStatus(by, dto); }
  @Patch(':id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateWordDto) { return this.words.update(by, id, dto); }
  @Delete(':id') remove(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string) { return this.words.remove(by, id); }
}

@Module({ controllers: [WordsController], providers: [WordsService], exports: [WordsService] })
export class WordsModule {}
