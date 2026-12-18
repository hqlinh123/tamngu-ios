'use client';
import { useState } from 'react';
import { PageHeader, ErrorBox, Loading, Empty, Seg, Modal, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { LANG_NAME, dateTime, parseTimes, vnd } from '@/lib/format';
import type { Booking, Lang, Tutor } from '@/lib/types';

const WEEKDAYS = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];
const BOOKING: Record<Booking['status'], string> = { PENDING: 'Chờ thanh toán', PAID: 'Đã thanh toán', DONE: 'Đã học', CANCELLED: 'Đã huỷ' };

export default function TutorsPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const [tab, setTab] = useState<'tutors' | 'bookings'>('tutors');
  const tutors = useApi<Tutor[]>('tutors');
  const bookings = useApi<Booking[]>(tab === 'bookings' ? 'bookings' : null);
  const [editing, setEditing] = useState<Tutor | 'new' | null>(null);

  const setStatus = async (b: Booking, status: Booking['status']) => {
    try { await api.patch(`bookings/${b.id}`, { status }); toast.show('Đã cập nhật'); void bookings.reload(); }
    catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  };

  return (
    <>
      <PageHeader title="Giáo viên 1-1" subtitle="Học trực tiếp với giáo viên, thanh toán MoMo / ZaloPay / VNPay">
        {canEdit && tab === 'tutors' && <button className="btn primary" onClick={() => setEditing('new')}><Icon name="plus" size={16} />Thêm giáo viên</button>}
      </PageHeader>
      <Seg label="Mục" value={tab} onChange={setTab} options={[{ value: 'tutors', label: 'Giáo viên' }, { value: 'bookings', label: 'Lịch học' }]} />
      {tab === 'tutors' ? (
        <>
          <ErrorBox message={tutors.error} />
          <div className="table-wrap"><table className="t">
            <thead><tr><th>Giáo viên</th><th>Ngôn ngữ</th><th>Thế mạnh</th><th className="num">Học phí/buổi</th><th className="num">Đánh giá</th><th className="num">Lượt đặt</th><th>Trạng thái</th></tr></thead>
            <tbody>
              {tutors.loading && !tutors.data && <tr><td colSpan={7}><Loading /></td></tr>}
              {tutors.data?.map((t) => (
                <tr key={t.id} className="click" onClick={() => setEditing(t)}>
                  <td><b>{t.name}</b><div className="tiny muted">{t.headline}</div></td><td>{LANG_NAME[t.language]}</td>
                  <td className="small">{t.tags.join(', ')}</td><td className="num">{vnd(t.priceVnd)}</td><td className="num">{t.rating.toFixed(1)}</td>
                  <td className="num">{t._count?.bookings ?? 0}</td><td><span className={`badge ${t.active ? 'ok' : 'gray'}`}>{t.active ? 'Đang nhận lịch' : 'Tạm dừng'}</span></td>
                </tr>
              ))}
            </tbody>
          </table>{tutors.data?.length === 0 && <Empty>Chưa có giáo viên</Empty>}</div>
        </>
      ) : (
        <>
          <ErrorBox message={bookings.error} />
          <div className="table-wrap"><table className="t">
            <thead><tr><th>Giờ học</th><th>Giáo viên</th><th>Học viên</th><th>Thanh toán</th><th className="num">Số tiền</th><th>Trạng thái</th></tr></thead>
            <tbody>{bookings.data?.map((b) => (
              <tr key={b.id}>
                <td>{dateTime(b.startsAt)}</td><td>{b.tutor?.name}</td><td>{b.user?.name}<div className="tiny muted">{b.user?.email}</div></td>
                <td>{b.method}</td><td className="num">{vnd(b.amount)}</td>
                <td>{canEdit ? (
                  <select className="select" aria-label="Trạng thái lịch học" value={b.status} onChange={(e) => setStatus(b, e.target.value as Booking['status'])} style={{ height: 32 }}>
                    {Object.entries(BOOKING).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
                  </select>) : BOOKING[b.status]}</td>
              </tr>
            ))}</tbody>
          </table>{bookings.data?.length === 0 && <Empty>Chưa có lịch học</Empty>}</div>
        </>
      )}
      {editing && <TutorForm tutor={editing === 'new' ? undefined : editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast.show('Đã lưu'); void tutors.reload(); }} />}
      {toast.node}
    </>
  );
}

function TutorForm({ tutor, onClose, onSaved }: { tutor?: Tutor; onClose: () => void; onSaved: () => void }) {
  const canEdit = useCanEdit();
  const [t, setT] = useState({ id: tutor?.id ?? '', name: tutor?.name ?? '', language: tutor?.language ?? ('en' as Lang), headline: tutor?.headline ?? '',
    tags: tutor?.tags.join(', ') ?? '', rating: tutor?.rating ?? 5, priceVnd: tutor?.priceVnd ?? 250000, active: tutor?.active ?? true,
    sessionMinutes: tutor?.sessionMinutes ?? 50 });
  const [hours, setHours] = useState<string[]>(WEEKDAYS.map((_, i) => (tutor?.availability?.[String(i + 1)] ?? []).join(', ')));
  const parsed = hours.map(parseTimes);
  const hoursValid = parsed.every((p) => p !== null);
  const [error, setError] = useState<string>();
  const save = async () => {
    const availability = Object.fromEntries(parsed.map((p, i) => [String(i + 1), p ?? []]).filter(([, p]) => (p as string[]).length > 0));
    const body = { name: t.name, language: t.language, headline: t.headline, tags: t.tags.split(',').map((s) => s.trim()).filter(Boolean), rating: Number(t.rating),
      priceVnd: Number(t.priceVnd), active: t.active, sessionMinutes: Number(t.sessionMinutes), availability };
    try { if (tutor) await api.patch(`tutors/${tutor.id}`, body); else await api.post('tutors', { id: t.id, ...body }); onSaved(); }
    catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  };
  return (
    <Modal title={tutor ? 'Sửa giáo viên' : 'Thêm giáo viên'} onClose={onClose} footer={canEdit && <><button className="btn" onClick={onClose}>Huỷ</button><button className="btn primary" disabled={!t.name || (!tutor && !t.id) || !hoursValid} onClick={save}>Lưu</button></>}>
      {!tutor && <label className="field">Mã<input className="input" value={t.id} onChange={(e) => setT({ ...t, id: e.target.value.toLowerCase() })} placeholder="minh-anh" /></label>}
      <label className="field">Họ tên<input className="input" value={t.name} onChange={(e) => setT({ ...t, name: e.target.value })} /></label>
      <div className="fields">
        <label className="field">Dạy tiếng<select className="select" value={t.language} onChange={(e) => setT({ ...t, language: e.target.value as Lang })}><option value="en">Anh</option><option value="ja">Nhật</option><option value="zh">Trung</option></select></label>
        <label className="field">Học phí/buổi (₫)<input className="input" type="number" min={0} step={10000} value={t.priceVnd} onChange={(e) => setT({ ...t, priceVnd: Number(e.target.value) })} /></label>
        <label className="field">Đánh giá (0–5)<input className="input" type="number" min={0} max={5} step={0.1} value={t.rating} onChange={(e) => setT({ ...t, rating: Number(e.target.value) })} /></label>
      </div>
      <label className="field">Giới thiệu ngắn<input className="input" value={t.headline} onChange={(e) => setT({ ...t, headline: e.target.value })} placeholder="IELTS 8.0 · 6 năm kinh nghiệm" /></label>
      <label className="field">Thế mạnh<span className="hint">Ngăn bằng dấu phẩy</span><input className="input" value={t.tags} onChange={(e) => setT({ ...t, tags: e.target.value })} placeholder="IELTS, Giao tiếp" /></label>
      <label className="field">Thời lượng mỗi buổi (phút)<input className="input" type="number" min={15} max={180} step={5} value={t.sessionMinutes} onChange={(e) => setT({ ...t, sessionMinutes: Number(e.target.value) })} /></label>
      <fieldset className="stack" style={{ border: 0, padding: 0, margin: 0 }}>
        <legend className="small" style={{ fontWeight: 700 }}>Lịch rảnh hằng tuần (giờ Việt Nam)</legend>
        <span className="hint">Giờ bắt đầu các buổi, ngăn bằng dấu phẩy, ví dụ 19:00, 20:30. Học viên đặt trước ít nhất 2 tiếng.</span>
        {WEEKDAYS.map((d, i) => (
          <label key={d} className="row small" style={{ alignItems: 'center' }}>
            <span style={{ width: 80 }}>{d}</span>
            <input className="input" style={{ flex: 1 }} aria-label={`Giờ rảnh ${d}`} aria-invalid={parsed[i] === null} value={hours[i]} placeholder="Nghỉ"
              onChange={(e) => setHours(hours.map((h, j) => (j === i ? e.target.value : h)))} />
          </label>
        ))}
        {!hoursValid && <span className="small" style={{ color: 'var(--ja-ink)' }}>Có giờ chưa đúng định dạng HH:mm.</span>}
      </fieldset>
      <label className="check"><input type="checkbox" checked={t.active} onChange={(e) => setT({ ...t, active: e.target.checked })} />Đang nhận lịch</label>
      <ErrorBox message={error} />
    </Modal>
  );
}
