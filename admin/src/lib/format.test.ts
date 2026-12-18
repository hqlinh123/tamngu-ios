import { describe, expect, it } from 'vitest';
import { num, pct, shortDay, vnd } from './format';
import { adminTarget } from './session';

describe('định dạng', () => {
  it('số theo kiểu Việt Nam', () => {
    expect(num(12480)).toBe('12 480');
    expect(num(null)).toBe('—');
  });
  it('phần trăm', () => {
    expect(pct(0.046, 1)).toBe('4,6%');
    expect(pct(0.31)).toBe('31%');
    expect(pct(null)).toBe('—');
  });
  it('tiền', () => {
    expect(vnd(899000)).toBe('899 000 ₫');
    expect(vnd(12_500_000)).toBe('12,5 triệu ₫');
  });
  it('ngày ngắn', () => expect(shortDay('2026-12-08')).toBe('08/12'));
});

describe('proxy', () => {
  it('ghép đúng đường dẫn backend', () => {
    expect(adminTarget(['words', 'station'], '?q=a')).toBe('http://localhost:4000/v1/admin/words/station?q=a');
    expect(adminTarget(['words', 'nhà ga'], '')).toContain('nh%C3%A0%20ga');
  });
  it('chặn đường dẫn thoát khỏi /v1/admin', () => {
    expect(() => adminTarget(['..', 'content'], '')).toThrow();
  });
});
