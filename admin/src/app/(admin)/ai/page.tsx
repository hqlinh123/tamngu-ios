'use client';
import { useState } from 'react';
import { PageHeader, ErrorBox, Loading, Empty, Seg, Modal, useToast } from '@/components/ui';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { dateTime } from '@/lib/format';
import type { AiItem } from '@/lib/types';

const KIND: Record<AiItem['kind'], string> = { WORDS: 'Từ vựng', SENTENCES: 'Câu ví dụ', ARTICLE: 'Bài đọc', GAME_SET: 'Trò chơi' };

export default function AiPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const [status, setStatus] = useState<AiItem['status']>('PENDING');
  const items = useApi<AiItem[]>(`ai-items?status=${status}`);
  const [editing, setEditing] = useState<AiItem | null>(null);
  const [rejecting, setRejecting] = useState<AiItem | null>(null);

  async function approve(i: AiItem) {
    try { await api.post(`ai-items/${i.id}/approve`); toast.show(`Đã duyệt "${i.title}"`); void items.reload(); }
    catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  }

  return (
    <>
      <PageHeader title="Nội dung AI" subtitle="Nội dung AI tạo phải được người duyệt trước khi vào kho. Duyệt xong vẫn cần xuất bản để lên app." />
      <Seg label="Trạng thái" value={status} onChange={setStatus} options={[{ value: 'PENDING', label: 'Chờ duyệt' }, { value: 'APPROVED', label: 'Đã duyệt' }, { value: 'REJECTED', label: 'Đã từ chối' }]} />
      <ErrorBox message={items.error} />
      {items.loading && !items.data && <Loading rows={5} />}
      {items.data?.length === 0 && <Empty>{status === 'PENDING' ? 'Không có mục nào chờ duyệt' : 'Chưa có mục nào'}</Empty>}
      <div className="stack">
        {items.data?.map((i) => (
          <article className="card" key={i.id}>
            <div className="card-head">
              <span className="badge blue">{KIND[i.kind]}</span>
              <h2>{i.title}</h2>
              <span className="small muted">tạo lúc {dateTime(i.createdAt)}</span>
            </div>
            <p className="small muted" style={{ marginTop: 0 }}>{i.summary}</p>
            <Preview item={i} />
            {i.note && <p className="small"><b>Ghi chú:</b> {i.note}</p>}
            {status === 'PENDING' && canEdit && (
              <div className="row" style={{ marginTop: 12 }}>
                <button className="btn sm ok" onClick={() => approve(i)}>Duyệt</button>
                <button className="btn sm" onClick={() => setEditing(i)}>Sửa</button>
                <button className="btn sm danger" onClick={() => setRejecting(i)}>Từ chối</button>
              </div>
            )}
          </article>
        ))}
      </div>
      {editing && <EditPayload item={editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast.show('Đã lưu chỉnh sửa'); void items.reload(); }} />}
      {rejecting && <RejectForm item={rejecting} onClose={() => setRejecting(null)} onDone={() => { setRejecting(null); toast.show('Đã từ chối'); void items.reload(); }} />}
      {toast.node}
    </>
  );
}

function Preview({ item }: { item: AiItem }) {
  const p = item.payload as Record<string, unknown>;
  if (item.kind === 'WORDS' && Array.isArray(p.words)) {
    return <div className="table-wrap"><table className="t" style={{ minWidth: 0 }}>
      <thead><tr><th>Tiếng Việt</th><th>Anh</th><th>Nhật</th><th>Trung</th></tr></thead>
      <tbody>{(p.words as Record<string, string>[]).map((w, k) => <tr key={k}><td>{w.vietnamese}</td><td>{w.english}</td><td className="jp">{w.japanese}</td><td className="zh">{w.chinese}</td></tr>)}</tbody>
    </table></div>;
  }
  if (item.kind === 'ARTICLE' && Array.isArray(p.paragraphs)) {
    return <div className="stack small">{(p.paragraphs as Record<string, string>[]).map((x, k) => <div key={k}><div className={p.language === 'ja' ? 'jp' : p.language === 'zh' ? 'zh' : ''}>{x.text}</div><div className="muted">{x.vietnamese}</div></div>)}</div>;
  }
  if (item.kind === 'SENTENCES' && Array.isArray(p.sentences)) {
    return <ul className="small" style={{ margin: 0, paddingLeft: 18 }}>{(p.sentences as Record<string, string>[]).map((s, k) => <li key={k}><b>{s.wordId}</b> · {s.language}: {s.text} — <span className="muted">{s.vietnamese}</span></li>)}</ul>;
  }
  return <pre className="small" style={{ whiteSpace: 'pre-wrap', background: 'var(--bg)', padding: 12, borderRadius: 10, margin: 0, maxHeight: 220, overflow: 'auto' }}>{JSON.stringify(p, null, 2)}</pre>;
}

function EditPayload({ item, onClose, onSaved }: { item: AiItem; onClose: () => void; onSaved: () => void }) {
  const [title, setTitle] = useState(item.title);
  const [json, setJson] = useState(JSON.stringify(item.payload, null, 2));
  const [error, setError] = useState<string>();
  const save = async () => {
    let payload: unknown;
    try { payload = JSON.parse(json); } catch { setError('Nội dung JSON không hợp lệ'); return; }
    try { await api.patch(`ai-items/${item.id}`, { title, payload }); onSaved(); } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  };
  return (
    <Modal title="Sửa nội dung AI" onClose={onClose} footer={<><button className="btn" onClick={onClose}>Huỷ</button><button className="btn primary" onClick={save}>Lưu</button></>}>
      <label className="field">Tiêu đề<input className="input" value={title} onChange={(e) => setTitle(e.target.value)} /></label>
      <label className="field">Nội dung (JSON)<textarea className="input" rows={16} style={{ fontFamily: 'ui-monospace, monospace', fontSize: 12 }} value={json} onChange={(e) => setJson(e.target.value)} /></label>
      <ErrorBox message={error} />
    </Modal>
  );
}

function RejectForm({ item, onClose, onDone }: { item: AiItem; onClose: () => void; onDone: () => void }) {
  const [note, setNote] = useState('');
  const [error, setError] = useState<string>();
  return (
    <Modal title={`Từ chối "${item.title}"`} onClose={onClose} footer={<><button className="btn" onClick={onClose}>Huỷ</button>
      <button className="btn danger" onClick={async () => { try { await api.post(`ai-items/${item.id}/reject`, { note: note || undefined }); onDone(); } catch (e) { setError(e instanceof Error ? e.message : String(e)); } }}>Từ chối</button></>}>
      <label className="field">Lý do (giúp cải thiện lần tạo sau)<textarea className="input" value={note} onChange={(e) => setNote(e.target.value)} /></label>
      <ErrorBox message={error} />
    </Modal>
  );
}
