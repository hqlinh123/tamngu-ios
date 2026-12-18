/** Đọc CSV theo RFC 4180 (hỗ trợ dấu phẩy, xuống dòng, dấu ngoặc kép trong ô) */
export function parseCsv(text: string): string[][] {
  const rows: string[][] = [];
  let row: string[] = [];
  let cell = '';
  let quoted = false;
  const s = text.replace(/^\uFEFF/, '');
  for (let i = 0; i < s.length; i++) {
    const ch = s[i];
    if (quoted) {
      if (ch === '"') {
        if (s[i + 1] === '"') { cell += '"'; i++; } else quoted = false;
      } else cell += ch;
    } else if (ch === '"') quoted = true;
    else if (ch === ',') { row.push(cell); cell = ''; }
    else if (ch === '\n' || ch === '\r') {
      if (ch === '\r' && s[i + 1] === '\n') i++;
      row.push(cell); cell = '';
      if (row.some((c) => c.trim() !== '')) rows.push(row);
      row = [];
    } else cell += ch;
  }
  row.push(cell);
  if (row.some((c) => c.trim() !== '')) rows.push(row);
  return rows;
}

export function toCsv(rows: (string | number | null | undefined)[][]): string {
  const esc = (v: string | number | null | undefined) => {
    const s = v === null || v === undefined ? '' : String(v);
    return /[",\n\r]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  return '\uFEFF' + rows.map((r) => r.map(esc).join(',')).join('\r\n') + '\r\n';
}

export const WORD_CSV_COLUMNS = [
  'id', 'vietnamese', 'english', 'ipa', 'japanese', 'kana', 'romaji', 'chinese', 'pinyin', 'hanViet',
  'partOfSpeech', 'level', 'unitId', 'status',
  'en_sentence', 'en_vietnamese', 'ja_sentence', 'ja_reading', 'ja_vietnamese', 'ja_tokens',
  'zh_sentence', 'zh_reading', 'zh_vietnamese', 'zh_tokens',
] as const;

/** Tạo mã từ từ nghĩa tiếng Anh: "Boarding gate" → "boarding-gate" */
export function slugify(s: string) {
  return s.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/gi, 'd').toLowerCase()
    .replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 60) || 'tu';
}
