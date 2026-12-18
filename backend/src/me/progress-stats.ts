import { vnDayKey, vnWeekDays } from '../common/vn-time';

/** Tiến độ app gửi lên (LearnerProgress, chỉ những trường máy chủ cần đọc) */
export interface ProgressJson {
  totalXP?: number;
  activity?: Record<string, { minutes?: number; xp?: number; lessons?: number }>;
  cards?: Record<string, { interval?: number; reps?: number }>;
  dailyGoalMinutes?: number;
  languages?: string[];
}

const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : 0);

/** Tính các số liệu tóm tắt để lưu vào cột (bảng xếp hạng, trang quản trị) */
export function progressStats(p: ProgressJson, now = new Date()) {
  const activity = p.activity && typeof p.activity === 'object' ? p.activity : {};
  const studied = (key: string) => num(activity[key]?.minutes) > 0;
  // Chuỗi ngày: hôm nay chưa học thì vẫn tính tới hôm qua
  let day = new Date(now);
  if (!studied(vnDayKey(day))) day = new Date(day.getTime() - 86400_000);
  let streak = 0;
  while (studied(vnDayKey(day)) && streak < 5000) { streak++; day = new Date(day.getTime() - 86400_000); }
  const weekXp = vnWeekDays(now).reduce((s, k) => s + num(activity[k]?.xp), 0);
  const cards = p.cards && typeof p.cards === 'object' ? Object.values(p.cards) : [];
  const mastered = cards.filter((c) => num(c?.reps) > 0 && num(c?.interval) >= 21 * 86400).length;
  return {
    totalXp: Math.max(0, Math.round(num(p.totalXP))),
    streakDays: streak,
    weekXp: Math.max(0, Math.round(weekXp)),
    masteredWords: mastered,
    todayMinutes: num(activity[vnDayKey(now)]?.minutes),
  };
}
