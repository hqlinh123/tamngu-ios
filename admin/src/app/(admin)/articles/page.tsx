'use client';
import { useState } from 'react';
import { PageHeader, ErrorBox, Loading, Empty, StatusBadge, Seg, Drawer, Confirm, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { LANG_NAME, dateTime } from '@/lib/format';
import type { Article, ContentStatus, Lang, Paragraph } from '@/lib/types';

export default function ArticlesPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const [lang, setLang] = useState<'' | Lang>('');
  const list = useApi<Article[]>(`articles${lang ? `?language=${lang}` : ''}`);
  const [editing, setEditing] = useState<Article | 'new' | null>(null);
  const [removing, setRemoving] = useState<Article | null>(null);
  return (
    <>
      <PageHeader title="Bài đọc" subtitle="Báo tam ngữ: mỗi đoạn có câu gốc, cách đọc và nghĩa tiếng Việt">
        {canEdit && <button className="btn primary" onClick={() => setEditing('new')}><Icon name="plus" size={16} />Thêm bài đọc</button>}
      </PageHeader>
      <Seg label="Ngôn ngữ" value={lang} onChange={setLang} options={[{ value: '', label: 'Tất cả' }, { value: 'en', label: 'Anh' }, { value: 'ja', label: 'Nhật' }, { value: 'zh', label: 'Trung' }]} />
      <ErrorBox message={list.error} />
      <div className="table-wrap"><table className="t">
        <thead><tr><th>Tiêu đề</th><th>Ngôn ngữ</th><th>Cấp</th><th>Đoạn</th><th>Trạng thái</th><th>Cập nhật</th>{canEdit && <th />}</tr></thead>
        <tbody>
          {list.loading && !list.data && <tr><td colSpan={7}><Loading /></td></tr>}
          {list.data?.map((a) => (
            <tr key={a.id} className="click" onClick={() => setEditing(a)}>
              <td><b className={a.language === 'ja' ? 'jp' : a.language === 'zh' ? 'zh' : ''}>{a.title}</b><div className="tiny muted">{a.vietnameseTitle}{a.source === 'ai' && ' · AI'}</div></td>
              <td>{LANG_NAME[a.language]}</td><td>{a.level}</td><td>{a.paragraphs.length}</td>
              <td><StatusBadge status={a.status} /></td><td className="small muted">{dateTime(a.updatedAt)}</td>
              {canEdit && <td onClick={(e) => e.stopPropagation()}><button className="btn sm danger" aria-label="Xoá" onClick={() => setRemoving(a)}><Icon name="trash" size={14} /></button></td>}
            </tr>
          ))}
        </tbody>
      </table>{list.data?.length === 0 && <Empty>Chưa có bài đọc</Empty>}</div>
      {editing && <ArticleEditor article={editing === 'new' ? undefined : editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast.show('Đã lưu bài đọc'); void list.reload(); }} />}
      {removing && <Confirm title={`Xoá "${removing.title}"?`} message="Bài đọc sẽ biến mất khỏi app ở lần xuất bản tiếp theo." danger confirmLabel="Xoá"
        onConfirm={async () => { await api.delete(`articles/${removing.id}`); toast.show('Đã xoá'); void list.reload(); }} onClose={() => setRemoving(null)} />}
      {toast.node}
    </>
  );
}

function ArticleEditor({ article, onClose, onSaved }: { article?: Article; onClose: () => void; onSaved: () => void }) {
  const canEdit = useCanEdit();
  const [a, setA] = useState({
    id: article?.id ?? '', language: article?.language ?? ('en' as Lang), title: article?.title ?? '', vietnameseTitle: article?.vietnameseTitle ?? '',
    level: article?.level ?? 'A2', minutes: article?.minutes ?? 3, status: article?.status ?? ('DRAFT' as ContentStatus),
  });
  const [paras, setParas] = useState<Paragraph[]>(article?.paragraphs ?? [{ text: '', reading: '', vietnamese: '' }]);
  const [error, setError] = useState<string>();
  const setP = (i: number, k: keyof Paragraph, v: string) => setParas((p) => p.map((x, j) => (j === i ? { ...x, [k]: v } : x)));
  const font = a.language === 'ja' ? 'jp' : a.language === 'zh' ? 'zh' : '';
  async function save() {
    const paragraphs = paras.filter((p) => p.text.trim()).map((p) => ({ text: p.text.trim(), reading: p.reading?.trim() || undefined, vietnamese: p.vietnamese.trim() }));
    const { id, ...rest } = a;
    try {
      if (article) await api.patch(`articles/${article.id}`, { ...rest, paragraphs });
      else await api.post('articles', { id, ...rest, paragraphs });
      onSaved();
    } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  }
  return (
    <Drawer title={article ? 'Sửa bài đọc' : 'Thêm bài đọc'} onClose={onClose} footer={canEdit && <><button className="btn" onClick={onClose}>Huỷ</button><button className="btn primary" onClick={save} disabled={!a.title || !a.vietnameseTitle || (!article && !a.id)}>Lưu</button></>}>
      <div className="fields">
        {!article && <label className="field">Mã bài<input className="input" value={a.id} onChange={(e) => setA({ ...a, id: e.target.value.toLowerCase() })} placeholder="konbini-day" /></label>}
        <label className="field">Ngôn ngữ<select className="select" value={a.language} disabled={!canEdit} onChange={(e) => setA({ ...a, language: e.target.value as Lang })}><option value="en">Anh</option><option value="ja">Nhật</option><option value="zh">Trung</option></select></label>
        <label className="field">Cấp độ<input className="input" value={a.level} disabled={!canEdit} onChange={(e) => setA({ ...a, level: e.target.value })} placeholder="A2 / N5 / HSK 2" /></label>
        <label className="field">Số phút đọc<input className="input" type="number" min={1} max={60} value={a.minutes} disabled={!canEdit} onChange={(e) => setA({ ...a, minutes: Number(e.target.value) })} /></label>
        <label className="field">Trạng thái<select className="select" value={a.status} disabled={!canEdit} onChange={(e) => setA({ ...a, status: e.target.value as ContentStatus })}><option value="DRAFT">Bản nháp</option><option value="APPROVED">Đã duyệt (lên app)</option><option value="ARCHIVED">Lưu trữ</option></select></label>
      </div>
      <label className="field">Tiêu đề<input className={`input ${font}`} value={a.title} disabled={!canEdit} onChange={(e) => setA({ ...a, title: e.target.value })} /></label>
      <label className="field">Tiêu đề tiếng Việt<input className="input" value={a.vietnameseTitle} disabled={!canEdit} onChange={(e) => setA({ ...a, vietnameseTitle: e.target.value })} /></label>
      {paras.map((p, i) => (
        <fieldset key={i} className="card stack" style={{ padding: 14, margin: 0 }}>
          <legend className="small" style={{ fontWeight: 700, padding: '0 6px' }}>Đoạn {i + 1}</legend>
          <textarea className={`input ${font}`} rows={2} placeholder="Câu gốc" value={p.text} disabled={!canEdit} onChange={(e) => setP(i, 'text', e.target.value)} />
          {a.language !== 'en' && <input className="input" placeholder={a.language === 'ja' ? 'Cách đọc (furigana)' : 'Pinyin'} value={p.reading ?? ''} disabled={!canEdit} onChange={(e) => setP(i, 'reading', e.target.value)} />}
          <textarea className="input" rows={2} placeholder="Nghĩa tiếng Việt" value={p.vietnamese} disabled={!canEdit} onChange={(e) => setP(i, 'vietnamese', e.target.value)} />
          {canEdit && paras.length > 1 && <button className="btn sm danger" style={{ alignSelf: 'flex-end' }} onClick={() => setParas(paras.filter((_, j) => j !== i))}>Xoá đoạn</button>}
        </fieldset>
      ))}
      {canEdit && <button className="btn sm" style={{ alignSelf: 'flex-start' }} onClick={() => setParas([...paras, { text: '', reading: '', vietnamese: '' }])}><Icon name="plus" size={14} />Thêm đoạn</button>}
      <ErrorBox message={error} />
    </Drawer>
  );
}
