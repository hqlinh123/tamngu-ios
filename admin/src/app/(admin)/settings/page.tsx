'use client';
import { useState } from 'react';
import { PageHeader, ErrorBox, Loading, Modal, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useAdmin, useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { ACTION_NAME, ENTITY_NAME, ROLE_NAME, dateTime } from '@/lib/format';
import type { Admin, AuditEntry, Role, Settings } from '@/lib/types';

const LABELS: Record<string, { label: string; hint?: string }> = {
  aiFreeTurnsPerDay: { label: 'Lượt AI miễn phí mỗi ngày', hint: 'Gói miễn phí; Premium không giới hạn' },
  dailyGoalOptions: { label: 'Các mức mục tiêu học (phút)', hint: 'Ngăn bằng dấu phẩy' },
  premiumProducts: { label: 'Mã sản phẩm Premium (App Store)', hint: 'Ngăn bằng dấu phẩy' },
  maintenanceMessage: { label: 'Thông báo bảo trì', hint: 'Để trống nếu không bảo trì' },
  minAppVersion: { label: 'Phiên bản app tối thiểu', hint: 'App cũ hơn sẽ được nhắc cập nhật' },
  supportEmail: { label: 'Email hỗ trợ' },
};

export default function SettingsPage() {
  const admin = useAdmin();
  return (
    <>
      <PageHeader title="Cài đặt" subtitle="Cấu hình app, tài khoản quản trị và nhật ký thao tác" />
      <AppSettings />
      {admin?.role === 'OWNER' && <Admins />}
      <Audit />
    </>
  );
}

function AppSettings() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const s = useApi<Settings>('settings');
  const [draft, setDraft] = useState<Record<string, string>>({});
  const show = (k: string) => draft[k] ?? (Array.isArray(s.data?.[k]) ? (s.data?.[k] as unknown[]).join(', ') : String(s.data?.[k] ?? ''));
  async function save(k: string) {
    const original = s.data?.[k];
    const raw = show(k);
    const value = Array.isArray(original)
      ? raw.split(',').map((x) => x.trim()).filter(Boolean).map((x) => (typeof original[0] === 'number' ? Number(x) : x))
      : typeof original === 'number' ? Number(raw) : raw;
    try { await api.put(`settings/${k}`, { value }); toast.show('Đã lưu'); setDraft((d) => { const c = { ...d }; delete c[k]; return c; }); void s.reload(); }
    catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  }
  return (
    <section className="card">
      <div className="card-head"><h2>Cấu hình app</h2><span className="small muted">App tải cấu hình mỗi lần mở</span></div>
      <ErrorBox message={s.error} />
      {!s.data ? <Loading /> : (
        <div className="stack">
          {Object.keys(LABELS).map((k) => (
            <div className="row" key={k} style={{ alignItems: 'flex-end' }}>
              <label className="field" style={{ flex: 1 }}>{LABELS[k].label}{LABELS[k].hint && <span className="hint">{LABELS[k].hint}</span>}
                <input className="input" value={show(k)} disabled={!canEdit} type={typeof s.data![k] === 'number' ? 'number' : 'text'}
                  onChange={(e) => setDraft((d) => ({ ...d, [k]: e.target.value }))} />
              </label>
              {canEdit && <button className="btn" disabled={draft[k] === undefined} onClick={() => save(k)}>Lưu</button>}
            </div>
          ))}
        </div>
      )}
      {toast.node}
    </section>
  );
}

function Admins() {
  const toast = useToast();
  const me = useAdmin();
  const list = useApi<Admin[]>('admins');
  const [adding, setAdding] = useState(false);
  const update = async (a: Admin, body: Record<string, unknown>, msg: string) => {
    try { await api.patch(`admins/${a.id}`, body); toast.show(msg); void list.reload(); } catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  };
  return (
    <section className="card">
      <div className="card-head"><h2>Tài khoản quản trị</h2><button className="btn sm" onClick={() => setAdding(true)}><Icon name="plus" size={14} />Thêm</button></div>
      <p className="small muted" style={{ marginTop: -6 }}>Chủ sở hữu: toàn quyền · Biên tập: sửa nội dung, duyệt AI, quản lý người dùng · Chỉ xem: không sửa được gì</p>
      <ErrorBox message={list.error} />
      <div className="table-wrap"><table className="t" style={{ minWidth: 620 }}>
        <thead><tr><th>Tài khoản</th><th>Vai trò</th><th>Đăng nhập gần nhất</th><th>Trạng thái</th></tr></thead>
        <tbody>{list.data?.map((a) => (
          <tr key={a.id}>
            <td><b>{a.name}</b>{a.id === me?.id && <span className="badge blue" style={{ marginLeft: 6 }}>Bạn</span>}<div className="tiny muted">{a.email}</div></td>
            <td><select className="select" style={{ height: 32 }} aria-label={`Vai trò của ${a.name}`} value={a.role} onChange={(e) => update(a, { role: e.target.value }, 'Đã đổi vai trò')}>
              {(['OWNER', 'EDITOR', 'VIEWER'] as Role[]).map((r) => <option key={r} value={r}>{ROLE_NAME[r]}</option>)}
            </select></td>
            <td className="small muted">{dateTime(a.lastLoginAt)}</td>
            <td><button className={`btn sm ${a.active ? 'danger' : 'ok'}`} disabled={a.id === me?.id} onClick={() => update(a, { active: !a.active }, a.active ? 'Đã khoá' : 'Đã mở khoá')}>{a.active ? 'Khoá' : 'Mở khoá'}</button></td>
          </tr>
        ))}</tbody>
      </table></div>
      {adding && <AddAdmin onClose={() => setAdding(false)} onDone={() => { setAdding(false); toast.show('Đã thêm tài khoản'); void list.reload(); }} />}
      {toast.node}
    </section>
  );
}

function AddAdmin({ onClose, onDone }: { onClose: () => void; onDone: () => void }) {
  const [f, setF] = useState({ email: '', name: '', password: '', role: 'EDITOR' as Role });
  const [error, setError] = useState<string>();
  return (
    <Modal title="Thêm tài khoản quản trị" onClose={onClose} footer={<><button className="btn" onClick={onClose}>Huỷ</button>
      <button className="btn primary" disabled={!f.email || !f.name || f.password.length < 8} onClick={async () => {
        try { await api.post('admins', f); onDone(); } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
      }}>Thêm</button></>}>
      <label className="field">Họ tên<input className="input" value={f.name} onChange={(e) => setF({ ...f, name: e.target.value })} /></label>
      <label className="field">Email<input className="input" type="email" value={f.email} onChange={(e) => setF({ ...f, email: e.target.value })} /></label>
      <label className="field">Mật khẩu tạm<span className="hint">Tối thiểu 8 ký tự; gửi riêng cho người được thêm</span><input className="input" type="password" autoComplete="new-password" value={f.password} onChange={(e) => setF({ ...f, password: e.target.value })} /></label>
      <label className="field">Vai trò<select className="select" value={f.role} onChange={(e) => setF({ ...f, role: e.target.value as Role })}>
        {(['EDITOR', 'VIEWER', 'OWNER'] as Role[]).map((r) => <option key={r} value={r}>{ROLE_NAME[r]}</option>)}</select></label>
      <ErrorBox message={error} />
    </Modal>
  );
}

function Audit() {
  const log = useApi<AuditEntry[]>('audit');
  return (
    <section className="card" id="audit">
      <div className="card-head"><h2>Nhật ký thao tác</h2><span className="small muted">100 thao tác gần nhất</span></div>
      <ErrorBox message={log.error} />
      {!log.data ? <Loading /> : (
        <div className="stack small">{log.data.map((a) => (
          <div className="row" key={a.id}>
            <span className="spacer"><b>{a.admin?.name ?? 'Hệ thống'}</b> {ACTION_NAME[a.action] ?? a.action} {ENTITY_NAME[a.entity] ?? a.entity} {a.entityId && <code>{a.entityId}</code>}</span>
            <span className="muted">{dateTime(a.createdAt)}</span>
          </div>
        ))}</div>
      )}
    </section>
  );
}
