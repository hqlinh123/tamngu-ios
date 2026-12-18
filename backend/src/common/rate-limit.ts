import { HttpException, HttpStatus } from '@nestjs/common';

/**
 * Giới hạn số lần gọi theo khoá (IP, email…) trong một cửa sổ thời gian. Lưu trong bộ nhớ:
 * đủ cho một máy chủ; khi chạy nhiều máy chủ thì chuyển sang Redis.
 */
export class RateLimiter {
  private hits = new Map<string, number[]>();
  constructor(private readonly limit: number, private readonly windowMs: number) {}

  hit(key: string) {
    const now = Date.now();
    const list = (this.hits.get(key) ?? []).filter((t) => t > now - this.windowMs);
    if (list.length >= this.limit) {
      throw new HttpException('Bạn thử quá nhiều lần, vui lòng đợi một lát rồi thử lại', HttpStatus.TOO_MANY_REQUESTS);
    }
    list.push(now);
    this.hits.set(key, list);
    if (this.hits.size > 50_000) this.hits.clear();
  }

  reset(key: string) { this.hits.delete(key); }
}
