import { clock, renderTemplate, unknownPlaceholders } from './format';
import { describe, expect, it } from 'vitest';
import { num, parseTimes, pct, shortDay, vnd } from './format';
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

describe('parseTimes', () => {
  it('chuẩn hoá, sắp xếp, bỏ trùng', () => expect(parseTimes('20:30, 7:30 19:00,19:00')).toEqual(['07:30', '19:00', '20:30']));
  it('ô trống là nghỉ', () => expect(parseTimes('  ')).toEqual([]));
  it('giờ sai định dạng', () => { expect(parseTimes('25:00')).toBeNull(); expect(parseTimes('19h')).toBeNull(); });
});

describe('mẫu thông báo nhắc học', () => {
  const known = ['phut', 'bai', 'tu', 'doc', 'nghia', 'tam_ngu'];
  it('thay biến bằng giá trị mẫu', () => expect(renderTemplate('Còn {phut} phút. Bài: {bai}.', { phut: '15', bai: 'Đặt phòng' }, known)).toBe('Còn 15 phút. Bài: Đặt phòng.'));
  it('bỏ biến thiếu giá trị và dấu chấm giữa thừa', () => expect(renderTemplate('{doc} · {nghia} · {tam_ngu}', { nghia: 'nhà ga' }, known)).toBe('nhà ga'));
  it('phát hiện biến lạ', () => expect(unknownPlaceholders('Chào {ten}, còn {phut} {ten}', known)).toEqual(['ten']));
  it('đổi phút thành giờ', () => { expect(clock(1260)).toBe('21:00'); expect(clock(450)).toBe('07:30'); });
});
