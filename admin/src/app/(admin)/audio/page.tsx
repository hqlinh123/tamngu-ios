'use client';
import { useState } from 'react';
import { PageHeader, Stat, ErrorBox, Loading, Empty, LangTag, Seg, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { LANG_NAME, num } from '@/lib/format';
import type { Lang } from '@/lib/types';

interface Missing {
  missingByLanguage: Record<Lang, number>;
  items: { id: string; vietnamese: string; english: string; japanese: string; chinese: string; missing: Lang[] }[];
}

export default function AudioPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const [lang, setLang] = useState<'' | Lang>('');
  const data = useApi<Missing>(`audio/missing${lang ? `?language=${lang}` : ''}`);

  async function upload(wordId: string, l: Lang, file: File) {
    const fd = new FormData(); fd.append('file', file);
    try { await api.post(`audio/${wordId}/${l}`, fd); toast.show(`Đã tải audio ${LANG_NAME[l]} cho "${wordId}"`); void data.reload(); }
    catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  }

  return (
    <>
      <PageHeader title="Audio" subtitle="File phát âm cho từng từ ở 3 ngôn ngữ (mp3, m4a, aac, wav · tối đa 2 MB). Khi chưa có file, app dùng giọng đọc của iPhone." />
      <div className="stats">
        {(['en', 'ja', 'zh'] as Lang[]).map((l) => <Stat key={l} label={`Thiếu audio tiếng ${LANG_NAME[l]}`} value={data.data ? num(data.data.missingByLanguage[l]) : '…'} color="var(--warn-ink)" />)}
      </div>
      <Seg label="Ngôn ngữ" value={lang} onChange={setLang} options={[{ value: '', label: 'Tất cả' }, { value: 'en', label: 'Anh' }, { value: 'ja', label: 'Nhật' }, { value: 'zh', label: 'Trung' }]} />
      <ErrorBox message={data.error} />
      <div className="table-wrap">
        <table className="t">
          <thead><tr><th>Từ</th><th>Anh</th><th>Nhật</th><th>Trung</th><th>Còn thiếu</th>{canEdit && <th>Tải lên</th>}</tr></thead>
          <tbody>
            {data.loading && !data.data && <tr><td colSpan={6}><Loading /></td></tr>}
            {data.data?.items.map((w) => (
              <tr key={w.id}>
                <td><b>{w.vietnamese}</b><div className="tiny muted">{w.id}</div></td>
                <td>{w.english}</td><td className="jp">{w.japanese}</td><td className="zh">{w.chinese}</td>
                <td>{w.missing.map((l) => <LangTag key={l} lang={l} />)}</td>
                {canEdit && <td><div className="row">{w.missing.map((l) => (
                  <label key={l} className="btn sm"><Icon name="upload" size={14} />{LANG_NAME[l]}
                    <input type="file" hidden accept="audio/mpeg,audio/mp4,audio/x-m4a,audio/aac,audio/wav"
                      onChange={(e) => { const f = e.target.files?.[0]; if (f) void upload(w.id, l, f); e.target.value = ''; }} />
                  </label>
                ))}</div></td>}
              </tr>
            ))}
          </tbody>
        </table>
        {data.data?.items.length === 0 && <Empty>Tất cả từ đã có đủ audio 🎉</Empty>}
      </div>
      {toast.node}
    </>
  );
}
