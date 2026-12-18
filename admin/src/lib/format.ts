/** Định dạng số kiểu Việt Nam: 12 480 */
export function num(n: number | null | undefined) {
  if (n === null || n === undefined || Number.isNaN(n)) return '—';
  return Math.round(n).toLocaleString('vi-VN').replace(/\./g, ' ');
}

export function pct(v: number | null | undefined, digits = 0) {
  if (v === null || v === undefined || Number.isNaN(v)) return '—';
  return `${(v * 100).toFixed(digits).replace('.', ',')}%`;
}

export function vnd(n: number | null | undefined) {
  if (n === null || n === undefined) return '—';
  if (n >= 1_000_000_000) return `${(n / 1_000_000_000).toFixed(1).replace('.', ',')} tỷ ₫`;
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(1).replace('.', ',')} triệu ₫`;
  return `${num(n)} ₫`;
}

export function dateTime(iso: string | null | undefined) {
  if (!iso) return '—';
  const d = new Date(iso);
  return d.toLocaleString('vi-VN', { day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' });
}

export function date(iso: string | null | undefined) {
  if (!iso) return '—';
  return new Date(iso).toLocaleDateString('vi-VN', { day: '2-digit', month: '2-digit', year: 'numeric' });
}

/** "2026-12-18" → "18/12" */
export function shortDay(day: string) {
  const [, m, d] = day.split('-');
  return `${d}/${m}`;
}

export const LANG_NAME: Record<string, string> = { en: 'Anh', ja: 'Nhật', zh: 'Trung' };
export const STATUS_NAME: Record<string, string> = {
  DRAFT: 'Bản nháp', PENDING_REVIEW: 'Chờ duyệt', APPROVED: 'Đã duyệt', ARCHIVED: 'Lưu trữ',
};
export const ROLE_NAME: Record<string, string> = { OWNER: 'Chủ sở hữu', EDITOR: 'Biên tập', VIEWER: 'Chỉ xem' };
export const ACTION_NAME: Record<string, string> = {
  create: 'thêm', update: 'sửa', delete: 'xoá', approve: 'duyệt', reject: 'từ chối', publish: 'xuất bản', import: 'nhập', login: 'đăng nhập',
};
export const ENTITY_NAME: Record<string, string> = {
  word: 'từ', unit: 'bộ từ', lesson: 'bài học', article: 'bài đọc', audio: 'audio', ai_item: 'nội dung AI', app_user: 'người dùng',
  admin: 'tài khoản quản trị', setting: 'cài đặt', release: 'bản nội dung', tutor: 'giáo viên', booking: 'lịch học', trap: 'cặp bẫy', plan: 'gói Premium',
};

const TIME = /^([01]\d|2[0-3]):[0-5]\d$/;

/** "19:00, 7:30 20:30" → ["07:30", "19:00", "20:30"]; null nếu có giờ sai định dạng */
export function parseTimes(raw: string): string[] | null {
  const list = raw.split(/[,\s]+/).map((t) => t.trim()).filter(Boolean).map((t) => (/^\d:\d\d$/.test(t) ? `0${t}` : t));
  if (list.some((t) => !TIME.test(t))) return null;
  return [...new Set(list)].sort();
}

/** Thay biến {phut}, {bai}… bằng giá trị mẫu để xem trước; giống cách app iOS làm */
export function renderTemplate(text: string, values: Record<string, string>, known: string[]) {
  let s = text;
  for (const [k, v] of Object.entries(values)) s = s.split(`{${k}}`).join(v);
  for (const k of known) s = s.split(`{${k}}`).join('');
  return s.replace(/ · {2}· /g, ' · ').replace(/^[ ·]+|[ ·]+$/g, '');
}

/** Biến trong câu không thuộc danh sách cho phép */
export function unknownPlaceholders(text: string, known: string[]) {
  return [...new Set([...text.matchAll(/\{([^}]*)\}/g)].map((m) => m[1]).filter((p) => !known.includes(p)))];
}

/** 1260 → "21:00" */
export const clock = (m: number) => `${String(Math.floor(m / 60) % 24).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
