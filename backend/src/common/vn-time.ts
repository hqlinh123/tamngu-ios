/** Ngày, tuần theo giờ Việt Nam (UTC+7, không có giờ mùa hè) */
const OFFSET = 7 * 3600_000;

export function vnDayKey(d: Date = new Date()) {
  return new Date(d.getTime() + OFFSET).toISOString().slice(0, 10);
}

/** Khoá tuần ISO, ví dụ 2026-W51 (tuần bắt đầu Thứ Hai) */
export function vnWeekKey(d: Date = new Date()) {
  const local = new Date(d.getTime() + OFFSET);
  const t = new Date(Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate()));
  const day = t.getUTCDay() || 7;
  t.setUTCDate(t.getUTCDate() + 4 - day);
  const yearStart = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
  const week = Math.ceil(((t.getTime() - yearStart.getTime()) / 86400_000 + 1) / 7);
  return `${t.getUTCFullYear()}-W${String(week).padStart(2, '0')}`;
}

/** Các khoá ngày yyyy-MM-dd từ Thứ Hai tới Chủ Nhật của tuần chứa d */
export function vnWeekDays(d: Date = new Date()) {
  const local = new Date(d.getTime() + OFFSET);
  const day = local.getUTCDay() || 7;
  const monday = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate() - (day - 1));
  return Array.from({ length: 7 }, (_, i) => new Date(monday + i * 86400_000).toISOString().slice(0, 10));
}

/** Thứ trong tuần 1 (Thứ Hai) … 7 (Chủ Nhật) của ngày yyyy-MM-dd */
export function isoWeekday(dayKey: string) {
  return new Date(`${dayKey}T00:00:00Z`).getUTCDay() || 7;
}

/** Thời điểm UTC của "dayKey hh:mm" giờ Việt Nam */
export function vnDateTime(dayKey: string, hhmm: string) {
  return new Date(`${dayKey}T${hhmm}:00+07:00`);
}
