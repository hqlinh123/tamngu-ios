'use client';
import { useState } from 'react';
import { PageHeader, ErrorBox, Loading, Empty, StatusBadge, Modal, Confirm, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import type { ContentStatus, TrapPair } from '@/lib/types';

const EMPTY = { id: '', japanese: '', japaneseReading: '', japaneseMeaning: '', chinese: '', chineseReading: '', chineseMeaning: '', tip: '', status: 'DRAFT' as ContentStatus };

export default function TrapsPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const list = useApi<TrapPair[]>('traps');
  const [editing, setEditing] = useState<TrapPair | 'new' | null>(null);
  const [removing, setRemoving] = useState<TrapPair | null>(null);
  return (
    <>
      <PageHeader title="Cặp bẫy Nhật – Trung" subtitle="Chữ Hán viết gần giống nhau nhưng nghĩa khác — dùng cho trò chơi “Cặp bẫy”. Cặp đã duyệt lên app ở lần xuất bản nội dung tiếp theo.">
        {canEdit && <button className="btn primary" onClick={() => setEditing('new')}><Icon name="plus" size={16} />Thêm cặp bẫy</button>}
      </PageHeader>
      <ErrorBox message={list.error} />
      <div className="table-wrap"><table className="t">
        <thead><tr><th>Tiếng Nhật</th><th>Tiếng Trung</th><th>Mẹo nhớ</th><th>Trạng thái</th>{canEdit && <th />}</tr></thead>
        <tbody>
          {list.loading && !list.data && <tr><td colSpan={5}><Loading /></td></tr>}
          {list.data?.map((t) => (
            <tr key={t.id} className="click" onClick={() => setEditing(t)}>
              <td><b className="jp">{t.japanese}</b> <span className="small muted">{t.japaneseReading}</span><div className="small">{t.japaneseMeaning}</div></td>
              <td><b className="zh">{t.chinese}</b> <span className="small muted">{t.chineseReading}</span><div className="small">{t.chineseMeaning}</div></td>
              <td className="small muted" style={{ maxWidth: 320 }}>{t.tip}</td>
              <td><StatusBadge status={t.status} /></td>
              {canEdit && <td onClick={(e) => e.stopPropagation()}><button className="btn sm danger" aria-label={`Xoá ${t.japanese}`} onClick={() => setRemoving(t)}><Icon name="trash" size={14} /></button></td>}
            </tr>
          ))}
        </tbody>
      </table>{list.data?.length === 0 && <Empty>Chưa có cặp bẫy</Empty>}</div>
      {editing && <TrapForm trap={editing === 'new' ? undefined : editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast.show('Đã lưu'); void list.reload(); }} />}
      {removing && <Confirm title={`Xoá cặp ${removing.japanese} / ${removing.chinese}?`} message="Cặp này sẽ biến mất khỏi app ở lần xuất bản tiếp theo." danger confirmLabel="Xoá"
        onConfirm={async () => { await api.delete(`traps/${removing.id}`); toast.show('Đã xoá'); void list.reload(); }} onClose={() => setRemoving(null)} />}
      {toast.node}
    </>
  );
}

function TrapForm({ trap, onClose, onSaved }: { trap?: TrapPair; onClose: () => void; onSaved: () => void }) {
  const canEdit = useCanEdit();
  const [f, setF] = useState(trap ? { ...trap, tip: trap.tip ?? '' } : EMPTY);
  const [error, setError] = useState<string>();
  const set = (k: keyof typeof EMPTY) => (e: { target: { value: string } }) => setF({ ...f, [k]: e.target.value });
  const ready = f.japanese && f.japaneseReading && f.japaneseMeaning && f.chinese && f.chineseReading && f.chineseMeaning && (trap || f.id);
  async function save() {
    const { id, ...rest } = f;
    const body = { japanese: rest.japanese, japaneseReading: rest.japaneseReading, japaneseMeaning: rest.japaneseMeaning, chinese: rest.chinese,
      chineseReading: rest.chineseReading, chineseMeaning: rest.chineseMeaning, tip: rest.tip || undefined, status: rest.status };
    try { if (trap) await api.patch(`traps/${trap.id}`, body); else await api.post('traps', { id, ...body }); onSaved(); }
    catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  }
  return (
    <Modal title={trap ? 'Sửa cặp bẫy' : 'Thêm cặp bẫy'} onClose={onClose}
      footer={canEdit && <><button className="btn" onClick={onClose}>Huỷ</button><button className="btn primary" disabled={!ready} onClick={save}>Lưu</button></>}>
      {!trap && <label className="field">Mã<input className="input" value={f.id} onChange={(e) => setF({ ...f, id: e.target.value.toLowerCase() })} placeholder="tegami" /></label>}
      <div className="fields">
        <label className="field">Chữ Nhật<input className="input jp" value={f.japanese} disabled={!canEdit} onChange={set('japanese')} placeholder="手紙" /></label>
        <label className="field">Cách đọc<input className="input" value={f.japaneseReading} disabled={!canEdit} onChange={set('japaneseReading')} placeholder="てがみ · tegami" /></label>
        <label className="field">Nghĩa tiếng Nhật<input className="input" value={f.japaneseMeaning} disabled={!canEdit} onChange={set('japaneseMeaning')} placeholder="lá thư" /></label>
      </div>
      <div className="fields">
        <label className="field">Chữ Trung<input className="input zh" value={f.chinese} disabled={!canEdit} onChange={set('chinese')} placeholder="手纸" /></label>
        <label className="field">Pinyin<input className="input" value={f.chineseReading} disabled={!canEdit} onChange={set('chineseReading')} placeholder="shǒuzhǐ" /></label>
        <label className="field">Nghĩa tiếng Trung<input className="input" value={f.chineseMeaning} disabled={!canEdit} onChange={set('chineseMeaning')} placeholder="giấy vệ sinh" /></label>
      </div>
      <label className="field">Mẹo nhớ<span className="hint">Hiện sau khi người học trả lời</span>
        <textarea className="input" rows={2} value={f.tip} disabled={!canEdit} onChange={set('tip')} /></label>
      <label className="field">Trạng thái<select className="select" value={f.status} disabled={!canEdit} onChange={(e) => setF({ ...f, status: e.target.value as ContentStatus })}>
        <option value="DRAFT">Bản nháp</option><option value="APPROVED">Đã duyệt (lên app)</option><option value="ARCHIVED">Lưu trữ</option></select></label>
      <ErrorBox message={error} />
    </Modal>
  );
}
