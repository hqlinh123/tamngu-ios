import { Language, PrismaClient } from '@prisma/client';

interface CourseJson {
  entries: { word: Record<string, string | undefined>; sentences: Partial<Record<Language, { text: string; reading?: string; vietnamese: string; tokens: string[] }>> }[];
  units: { id: string; title: string; icon: string; lessons: string[][] }[];
  articles: { id: string; language: Language; title: string; vietnameseTitle: string; level: string; minutes: number; glyph: string; paragraphs: unknown[] }[];
  traps?: { id: string; japanese: string; japaneseReading: string; japaneseMeaning: string; chinese: string; chineseReading: string; chineseMeaning: string; tip?: string }[];
}

/** Nạp nội dung khoá học (định dạng course.json của app iOS) vào cơ sở dữ liệu. Chạy lại nhiều lần không bị trùng. */
export async function seedContent(prisma: PrismaClient, course: CourseJson) {
  for (const [i, u] of course.units.entries()) {
    await prisma.unit.upsert({
      where: { id: u.id },
      create: { id: u.id, title: u.title, icon: u.icon, position: i + 1, published: true },
      update: { title: u.title, icon: u.icon },
    });
  }
  const unitOf = new Map<string, string>();
  for (const u of course.units) for (const l of u.lessons) for (const w of l) unitOf.set(w, u.id);

  for (const e of course.entries) {
    const w = e.word;
    const id = w.id!;
    const fields = {
      vietnamese: w.vietnamese!, english: w.english!, ipa: w.ipa ?? null, japanese: w.japanese!, kana: w.kana ?? null,
      romaji: w.romaji ?? null, chinese: w.chinese!, pinyin: w.pinyin ?? null, hanViet: w.hanViet ?? null,
      partOfSpeech: w.partOfSpeech ?? null, level: w.level ?? 'A1', unitId: unitOf.get(id) ?? null,
    };
    await prisma.word.upsert({ where: { id }, create: { id, ...fields, status: 'APPROVED', source: 'seed' }, update: fields });
    for (const [language, s] of Object.entries(e.sentences) as [Language, NonNullable<CourseJson['entries'][number]['sentences'][Language]>][]) {
      const data = { text: s.text, reading: s.reading ?? null, vietnamese: s.vietnamese, tokens: s.tokens };
      await prisma.sentence.upsert({ where: { wordId_language: { wordId: id, language } }, create: { wordId: id, language, ...data }, update: data });
    }
  }

  for (const u of course.units) {
    for (const [i, words] of u.lessons.entries()) {
      const existing = await prisma.lesson.findUnique({ where: { unitId_position: { unitId: u.id, position: i + 1 } } });
      if (existing) continue;
      await prisma.lesson.create({
        data: { unitId: u.id, position: i + 1, words: { create: words.map((wordId, j) => ({ wordId, position: j + 1 })) } },
      });
    }
  }

  for (const a of course.articles) {
    const data = { language: a.language, title: a.title, vietnameseTitle: a.vietnameseTitle, level: a.level, minutes: a.minutes,
                   glyph: a.glyph, paragraphs: a.paragraphs.map((p) => { const { tokens, ...rest } = p as Record<string, unknown>; void tokens; return rest; }) as never };
    await prisma.article.upsert({ where: { id: a.id }, create: { id: a.id, ...data, status: 'APPROVED', source: 'seed' }, update: data });
  }
  for (const t of course.traps ?? []) {
    const { id, ...data } = t;
    await prisma.trapPair.upsert({ where: { id }, create: { id, ...data, status: 'APPROVED' }, update: data });
  }
}
