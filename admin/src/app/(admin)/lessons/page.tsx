'use client';
import { useState } from 'react';
import { PageHeader, ErrorBox, Loading, Empty, Modal, Confirm, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { dateTime, num } from '@/lib/format';
import type { Lesson, Page, Release, ReleasePreview, Unit, Word } from '@/lib/types';

export default function LessonsPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const units = useApi<Unit[]>('units');
  const preview = useApi<ReleasePreview>('releases/preview');
  const releases = useApi<Release[]>('releases');
  const [newUnit, setNewUnit] = useState(false);
  const [editUnit, setEditUnit] = useState<Unit | null>(null);
  const [lessonFor, setLessonFor] = useState<{ unit: Unit; lesson?: Lesson } | null>(null);
  const [confirm, setConfirm] = useState<{ title: string; message: string; action: () => Promise<void> } | null>(null);
  const [publishing, setPublishing] = useState(false);

  const act = async (fn: () => Promise<unknown>, msg: string) => {
    try { await fn(); toast.show(msg); void units.reload(); void preview.reload(); }
    catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  };

  async function moveUnit(index: number, dir: -1 | 1) {
    if (!units.data) return;
    const ids = units.data.map((u) => u.id);
    [ids[index], ids[index + dir]] = [ids[index + dir], ids[index]];
    await act(() => api.post('units/reorder', { ids }), 'Đã đổi thứ tự bộ');
  }

  return (
    <>
      <PageHeader title="Bài học" subtitle="Bộ từ (unit) và các bài trong lộ trình. App chỉ nhận nội dung sau khi xuất bản.">
        {canEdit && <button className="btn" onClick={() => setNewUnit(true)}><Icon name="plus" size={16} />Thêm bộ</button>}
        {canEdit && <button className="btn primary" onClick={() => setPublishing(true)}><Icon name="send" size={16} />Xuất bản cho app</button>}
      </PageHeader>

      <section className="card">
        <div className="card-head"><h2>Phát hành nội dung</h2>
          {preview.data && <span className="small muted">Bản tiếp theo v{preview.data.version}: {num(preview.data.units)} bộ · {num(preview.data.lessons)} bài · {num(preview.data.words)} từ đã duyệt · {num(preview.data.articles)} bài đọc</span>}
        </div>
        {releases.data?.length ? (
          <div className="small stack">
            {releases.data.slice(0, 5).map((r) => (
              <div className="row" key={r.version}><b>v{r.version}</b><span className="spacer">{num(r.wordCount)} từ{r.note && ` · ${r.note}`}</span><span className="muted">{dateTime(r.createdAt)}</span></div>
            ))}
          </div>
        ) : <p className="muted small" style={{ margin: 0 }}>Chưa xuất bản lần nào — app đang dùng nội dung đóng gói sẵn.</p>}
      </section>

      <ErrorBox message={units.error} />
      {units.loading && !units.data && <Loading rows={6} />}
      {units.data?.length === 0 && <Empty>Chưa có bộ từ nào</Empty>}
      {units.data?.map((u, ui) => (
        <section className="card" key={u.id}>
          <div className="card-head">
            <h2>Unit {u.position} · {u.title} <span className="muted small" style={{ fontWeight: 400 }}>({u.id} · {u._count.words} từ)</span></h2>
            <span className={`badge ${u.published ? 'ok' : 'gray'}`}>{u.published ? 'Đang hiện trên app' : 'Ẩn'}</span>
            {canEdit && <>
              <button className="btn sm" disabled={ui === 0} onClick={() => moveUnit(ui, -1)} aria-label="Lên"><Icon name="up" size={15} /></button>
              <button className="btn sm" disabled={ui === units.data!.length - 1} onClick={() => moveUnit(ui, 1)} aria-label="Xuống"><Icon name="down" size={15} /></button>
              <button className="btn sm" onClick={() => act(() => api.patch(`units/${u.id}`, { published: !u.published }), u.published ? 'Đã ẩn bộ' : 'Đã hiện bộ')}>{u.published ? 'Ẩn' : 'Hiện'}</button>
              <button className="btn sm" onClick={() => setEditUnit(u)}>Sửa</button>
              <button className="btn sm" onClick={() => setLessonFor({ unit: u })}><Icon name="plus" size={15} />Thêm bài</button>
              <button className="btn sm danger" onClick={() => setConfirm({ title: `Xoá bộ "${u.title}"?`, message: 'Các bài trong bộ sẽ bị xoá; từ vựng vẫn giữ lại.', action: async () => { await api.delete(`units/${u.id}`); toast.show('Đã xoá bộ'); void units.reload(); } })} aria-label="Xoá bộ"><Icon name="trash" size={15} /></button>
            </>}
          </div>
          {u.lessons.length === 0 ? <p className="muted small">Chưa có bài</p> : (
            <div className="table-wrap"><table className="t" style={{ minWidth: 600 }}>
              <thead><tr><th style={{ width: 70 }}>Bài</th><th>Từ trong bài</th><th style={{ width: 110 }}>Trạng thái</th>{canEdit && <th style={{ width: 200 }} />}</tr></thead>
              <tbody>{u.lessons.map((l, li) => (
                <tr key={l.id}>
                  <td><b>{l.position}</b></td>
                  <td>{l.title && <div style={{ fontWeight: 600 }}>{l.title}</div>}
                    <span className="small">{l.words.map((w) => <span key={w.wordId} className={`badge ${w.word.status === 'APPROVED' ? 'gray' : 'warn'}`} style={{ marginRight: 4 }} title={w.word.status === 'APPROVED' ? undefined : 'Chưa duyệt — không lên app'}>{w.word.vietnamese}</span>)}</span>
                  </td>
                  <td><span className={`badge ${l.published ? 'ok' : 'gray'}`}>{l.published ? 'Hiện' : 'Ẩn'}</span></td>
                  {canEdit && <td><div className="row">
                    <button className="btn sm" disabled={li === 0} aria-label="Lên" onClick={() => act(() => api.post(`lessons/${l.id}/move`, { position: l.position - 1 }), 'Đã đổi thứ tự')}><Icon name="up" size={15} /></button>
                    <button className="btn sm" disabled={li === u.lessons.length - 1} aria-label="Xuống" onClick={() => act(() => api.post(`lessons/${l.id}/move`, { position: l.position + 1 }), 'Đã đổi thứ tự')}><Icon name="down" size={15} /></button>
                    <button className="btn sm" onClick={() => setLessonFor({ unit: u, lesson: l })}>Sửa</button>
                    <button className="btn sm danger" aria-label="Xoá bài" onClick={() => setConfirm({ title: `Xoá bài ${l.position}?`, message: 'Từ vựng trong bài vẫn giữ lại.', action: async () => { await api.delete(`lessons/${l.id}`); toast.show('Đã xoá bài'); void units.reload(); } })}><Icon name="trash" size={15} /></button>
                  </div></td>}
                </tr>
              ))}</tbody>
            </table></div>
          )}
        </section>
      ))}

      {(newUnit || editUnit) && <UnitForm unit={editUnit ?? undefined} onClose={() => { setNewUnit(false); setEditUnit(null); }}
        onSaved={() => { setNewUnit(false); setEditUnit(null); toast.show('Đã lưu bộ'); void units.reload(); }} />}
      {lessonFor && <LessonForm unit={lessonFor.unit} lesson={lessonFor.lesson} onClose={() => setLessonFor(null)}
        onSaved={() => { setLessonFor(null); toast.show('Đã lưu bài'); void units.reload(); void preview.reload(); }} />}
      {confirm && <Confirm title={confirm.title} message={confirm.message} danger confirmLabel="Xoá" onConfirm={confirm.action} onClose={() => setConfirm(null)} />}
      {publishing && <PublishForm preview={preview.data} onClose={() => setPublishing(false)}
        onDone={(v) => { setPublishing(false); toast.show(`Đã xuất bản v${v} — app sẽ tải trong lần mở tiếp theo`); void releases.reload(); void preview.reload(); }} />}
      {toast.node}
    </>
  );
}

function UnitForm({ unit, onClose, onSaved }: { unit?: Unit; onClose: () => void; onSaved: () => void }) {
  const [id, setId] = useState(unit?.id ?? '');
  const [title, setTitle] = useState(unit?.title ?? '');
  const [icon, setIcon] = useState(unit?.icon ?? 'book');
  const [error, setError] = useState<string>();
  const save = async () => {
    try {
      if (unit) await api.patch(`units/${unit.id}`, { title, icon });
      else await api.post('units', { id, title, icon, published: false });
      onSaved();
    } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  };
  return (
    <Modal title={unit ? 'Sửa bộ từ' : 'Thêm bộ từ'} onClose={onClose} footer={<><button className="btn" onClick={onClose}>Huỷ</button><button className="btn primary" disabled={!title || (!unit && !id)} onClick={save}>Lưu</button></>}>
      {!unit && <label className="field">Mã bộ<span className="hint">Chữ thường không dấu, ví dụ: shopping</span><input className="input" value={id} onChange={(e) => setId(e.target.value.toLowerCase())} /></label>}
      <label className="field">Tên bộ<input className="input" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Mua sắm" /></label>
      <label className="field">Biểu tượng (SF Symbol trên iOS)<input className="input" value={icon} onChange={(e) => setIcon(e.target.value)} placeholder="cart" /></label>
      {!unit && <p className="small muted" style={{ margin: 0 }}>Bộ mới ở trạng thái ẩn; bấm “Hiện” khi đã có bài.</p>}
      <ErrorBox message={error} />
    </Modal>
  );
}

type Picked = { id: string; vietnamese: string };

function LessonForm({ unit, lesson, onClose, onSaved }: { unit: Unit; lesson?: Lesson; onClose: () => void; onSaved: () => void }) {
  const [title, setTitle] = useState(lesson?.title ?? '');
  const [published, setPublished] = useState(lesson?.published ?? true);
  const [picked, setPicked] = useState<Picked[]>(lesson?.words.map((w) => ({ id: w.wordId, vietnamese: w.word.vietnamese })) ?? []);
  const [q, setQ] = useState('');
  const results = useApi<Page<Word>>(q.trim().length >= 1 ? `words?pageSize=8&q=${encodeURIComponent(q.trim())}` : null);
  const [error, setError] = useState<string>();
  const save = async () => {
    try {
      const body = { title: title || undefined, published, wordIds: picked.map((p) => p.id) };
      if (lesson) await api.patch(`lessons/${lesson.id}`, body);
      else await api.post(`units/${unit.id}/lessons`, body);
      onSaved();
    } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  };
  const move = (i: number, d: number) => setPicked((p) => { const c = [...p]; [c[i], c[i + d]] = [c[i + d], c[i]]; return c; });
  return (
    <Modal title={lesson ? `Sửa bài ${lesson.position} · ${unit.title}` : `Thêm bài vào ${unit.title}`} onClose={onClose}
      footer={<><button className="btn" onClick={onClose}>Huỷ</button><button className="btn primary" disabled={picked.length === 0} onClick={save}>Lưu</button></>}>
      <label className="field">Tên bài (không bắt buộc)<input className="input" value={title} onChange={(e) => setTitle(e.target.value)} /></label>
      <label className="check"><input type="checkbox" checked={published} onChange={(e) => setPublished(e.target.checked)} />Hiện trên app</label>
      <div className="field" style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
        <b className="small">Từ trong bài ({picked.length}) <span className="muted" style={{ fontWeight: 400 }}>· nên 4–6 từ</span></b>
        {picked.map((p, i) => (
          <div className="row small" key={p.id}>
            <span className="spacer">{i + 1}. {p.vietnamese} <span className="muted">({p.id})</span></span>
            <button className="btn sm" disabled={i === 0} onClick={() => move(i, -1)} aria-label="Lên"><Icon name="up" size={14} /></button>
            <button className="btn sm" disabled={i === picked.length - 1} onClick={() => move(i, 1)} aria-label="Xuống"><Icon name="down" size={14} /></button>
            <button className="btn sm danger" onClick={() => setPicked((x) => x.filter((y) => y.id !== p.id))} aria-label="Bỏ"><Icon name="close" size={14} /></button>
          </div>
        ))}
      </div>
      <label className="field">Thêm từ<input className="input" type="search" placeholder="Tìm theo tiếng Việt, Anh, Nhật, Trung…" value={q} onChange={(e) => setQ(e.target.value)} /></label>
      {results.data && (
        <div className="stack small">
          {results.data.items.filter((w) => !picked.some((p) => p.id === w.id)).map((w) => (
            <button key={w.id} className="btn sm" style={{ justifyContent: 'flex-start' }} onClick={() => setPicked((p) => [...p, { id: w.id, vietnamese: w.vietnamese }])}>
              <Icon name="plus" size={14} />{w.vietnamese} · {w.english} · <span className="jp">{w.japanese}</span> · <span className="zh">{w.chinese}</span>
            </button>
          ))}
          {results.data.items.length === 0 && <span className="muted">Không tìm thấy</span>}
        </div>
      )}
      <ErrorBox message={error} />
    </Modal>
  );
}

function PublishForm({ preview, onClose, onDone }: { preview?: ReleasePreview; onClose: () => void; onDone: (v: number) => void }) {
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string>();
  return (
    <Modal title="Xuất bản nội dung cho app" onClose={onClose} footer={<>
      <button className="btn" onClick={onClose}>Huỷ</button>
      <button className="btn primary" disabled={busy} onClick={async () => {
        setBusy(true); setError(undefined);
        try { const r = await api.post<Release>('releases', { note: note || undefined }); onDone(r.version); }
        catch (e) { setError(e instanceof Error ? e.message : String(e)); } finally { setBusy(false); }
      }}>{busy ? 'Đang xuất bản…' : 'Xuất bản'}</button>
    </>}>
      {preview && <div className="alert info">Bản v{preview.version} gồm {preview.units} bộ, {preview.lessons} bài, {preview.words} từ đã duyệt và {preview.articles} bài đọc. Từ chưa duyệt và bộ/bài đang ẩn không được đưa lên.</div>}
      <label className="field">Ghi chú<input className="input" value={note} onChange={(e) => setNote(e.target.value)} placeholder="Thêm bộ Mua sắm" /></label>
      <ErrorBox message={error} />
    </Modal>
  );
}
