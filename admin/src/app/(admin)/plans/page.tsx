'use client';
import { useState } from 'react';
import { PageHeader, ErrorBox, Loading, Empty, Modal, Confirm, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { vnd } from '@/lib/format';
import type { PremiumProduct } from '@/lib/types';

const periodLabel = (m: number | null) => (m == null ? 'Mua một lần' : m === 1 ? 'Hằng tháng' : m === 12 ? 'Hằng năm' : `Mỗi ${m} tháng`);

export default function PlansPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const data = useApi<{ plans: PremiumProduct[]; benefits: string[] }>('plans');
  const [editing, setEditing] = useState<PremiumProduct | 'new' | null>(null);
  const [removing, setRemoving] = useState<PremiumProduct | null>(null);

  const move = async (p: PremiumProduct, dir: -1 | 1) => {
    const list = data.data?.plans ?? [];
    const i = list.findIndex((x) => x.id === p.id), j = i + dir;
    if (j < 0 || j >= list.length) return;
    const order = [...list]; [order[i], order[j]] = [order[j], order[i]];
    try {
      await Promise.all(order.map((x, k) => (x.sortOrder === k + 1 ? null : api.patch(`plans/${encodeURIComponent(x.id)}`, { sortOrder: k + 1 }))));
      void data.reload();
    } catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  };
  const toggle = async (p: PremiumProduct) => {
    try { await api.patch(`plans/${encodeURIComponent(p.id)}`, { active: !p.active }); toast.show(p.active ? 'Đã ngừng bán gói' : 'Đã mở bán gói'); void data.reload(); }
    catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  };

  return (
    <>
      <PageHeader title="Gói Premium" subtitle="Tên, mô tả, nhãn và thứ tự các gói trên màn mua Premium của app. App tải lại mỗi lần mở.">
        {canEdit && <button className="btn primary" onClick={() => setEditing('new')}><Icon name="plus" size={16} />Thêm gói</button>}
      </PageHeader>
      <div className="notice small">
        <b>Giá bán do App Store quyết định.</b> Đặt giá và ưu đãi dùng thử trong App Store Connect; app hiển thị đúng giá Apple trả về theo tài khoản người mua.
        Product ID ở đây phải trùng hệt App Store Connect. “Giá tham khảo” chỉ dùng để ước tính doanh thu trong CMS.
      </div>
      <ErrorBox message={data.error} />
      <div className="table-wrap"><table className="t">
        <thead><tr><th>Thứ tự</th><th>Gói</th><th>Kỳ hạn</th><th>Dùng thử</th><th className="num">Giá tham khảo</th><th>Trạng thái</th>{canEdit && <th />}</tr></thead>
        <tbody>
          {data.loading && !data.data && <tr><td colSpan={7}><Loading /></td></tr>}
          {data.data?.plans.map((p, i, all) => (
            <tr key={p.id} className="click" onClick={() => setEditing(p)}>
              <td onClick={(e) => e.stopPropagation()}>
                {canEdit ? (
                  <span className="row" style={{ gap: 4 }}>
                    <button className="btn sm" aria-label="Lên trên" disabled={i === 0} onClick={() => move(p, -1)}>↑</button>
                    <button className="btn sm" aria-label="Xuống dưới" disabled={i === all.length - 1} onClick={() => move(p, 1)}>↓</button>
                  </span>
                ) : i + 1}
              </td>
              <td>
                <b>{p.title}</b> {p.badge && <span className="badge warn">{p.badge}</span>}
                <div className="tiny muted">{p.id}</div>
                {p.note && <div className="small muted">{p.note}</div>}
              </td>
              <td>{periodLabel(p.periodMonths)}</td>
              <td>{p.trialDays ? `${p.trialDays} ngày` : '—'}</td>
              <td className="num">{p.referencePriceVnd ? vnd(p.referencePriceVnd) : '—'}</td>
              <td onClick={(e) => e.stopPropagation()}>
                {canEdit
                  ? <button className={`btn sm ${p.active ? 'ok' : ''}`} onClick={() => toggle(p)}>{p.active ? 'Đang bán' : 'Ngừng bán'}</button>
                  : <span className={`badge ${p.active ? 'ok' : 'gray'}`}>{p.active ? 'Đang bán' : 'Ngừng bán'}</span>}
              </td>
              {canEdit && <td onClick={(e) => e.stopPropagation()}><button className="btn sm danger" aria-label={`Xoá ${p.title}`} onClick={() => setRemoving(p)}><Icon name="trash" size={14} /></button></td>}
            </tr>
          ))}
        </tbody>
      </table>{data.data?.plans.length === 0 && <Empty>Chưa có gói nào — app sẽ không hiện màn mua Premium</Empty>}</div>

      {data.data && <Benefits initial={data.data.benefits} onSaved={() => { toast.show('Đã lưu quyền lợi'); void data.reload(); }} />}

      {editing && <PlanForm plan={editing === 'new' ? undefined : editing} nextOrder={(data.data?.plans.length ?? 0) + 1}
        onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast.show('Đã lưu gói'); void data.reload(); }} />}
      {removing && <Confirm title={`Xoá gói "${removing.title}"?`}
        message="Chỉ xoá được gói chưa có giao dịch nào. Gói đã có người mua thì hãy chuyển sang Ngừng bán." danger confirmLabel="Xoá"
        onConfirm={async () => { await api.delete(`plans/${encodeURIComponent(removing.id)}`); toast.show('Đã xoá'); void data.reload(); }}
        onClose={() => setRemoving(null)} />}
      {toast.node}
    </>
  );
}

function Benefits({ initial, onSaved }: { initial: string[]; onSaved: () => void }) {
  const canEdit = useCanEdit();
  const [text, setText] = useState(initial.join('\n'));
  const [error, setError] = useState<string>();
  const lines = text.split('\n').map((l) => l.trim()).filter(Boolean);
  const changed = lines.join('\n') !== initial.join('\n');
  return (
    <section className="card stack">
      <div className="card-head"><h2>Quyền lợi Premium</h2><span className="small muted">Mỗi dòng một quyền lợi, tối đa 12 dòng</span></div>
      <textarea className="input" rows={6} value={text} disabled={!canEdit} onChange={(e) => setText(e.target.value)} aria-label="Quyền lợi Premium" />
      {lines.length > 12 && <span className="small" style={{ color: 'var(--ja-ink)' }}>Quá 12 dòng.</span>}
      <ErrorBox message={error} />
      {canEdit && <button className="btn primary" style={{ alignSelf: 'flex-start' }} disabled={!changed || lines.length > 12}
        onClick={async () => { try { await api.put('plans/benefits', { benefits: lines }); setError(undefined); onSaved(); } catch (e) { setError(e instanceof Error ? e.message : String(e)); } }}>Lưu quyền lợi</button>}
    </section>
  );
}

function PlanForm({ plan, nextOrder, onClose, onSaved }: { plan?: PremiumProduct; nextOrder: number; onClose: () => void; onSaved: () => void }) {
  const canEdit = useCanEdit();
  const [f, setF] = useState({
    id: plan?.id ?? '', title: plan?.title ?? '', note: plan?.note ?? '', badge: plan?.badge ?? '',
    period: plan ? (plan.periodMonths == null ? '' : String(plan.periodMonths)) : '12',
    trialDays: plan?.trialDays ?? 0, referencePriceVnd: plan?.referencePriceVnd ?? 0, active: plan?.active ?? true,
  });
  const [error, setError] = useState<string>();
  async function save() {
    const body = { title: f.title.trim(), note: f.note.trim(), badge: f.badge.trim() || null, periodMonths: f.period ? Number(f.period) : null,
      trialDays: Number(f.trialDays), referencePriceVnd: Number(f.referencePriceVnd), active: f.active };
    try {
      if (plan) await api.patch(`plans/${encodeURIComponent(plan.id)}`, body);
      else await api.post('plans', { id: f.id.trim(), sortOrder: nextOrder, ...body });
      onSaved();
    } catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  }
  return (
    <Modal title={plan ? `Sửa gói ${plan.title}` : 'Thêm gói Premium'} onClose={onClose}
      footer={canEdit && <><button className="btn" onClick={onClose}>Huỷ</button><button className="btn primary" disabled={!f.title.trim() || (!plan && !f.id.trim())} onClick={save}>Lưu</button></>}>
      <label className="field">Product ID (App Store Connect)
        {plan ? <code>{plan.id}</code>
          : <input className="input" value={f.id} onChange={(e) => setF({ ...f, id: e.target.value })} placeholder="vn.tamngu.premium.yearly" />}
      </label>
      <div className="fields">
        <label className="field">Tên gói<input className="input" value={f.title} disabled={!canEdit} maxLength={40} onChange={(e) => setF({ ...f, title: e.target.value })} placeholder="Theo năm" /></label>
        <label className="field">Nhãn nổi bật<span className="hint">Để trống nếu không có</span>
          <input className="input" value={f.badge} disabled={!canEdit} maxLength={24} onChange={(e) => setF({ ...f, badge: e.target.value })} placeholder="Tiết kiệm nhất" /></label>
      </div>
      <label className="field">Mô tả ngắn<input className="input" value={f.note} disabled={!canEdit} maxLength={120} onChange={(e) => setF({ ...f, note: e.target.value })} placeholder="Thanh toán 1 lần mỗi năm" /></label>
      <div className="fields">
        <label className="field">Kỳ hạn
          <select className="select" value={f.period} disabled={!canEdit} onChange={(e) => setF({ ...f, period: e.target.value })}>
            <option value="1">Hằng tháng</option><option value="3">3 tháng</option><option value="6">6 tháng</option>
            <option value="12">Hằng năm</option><option value="">Mua một lần</option>
          </select></label>
        <label className="field">Dùng thử (ngày)<span className="hint">Phải khớp ưu đãi trong App Store Connect</span>
          <input className="input" type="number" min={0} max={31} value={f.trialDays} disabled={!canEdit} onChange={(e) => setF({ ...f, trialDays: Number(e.target.value) })} /></label>
        <label className="field">Giá tham khảo (₫)
          <input className="input" type="number" min={0} step={1000} value={f.referencePriceVnd} disabled={!canEdit} onChange={(e) => setF({ ...f, referencePriceVnd: Number(e.target.value) })} /></label>
      </div>
      <label className="check"><input type="checkbox" checked={f.active} disabled={!canEdit} onChange={(e) => setF({ ...f, active: e.target.checked })} />Đang bán (hiện trên app)</label>
      <ErrorBox message={error} />
    </Modal>
  );
}
