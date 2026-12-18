import { Injectable, Logger, ServiceUnavailableException } from '@nestjs/common';

export type ClaudeContent = string | ({ type: 'text'; text: string } | { type: 'image'; source: { type: 'base64'; media_type: string; data: string } })[];
export interface ClaudeMessage { role: 'user' | 'assistant'; content: ClaudeContent }

/** Gọi Claude Messages API. Khoá API chỉ nằm trên máy chủ, app không bao giờ thấy. */
@Injectable()
export class ClaudeClient {
  private readonly log = new Logger('Claude');
  /** Thay bằng hàm giả trong test */
  fetcher: typeof fetch = (...args) => fetch(...args);

  get enabled() { return !!process.env.ANTHROPIC_API_KEY; }

  async complete(system: string, messages: ClaudeMessage[], maxTokens = 600): Promise<string> {
    const key = process.env.ANTHROPIC_API_KEY;
    if (!key) throw new ServiceUnavailableException('Tính năng AI chưa được bật trên máy chủ');
    const res = await this.fetcher('https://api.anthropic.com/v1/messages', {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-api-key': key, 'anthropic-version': '2023-06-01' },
      body: JSON.stringify({ model: process.env.ANTHROPIC_MODEL ?? 'claude-sonnet-5-5', max_tokens: maxTokens, system, messages }),
      signal: AbortSignal.timeout(45_000),
    });
    if (!res.ok) {
      this.log.error(`Claude API ${res.status}: ${(await res.text()).slice(0, 300)}`);
      throw new ServiceUnavailableException('AI đang bận, bạn thử lại sau ít phút nhé');
    }
    const json = (await res.json()) as { content?: { type: string; text?: string }[] };
    return (json.content ?? []).filter((c) => c.type === 'text').map((c) => c.text ?? '').join('').trim();
  }
}

/** Lấy object JSON đầu tiên trong câu trả lời (Claude đôi khi bọc trong ```json) */
export function extractJson<T>(text: string): T | undefined {
  const start = text.indexOf('{'), end = text.lastIndexOf('}');
  if (start < 0 || end <= start) return undefined;
  try { return JSON.parse(text.slice(start, end + 1)) as T; } catch { return undefined; }
}
