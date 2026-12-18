export type Lang = 'en' | 'ja' | 'zh';
export type ContentStatus = 'DRAFT' | 'PENDING_REVIEW' | 'APPROVED' | 'ARCHIVED';
export type Role = 'OWNER' | 'EDITOR' | 'VIEWER';

export interface Page<T> { items: T[]; total: number; page: number; pageSize: number }

export interface Admin { id: string; email: string; name: string; role: Role; active?: boolean; lastLoginAt?: string | null; createdAt?: string }

export interface Sentence { id?: string; language: Lang; text: string; reading?: string | null; vietnamese: string; tokens: string[] }
export interface Word {
  id: string; vietnamese: string; english: string; ipa?: string | null; japanese: string; kana?: string | null; romaji?: string | null;
  chinese: string; pinyin?: string | null; hanViet?: string | null; partOfSpeech?: string | null; level: string; status: ContentStatus;
  source: string; unitId: string | null; unit?: { id: string; title: string } | null; sentences: Sentence[];
  audio: { language: Lang; url: string }[]; audioLanguages: Lang[]; missingAudio: Lang[]; updatedAt: string;
}
export interface WordStats { total: number; missingAudio: number; pendingAi: number; updatedToday: number; byStatus: Record<string, number> }

export interface LessonWord { wordId: string; position: number; word: { id: string; vietnamese: string; english: string; japanese: string; chinese: string; status: ContentStatus } }
export interface Lesson { id: string; unitId: string; position: number; title: string | null; published: boolean; words: LessonWord[] }
export interface Unit { id: string; title: string; icon: string; position: number; published: boolean; lessons: Lesson[]; _count: { words: number } }

export interface Paragraph { text: string; reading?: string; vietnamese: string }
export interface Article { id: string; language: Lang; title: string; vietnameseTitle: string; level: string; minutes: number; glyph: string; status: ContentStatus; source: string; paragraphs: Paragraph[]; updatedAt: string }

export interface AiItem { id: string; kind: 'WORDS' | 'SENTENCES' | 'ARTICLE' | 'GAME_SET'; title: string; summary: string; payload: Record<string, unknown>; status: 'PENDING' | 'APPROVED' | 'REJECTED'; note?: string | null; createdAt: string; reviewedAt?: string | null }

export interface AppUser {
  id: string; email: string; name: string; plan: 'FREE' | 'PREMIUM'; premiumUntil: string | null; blocked: boolean; languages: Lang[];
  dailyGoalMinutes: number; totalXp: number; streakDays: number; lastActiveAt: string | null; createdAt: string;
}
export interface Payment { id: string; provider: string; productId: string; amount: number; status: string; createdAt: string; user?: { email: string; name: string } }
export interface UserDetail extends AppUser { payments: Payment[]; bookings: Booking[]; activity30d: Record<string, number> }

export interface Tutor { id: string; name: string; initial: string; language: Lang; headline: string; tags: string[]; rating: number; priceVnd: number; active: boolean; availability: Record<string, string[]>; sessionMinutes: number; _count?: { bookings: number } }
export interface TrapPair { id: string; japanese: string; japaneseReading: string; japaneseMeaning: string; chinese: string; chineseReading: string; chineseMeaning: string; tip: string | null; status: ContentStatus; updatedAt: string }
export interface Booking { id: string; startsAt: string; status: 'PENDING' | 'PAID' | 'CANCELLED' | 'DONE'; amount: number; method: string; tutor?: { name: string; language?: Lang }; user?: { email: string; name: string } }

export interface Release { version: number; wordCount: number; note: string | null; createdAt: string }
export interface ReleasePreview { version: number; words: number; units: number; lessons: number; articles: number }

export interface AuditEntry { id: string; action: string; entity: string; entityId: string | null; createdAt: string; admin: { name: string; email: string } | null }

export interface Analytics {
  days: number; activeToday: number; avgDailyActive: number; d7Retention: number | null; conversion: number; revenueMonthVnd: number;
  daily: { day: string; active: number }[];
  retention: { day: number; cohort: number; rate: number | null }[];
  funnel: { installs: number; signups: number; firstLesson: number; activeD7: number; premium: number };
  dropoffs: { lessonId: string; title: string; language: string; starts: number; abandonRate: number; topQuestion: string | null }[];
}

export interface Overview {
  content: WordStats; articles: number; units: number; lastRelease: { version: number; createdAt: string; wordCount: number } | null;
  users: { total: number; premium: number; newThisWeek: number }; revenueMonthVnd: number;
  dailyActive: { day: string; active: number }[]; recentActivity: AuditEntry[];
}

export type Settings = Record<string, unknown>;

export interface PremiumProduct {
  id: string; title: string; note: string; badge: string | null; periodMonths: number | null; trialDays: number;
  referencePriceVnd: number; sortOrder: number; active: boolean; updatedAt: string;
}
