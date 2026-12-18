'use client';
import { useMemo, useState } from 'react';
import { PageHeader, ErrorBox, Loading, Empty, Pager, Seg, Drawer, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { LANG_NAME, date, dateTime, num, vnd } from '@/lib/format';
import type { AppUser, Page, Payment, UserDetail } from '@/lib/types';

export default function UsersPage() {
  const [tab, setTab] = useState<'users' | 'payments'>('users');
  return (
    <>
      <PageHeader title="Người dùng" subtitle="Người học, gói Premium và giao dịch" />
      <Seg label="Mục" value={tab} onChange={setTab} options={[{ value: 'users', label: 'Người học' }, { value: 'payments', label: 'Giao dịch' }]} />
      {tab === 'users' ? <Users /> : <Payments />}
    </>
  );
}

function Users() {
  const toast = useToast();
  const [q, setQ] = useState('');
  const [plan, setPlan] = useState('');
  const [page, setPage] = useState(1);
  const [open, setOpen] = useState<string | null>(null);
  const query = useMemo(() => new URLSearchParams(Object.entries({ q: q.trim(), plan, page: String(page) }).filter(([, v]) => v)).toString(), [q, plan, page]);
  const list = useApi<Page<AppUser>>(`users?${query}`);
  return (
    <>
      <div className="row">
        <label className="search"><span><Icon name="search" size={16} /></span><input className="input" type="search" aria-label="Tìm người dùng" placeholder="Tìm theo email, tên…" value={q} onChange={(e) => { setQ(e.target.value); setPage(1); }} /></label>
        <select className={`chip ${plan ? 'on' : ''}`} aria-label="Gói" value={plan} onChange={(e) => { setPlan(e.target.value); setPage(1); }}>
          <option value="">Mọi gói</option><option value="FREE">Miễn phí</option><option value="PREMIUM">Premium</option>
        </select>
      </div>
      <ErrorBox message={list.error} />
      <div className="table-wrap"><table className="t">
        <thead><tr><th>Người học</th><th>Ngôn ngữ</th><th>Gói</th><th className="num">XP</th><th className="num">Chuỗi</th><th>Hoạt động gần nhất</th><th>Tham gia</th></tr></thead>
        <tbody>
          {list.loading && !list.data && <tr><td colSpan={7}><Loading /></td></tr>}
          {list.data?.items.map((u) => (
            <tr key={u.id} className="click" onClick={() => setOpen(u.id)}>
              <td><b>{u.name}</b> {u.blocked && <span className="badge red">Đã khoá</span>}<div className="tiny muted">{u.email}</div></td>
              <td>{u.languages.map((l) => LANG_NAME[l]).join(', ') || '—'}</td>
              <td>{u.plan === 'PREMIUM' ? <span className="badge blue">Premium{u.premiumUntil && ` · đến ${date(u.premiumUntil)}`}</span> : <span className="badge gray">Miễn phí</span>}</td>
              <td className="num">{num(u.totalXp)}</td><td className="num">{num(u.streakDays)}</td>
              <td className="small muted">{dateTime(u.lastActiveAt)}</td><td className="small muted">{date(u.createdAt)}</td>
            </tr>
          ))}
        </tbody>
      </table>{list.data?.items.length === 0 && <Empty>Chưa có người dùng — người học sẽ xuất hiện khi app nối backend tài khoản (giai đoạn 2)</Empty>}</div>
      {list.data && <Pager page={list.data.page} pageSize={list.data.pageSize} total={list.data.total} onPage={setPage} />}
      {open && <UserDrawer id={open} onClose={() => setOpen(null)} onChanged={(m) => { toast.show(m); void list.reload(); }} />}
      {toast.node}
    </>
  );
}

function UserDrawer({ id, onClose, onChanged }: { id: string; onClose: () => void; onChanged: (m: string) => void }) {
  const canEdit = useCanEdit();
  const u = useApi<UserDetail>(`users/${id}`);
  const [until, setUntil] = useState('');
  const [error, setError] = useState<string>();
  const update = async (body: Record<string, unknown>, msg: string) => {
    setError(undefined);
    try { await api.patch(`users/${id}`, body); await u.reload(); onChanged(msg); } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  };
  return (
    <Drawer title={u.data?.name ?? 'Người dùng'} onClose={onClose}>
      {!u.data ? <Loading /> : <>
        <div className="small stack">
          <div className="row"><span className="spacer muted">Email</span>{u.data.email}</div>
          <div className="row"><span className="spacer muted">Gói</span>{u.data.plan === 'PREMIUM' ? `Premium${u.data.premiumUntil ? ` đến ${date(u.data.premiumUntil)}` : ''}` : 'Miễn phí'}</div>
          <div className="row"><span className="spacer muted">Mục tiêu</span>{u.data.dailyGoalMinutes} phút/ngày</div>
          <div className="row"><span className="spacer muted">Tổng XP · Chuỗi</span>{num(u.data.totalXp)} · {u.data.streakDays} ngày</div>
          <div className="row"><span className="spacer muted">30 ngày qua</span>
            {Object.keys(u.data.activity30d).length ? `${u.data.activity30d.lesson_complete ?? 0} bài học · ${u.data.activity30d.app_open ?? 0} lần mở app` : 'Không hoạt động'}</div>
        </div>
        {canEdit && <section className="card stack">
          <h2>Quản lý</h2>
          <div className="row">
            <input className="input" type="date" aria-label="Premium đến ngày" value={until} onChange={(e) => setUntil(e.target.value)} style={{ maxWidth: 180 }} />
            <button className="btn sm" disabled={!until} onClick={() => update({ plan: 'PREMIUM', premiumUntil: new Date(`${until}T23:59:59`).toISOString() }, 'Đã cấp Premium')}>Cấp / gia hạn Premium</button>
            {u.data.plan === 'PREMIUM' && <button className="btn sm" onClick={() => update({ plan: 'FREE', premiumUntil: null }, 'Đã chuyển về miễn phí')}>Huỷ Premium</button>}
          </div>
          <button className={`btn sm ${u.data.blocked ? 'ok' : 'danger'}`} style={{ alignSelf: 'flex-start' }}
            onClick={() => update({ blocked: !u.data!.blocked }, u.data!.blocked ? 'Đã mở khoá' : 'Đã khoá tài khoản')}>{u.data.blocked ? 'Mở khoá tài khoản' : 'Khoá tài khoản'}</button>
          <ErrorBox message={error} />
        </section>}
        <section className="stack"><h2>Giao dịch</h2>
          {u.data.payments.length === 0 ? <p className="muted small">Chưa có</p> : u.data.payments.map((p) => (
            <div key={p.id} className="row small"><span className="spacer">{p.productId} · {p.provider}</span><b>{vnd(p.amount)}</b><span className="muted">{date(p.createdAt)}</span></div>
          ))}
        </section>
        <section className="stack"><h2>Buổi học 1-1</h2>
          {u.data.bookings.length === 0 ? <p className="muted small">Chưa có</p> : u.data.bookings.map((b) => (
            <div key={b.id} className="row small"><span className="spacer">{b.tutor?.name} · {dateTime(b.startsAt)}</span><span className="badge gray">{b.status}</span></div>
          ))}
        </section>
      </>}
      <ErrorBox message={u.error} />
    </Drawer>
  );
}

function Payments() {
  const [page, setPage] = useState(1);
  const [provider, setProvider] = useState('');
  const list = useApi<Page<Payment> & { totalPaid: number }>(`payments?page=${page}${provider ? `&provider=${provider}` : ''}`);
  return (
    <>
      <div className="row">
        <select className={`chip ${provider ? 'on' : ''}`} aria-label="Kênh thanh toán" value={provider} onChange={(e) => { setProvider(e.target.value); setPage(1); }}>
          <option value="">Mọi kênh</option><option value="appstore">App Store</option><option value="momo">MoMo</option><option value="zalopay">ZaloPay</option><option value="vnpay">VNPay</option><option value="card">Thẻ</option>
        </select>
        <span className="spacer" />{list.data && <span className="small">Tổng đã thu: <b>{vnd(list.data.totalPaid)}</b></span>}
      </div>
      <ErrorBox message={list.error} />
      <div className="table-wrap"><table className="t">
        <thead><tr><th>Người dùng</th><th>Sản phẩm</th><th>Kênh</th><th className="num">Số tiền</th><th>Trạng thái</th><th>Thời gian</th></tr></thead>
        <tbody>{list.data?.items.map((p) => (
          <tr key={p.id}><td>{p.user?.name}<div className="tiny muted">{p.user?.email}</div></td><td>{p.productId}</td><td>{p.provider}</td>
            <td className="num">{vnd(p.amount)}</td><td><span className={`badge ${p.status === 'PAID' ? 'ok' : p.status === 'REFUNDED' ? 'warn' : 'gray'}`}>{p.status}</span></td><td className="small muted">{dateTime(p.createdAt)}</td></tr>
        ))}</tbody>
      </table>{list.data?.items.length === 0 && <Empty>Chưa có giao dịch</Empty>}</div>
      {list.data && <Pager page={list.data.page} pageSize={list.data.pageSize} total={list.data.total} onPage={setPage} />}
    </>
  );
}
