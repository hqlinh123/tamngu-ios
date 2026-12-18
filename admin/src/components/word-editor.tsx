'use client';
import { useState } from 'react';
import { Drawer, ErrorBox, LangTag } from './ui';
import { Icon } from './icons';
import { useCanEdit } from './admin-context';
import { api } from '@/lib/api';
import { LANG_NAME } from '@/lib/format';
import type { ContentStatus, Lang, Sentence, Unit, Word } from '@/lib/types';

const LANGS: Lang[] = ['en', 'ja', 'zh'];
const LEVELS = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

type Form = Omit<Word, 'audio' | 'audioLanguages' | 'missingAudio' | 'updatedAt' | 'unit' | 'source' | 'sentences'> & {
  sentences: Record<Lang, { text: string; reading: string; vietnamese: string; tokens: string }>;
};

function toForm(w?: Word): Form {
  const s = (l: Lang): Form['sentences'][Lang] => {
    const x = w?.sentences.find((y) => y.language === l);
    return { text: x?.text ?? '', reading: x?.reading ?? '', vietnamese: x?.vietnamese ?? '', tokens: x?.tokens.join(' | ') ?? '' };
  };
  return {
    id: w?.id ?? '', vietnamese: w?.vietnamese ?? '', english: w?.english ?? '', ipa: w?.ipa ?? '', japanese: w?.japanese ?? '',
    kana: w?.kana ?? '', romaji: w?.romaji ?? '', chinese: w?.chinese ?? '', pinyin: w?.pinyin ?? '', hanViet: w?.hanViet ?? '',
    partOfSpeech: w?.partOfSpeech ?? '', level: w?.level ?? 'A1', status: w?.status ?? 'DRAFT', unitId: w?.unitId ?? null,
    sentences: { en: s('en'), ja: s('ja'), zh: s('zh') },
  };
}

/** Thêm / sửa một mục từ kèm câu ví dụ và audio cho cả 3 ngôn ngữ */
export function WordEditor({ word, units, onClose, onSaved }: { word?: Word; units: Unit[]; onClose: () => void; onSaved: (w: Word) => void }) {
  const canEdit = useCanEdit();
  const [f, setF] = useState<Form>(() => toForm(word));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string>();
  const [audio, setAudio] = useState(word?.audio ?? []);
  const set = <K extends keyof Form>(k: K, v: Form[K]) => setF((p) => ({ ...p, [k]: v }));
  const setS = (l: Lang, k: keyof Form['sentences'][Lang], v: string) => setF((p) => ({ ...p, sentences: { ...p.sentences, [l]: { ...p.sentences[l], [k]: v } } }));

  async function save() {
    setBusy(true); setError(undefined);
    const sentences: Omit<Sentence, 'id'>[] = LANGS.filter((l) => f.sentences[l].text.trim()).map((l) => ({
      language: l, text: f.sentences[l].text.trim(), reading: f.sentences[l].reading.trim() || undefined,
      vietnamese: f.sentences[l].vietnamese.trim() || f.vietnamese,
      tokens: f.sentences[l].tokens.trim() ? f.sentences[l].tokens.split('|').map((t) => t.trim()).filter(Boolean) : [],
    }));
    const empty = (v: string | null | undefined) => (v && v.trim() ? v.trim() : undefined);
    const body = {
      vietnamese: f.vietnamese.trim(), english: f.english.trim(), ipa: empty(f.ipa), japanese: f.japanese.trim(), kana: empty(f.kana),
      romaji: empty(f.romaji), chinese: f.chinese.trim(), pinyin: empty(f.pinyin), hanViet: empty(f.hanViet), partOfSpeech: empty(f.partOfSpeech),
      level: f.level, status: f.status, unitId: f.unitId || null,
      sentences: sentences.map((s) => ({ ...s, tokens: s.tokens.length ? s.tokens : undefined })),
    };
    try {
      const saved = word
        ? await api.patch<Word>(`words/${word.id}`, body)
        : await api.post<Word>('words', { ...body, id: f.id.trim() || undefined });
      onSaved(saved);
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    } finally { setBusy(false); }
  }

  async function upload(l: Lang, file: File) {
    if (!word) return;
    const fd = new FormData(); fd.append('file', file);
    setError(undefined);
    try {
      const a = await api.post<{ language: Lang; url: string }>(`audio/${word.id}/${l}`, fd);
      setAudio((prev) => [...prev.filter((x) => x.language !== l), { language: l, url: a.url }]);
    } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  }

  const input = (k: keyof Form, label: string, opts: { required?: boolean; cls?: string; placeholder?: string } = {}) => (
    <label className="field">{label}{opts.required && ' *'}
      <input className={`input ${opts.cls ?? ''}`} value={(f[k] as string) ?? ''} placeholder={opts.placeholder}
        disabled={!canEdit} required={opts.required} onChange={(e) => set(k, e.target.value as never)} />
    </label>
  );

  return (
    <Drawer title={word ? `Sửa từ · ${word.vietnamese}` : 'Thêm từ'} onClose={onClose} footer={canEdit && <>
      <button className="btn" onClick={onClose}>Huỷ</button>
      <button className="btn primary" disabled={busy || !f.vietnamese || !f.english || !f.japanese || !f.chinese} onClick={save}>
        {busy ? 'Đang lưu…' : 'Lưu'}
      </button>
    </>}>
      <div className="fields">
        {!word && input('id', 'Mã từ', { placeholder: 'tự tạo từ tiếng Anh' })}
        {input('vietnamese', 'Tiếng Việt', { required: true })}
        <label className="field">Bộ từ
          <select className="select" value={f.unitId ?? ''} disabled={!canEdit} onChange={(e) => set('unitId', e.target.value || null)}>
            <option value="">— Chưa xếp bộ —</option>
            {units.map((u) => <option key={u.id} value={u.id}>{u.title}</option>)}
          </select>
        </label>
        <label className="field">Cấp độ
          <select className="select" value={f.level} disabled={!canEdit} onChange={(e) => set('level', e.target.value)}>{LEVELS.map((l) => <option key={l}>{l}</option>)}</select>
        </label>
        <label className="field">Trạng thái
          <select className="select" value={f.status} disabled={!canEdit} onChange={(e) => set('status', e.target.value as ContentStatus)}>
            <option value="DRAFT">Bản nháp</option><option value="PENDING_REVIEW">Chờ duyệt</option><option value="APPROVED">Đã duyệt (lên app)</option><option value="ARCHIVED">Lưu trữ</option>
          </select>
        </label>
        {input('partOfSpeech', 'Từ loại', { placeholder: 'danh từ, động từ…' })}
      </div>

      {LANGS.map((l) => (
        <fieldset key={l} className="card stack" style={{ padding: 16, margin: 0 }}>
          <legend className="row" style={{ padding: '0 6px', fontWeight: 700 }}><LangTag lang={l} /> Tiếng {LANG_NAME[l]}</legend>
          <div className="fields">
            {l === 'en' && <>{input('english', 'Từ', { required: true })}{input('ipa', 'Phiên âm IPA', { placeholder: '/ˈsteɪʃən/' })}</>}
            {l === 'ja' && <>{input('japanese', 'Từ', { required: true, cls: 'jp' })}{input('kana', 'Kana', { cls: 'jp' })}{input('romaji', 'Romaji')}</>}
            {l === 'zh' && <>{input('chinese', 'Từ', { required: true, cls: 'zh' })}{input('pinyin', 'Pinyin')}{input('hanViet', 'Âm Hán Việt')}</>}
          </div>
          <label className="field">Câu ví dụ
            <input className={`input ${l === 'ja' ? 'jp' : l === 'zh' ? 'zh' : ''}`} value={f.sentences[l].text} disabled={!canEdit} onChange={(e) => setS(l, 'text', e.target.value)} />
          </label>
          <div className="fields">
            {l !== 'en' && <label className="field">Cách đọc câu<input className="input" value={f.sentences[l].reading} disabled={!canEdit} onChange={(e) => setS(l, 'reading', e.target.value)} /></label>}
            <label className="field">Nghĩa tiếng Việt<input className="input" value={f.sentences[l].vietnamese} disabled={!canEdit} onChange={(e) => setS(l, 'vietnamese', e.target.value)} /></label>
          </div>
          <label className="field">Mảnh câu cho bài sắp xếp
            <span className="hint">Ngăn bằng dấu |. Ghép lại phải đúng nguyên câu. {l === 'en' ? 'Bỏ trống để tự tách theo dấu cách.' : 'Tiếng Nhật/Trung nên tách tay, ví dụ: 駅は | どこ | ですか。'}</span>
            <input className="input" value={f.sentences[l].tokens} disabled={!canEdit} onChange={(e) => setS(l, 'tokens', e.target.value)} />
          </label>
          {word && (
            <div className="row small">
              <span className="spacer">Audio: {audio.find((a) => a.language === l)
                ? <audio controls preload="none" src={audio.find((a) => a.language === l)!.url} style={{ height: 32, verticalAlign: 'middle' }} />
                : <span className="badge warn">Chưa có</span>}</span>
              {canEdit && <label className="btn sm"><Icon name="upload" size={15} />Tải lên
                <input type="file" accept="audio/mpeg,audio/mp4,audio/x-m4a,audio/aac,audio/wav" hidden
                  onChange={(e) => { const file = e.target.files?.[0]; if (file) void upload(l, file); e.target.value = ''; }} />
              </label>}
            </div>
          )}
        </fieldset>
      ))}
      {!word && <p className="muted small">Lưu từ trước rồi mới tải audio được.</p>}
      <ErrorBox message={error} />
    </Drawer>
  );
}
