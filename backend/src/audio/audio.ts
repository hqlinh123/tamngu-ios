import {
  BadRequestException, Controller, Delete, Get, Injectable, Module, NotFoundException, Param, ParseEnumPipe, Post, Query,
  UploadedFile, UseInterceptors,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { FileInterceptor } from '@nestjs/platform-express';
import { Language } from '@prisma/client';
import { promises as fs } from 'fs';
import { join } from 'path';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin } from '../common/auth';

const LANGS: Language[] = ['en', 'ja', 'zh'];
const ALLOWED = ['audio/mpeg', 'audio/mp4', 'audio/x-m4a', 'audio/aac', 'audio/wav', 'audio/x-wav', 'audio/wave'];
const EXT: Record<string, string> = { 'audio/mpeg': 'mp3', 'audio/mp4': 'm4a', 'audio/x-m4a': 'm4a', 'audio/aac': 'aac', 'audio/wav': 'wav', 'audio/x-wav': 'wav', 'audio/wave': 'wav' };
export const MAX_AUDIO_BYTES = 2 * 1024 * 1024;

/** Quản lý file phát âm của từng từ ở từng ngôn ngữ (lưu trên ổ đĩa máy chủ, phục vụ qua /uploads) */
@Injectable()
export class AudioService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService, private readonly config: ConfigService) {}

  private get dir() { return this.config.get<string>('UPLOAD_DIR') ?? './uploads'; }
  private get base() { return (this.config.get<string>('PUBLIC_BASE_URL') ?? '').replace(/\/$/, ''); }

  /** Thống kê và danh sách từ còn thiếu audio */
  async missing(language?: Language, take = 100) {
    const langs = language ? [language] : LANGS;
    const words = await this.prisma.word.findMany({
      where: { OR: langs.map((l) => ({ audio: { none: { language: l } } })) },
      select: { id: true, vietnamese: true, english: true, japanese: true, chinese: true, audio: { select: { language: true } } },
      orderBy: { id: 'asc' }, take,
    });
    const counts = await Promise.all(LANGS.map(async (l) => [l, await this.prisma.word.count({ where: { audio: { none: { language: l } } } })] as const));
    return {
      missingByLanguage: Object.fromEntries(counts),
      items: words.map((w) => ({ ...w, missing: langs.filter((l) => !w.audio.some((a) => a.language === l)) })),
    };
  }

  async upload(by: AdminPrincipal, wordId: string, language: Language, file?: Express.Multer.File) {
    if (!file) throw new BadRequestException('Chưa chọn file');
    if (!ALLOWED.includes(file.mimetype)) throw new BadRequestException('Chỉ nhận file mp3, m4a, aac hoặc wav');
    if (file.size > MAX_AUDIO_BYTES) throw new BadRequestException('File tối đa 2 MB');
    if (!(await this.prisma.word.findUnique({ where: { id: wordId }, select: { id: true } }))) throw new NotFoundException('Không tìm thấy từ');
    const name = `${wordId}.${language}.${EXT[file.mimetype]}`;
    await fs.mkdir(join(this.dir, 'audio'), { recursive: true });
    await fs.writeFile(join(this.dir, 'audio', name), file.buffer);
    const url = `${this.base}/uploads/audio/${name}?v=${Date.now()}`;
    const asset = await this.prisma.audioAsset.upsert({
      where: { wordId_language: { wordId, language } },
      create: { wordId, language, url, sizeBytes: file.size },
      update: { url, sizeBytes: file.size },
    });
    await this.audit.log(by.id, 'update', 'audio', asset.id, { wordId, language });
    return asset;
  }

  async remove(by: AdminPrincipal, wordId: string, language: Language) {
    const asset = await this.prisma.audioAsset.findUnique({ where: { wordId_language: { wordId, language } } });
    if (!asset) throw new NotFoundException('Chưa có audio');
    await this.prisma.audioAsset.delete({ where: { id: asset.id } });
    await this.audit.log(by.id, 'delete', 'audio', asset.id, { wordId, language });
    return { ok: true };
  }
}

@Controller('admin/audio')
export class AudioController {
  constructor(private readonly audio: AudioService) {}

  @Get('missing') missing(@Query('language') language?: Language) {
    if (language && !LANGS.includes(language)) throw new BadRequestException('Ngôn ngữ không hợp lệ');
    return this.audio.missing(language);
  }

  @Post(':wordId/:language')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_AUDIO_BYTES + 1 } }))
  upload(@CurrentAdmin() by: AdminPrincipal, @Param('wordId') wordId: string,
         @Param('language', new ParseEnumPipe(Language)) language: Language, @UploadedFile() file?: Express.Multer.File) {
    return this.audio.upload(by, wordId, language, file);
  }

  @Delete(':wordId/:language')
  remove(@CurrentAdmin() by: AdminPrincipal, @Param('wordId') wordId: string, @Param('language', new ParseEnumPipe(Language)) language: Language) {
    return this.audio.remove(by, wordId, language);
  }
}

@Module({ controllers: [AudioController], providers: [AudioService] })
export class AudioModule {}
