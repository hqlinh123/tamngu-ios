import {
  BadRequestException, Body, Controller, Get, HttpCode, HttpException, HttpStatus, Injectable, Module, Post, UseGuards,
} from '@nestjs/common';
import { Type } from 'class-transformer';
import { ArrayMaxSize, ArrayMinSize, IsBase64, IsIn, IsOptional, IsString, MaxLength, MinLength, ValidateNested } from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { Public } from '../common/auth';
import { vnDayKey } from '../common/vn-time';
import { SettingsModule, SettingsService } from '../settings/settings';
import { AppAuthGuard, AppAuthModule, AppPrincipal, CurrentUser } from '../app-auth/app-auth';
import { ClaudeClient, ClaudeMessage, extractJson } from './claude';

class ChatTurn {
  @IsIn(['user', 'assistant']) role: 'user' | 'assistant';
  @IsString() @MinLength(1) @MaxLength(1000) text: string;
}
export class RoleplayDto {
  @IsIn(['en', 'ja', 'zh']) language: 'en' | 'ja' | 'zh';
  @IsOptional() @IsString() @MaxLength(200) scenario?: string;
  @ValidateNested({ each: true }) @Type(() => ChatTurn) @ArrayMinSize(1) @ArrayMaxSize(30) history: ChatTurn[];
}
export class TutorDto {
  @IsString() @MinLength(1) @MaxLength(2000) question: string;
  /** Ảnh JPEG/PNG mã hoá base64, tối đa ~3 MB */
  @IsOptional() @IsBase64() @MaxLength(4_200_000) image?: string;
  @IsOptional() @IsIn(['image/jpeg', 'image/png']) imageType?: string;
}

const LANG = { en: 'tiếng Anh', ja: 'tiếng Nhật', zh: 'tiếng Trung (giản thể)' } as const;

export class AiQuotaExceeded extends HttpException {
  constructor() { super({ message: 'Bạn đã dùng hết lượt AI miễn phí hôm nay', code: 'AI_QUOTA' }, HttpStatus.PAYMENT_REQUIRED); }
}

@Injectable()
export class AiAppService {
  constructor(private readonly prisma: PrismaService, private readonly settings: SettingsService, readonly claude: ClaudeClient) {}

  private async limit() { return Number((await this.settings.all()).aiFreeTurnsPerDay) || 0; }

  private async isPremium(id: string) {
    const u = await this.prisma.appUser.findUniqueOrThrow({ where: { id }, select: { plan: true, premiumUntil: true } });
    return u.plan === 'PREMIUM' && (!u.premiumUntil || u.premiumUntil > new Date());
  }

  /** Số lượt còn lại hôm nay; null = không giới hạn (Premium) */
  async remaining(id: string): Promise<number | null> {
    if (await this.isPremium(id)) return null;
    const u = await this.prisma.appUser.findUniqueOrThrow({ where: { id }, select: { aiDay: true, aiTurnsUsed: true } });
    const used = u.aiDay === vnDayKey() ? u.aiTurnsUsed : 0;
    return Math.max(0, (await this.limit()) - used);
  }

  /** Trừ một lượt (nguyên tử). Trả về hàm hoàn lượt nếu gọi AI thất bại. */
  private async consume(id: string): Promise<() => Promise<void>> {
    if (await this.isPremium(id)) return async () => {};
    const today = vnDayKey(), limit = await this.limit();
    let n = (await this.prisma.appUser.updateMany({ where: { id, aiDay: today, aiTurnsUsed: { lt: limit } }, data: { aiTurnsUsed: { increment: 1 } } })).count;
    if (!n && limit > 0) n = (await this.prisma.appUser.updateMany({ where: { id, OR: [{ aiDay: null }, { aiDay: { not: today } }] }, data: { aiDay: today, aiTurnsUsed: 1 } })).count;
    if (!n) throw new AiQuotaExceeded();
    return async () => { await this.prisma.appUser.updateMany({ where: { id, aiDay: today, aiTurnsUsed: { gt: 0 } }, data: { aiTurnsUsed: { decrement: 1 } } }); };
  }

  private async run<T>(id: string, work: () => Promise<T>) {
    const refund = await this.consume(id);
    try {
      const result = await work();
      return { ...result, remaining: await this.remaining(id) };
    } catch (e) { await refund(); throw e; }
  }

  roleplay(user: AppPrincipal, dto: RoleplayDto) {
    if (dto.history[dto.history.length - 1].role !== 'user') throw new BadRequestException('Tin nhắn cuối phải là của người học');
    return this.run(user.id, async () => {
      const system = [
        `Bạn là bạn trò chuyện giúp người Việt luyện ${LANG[dto.language]}. Tình huống: ${dto.scenario ?? 'trò chuyện hằng ngày'}.`,
        `Đóng vai nhân vật trong tình huống, trả lời ngắn (tối đa 2 câu) bằng ${LANG[dto.language]} ở trình độ sơ – trung cấp.`,
        'Nếu câu cuối của người học sai ngữ pháp hoặc dùng từ chưa tự nhiên, giải thích ngắn gọn bằng tiếng Việt và đưa câu đúng.',
        'Chỉ trả về JSON đúng dạng: {"correction": string hoặc null, "reply": string, "translation": string (nghĩa tiếng Việt của reply)}.',
      ].join('\n');
      const messages: ClaudeMessage[] = dto.history.map((t) => ({ role: t.role, content: t.text }));
      while (messages.length && messages[0].role !== 'user') messages.shift();
      const text = await this.claude.complete(system, messages, 500);
      const out = extractJson<{ correction?: string | null; reply?: string; translation?: string }>(text);
      const reply = out?.reply?.trim() || text;
      return {
        messages: [
          ...(out?.correction ? [{ role: 'correction' as const, text: out.correction }] : []),
          { role: 'assistant' as const, text: reply, translation: out?.translation ?? null },
        ],
      };
    });
  }

  tutor(user: AppPrincipal, dto: TutorDto) {
    if (dto.image && Buffer.byteLength(dto.image, 'base64') > 3_000_000) throw new BadRequestException('Ảnh quá lớn (tối đa 3 MB)');
    return this.run(user.id, async () => {
      const system = 'Bạn là gia sư ngoại ngữ (Anh, Nhật, Trung) cho người Việt. Giải thích bằng tiếng Việt, rõ ràng, có ví dụ ngắn. ' +
        'Nếu là bài tập trong ảnh thì giải từng câu và nói vì sao. Không trả lời nội dung ngoài việc học ngoại ngữ.';
      const content: ClaudeMessage['content'] = dto.image
        ? [{ type: 'image', source: { type: 'base64', media_type: dto.imageType ?? 'image/jpeg', data: dto.image } }, { type: 'text', text: dto.question }]
        : dto.question;
      const text = await this.claude.complete(system, [{ role: 'user', content }], 900);
      return { message: { role: 'assistant' as const, text } };
    });
  }
}

@Public()
@UseGuards(AppAuthGuard)
@Controller('ai')
export class AiAppController {
  constructor(private readonly ai: AiAppService) {}
  @Get('quota') async quota(@CurrentUser() u: AppPrincipal) { return { remaining: await this.ai.remaining(u.id), enabled: this.ai.claude.enabled }; }
  @Post('roleplay') @HttpCode(200) roleplay(@CurrentUser() u: AppPrincipal, @Body() dto: RoleplayDto) { return this.ai.roleplay(u, dto); }
  @Post('tutor') @HttpCode(200) tutor(@CurrentUser() u: AppPrincipal, @Body() dto: TutorDto) { return this.ai.tutor(u, dto); }
}

@Module({ imports: [AppAuthModule, SettingsModule], controllers: [AiAppController], providers: [AiAppService, ClaudeClient], exports: [ClaudeClient] })
export class AiAppModule {}
