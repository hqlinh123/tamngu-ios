'use client';
import { ReactNode, useEffect, useState } from 'react';
import { Icon } from './icons';
import { LANG_NAME, STATUS_NAME } from '@/lib/format';
import type { ContentStatus, Lang } from '@/lib/types';

export function PageHeader({ title, subtitle, children }: { title: string; subtitle?: string; children?: ReactNode }) {
  return (
    <div className="head">
      <div className="title"><h1>{title}</h1>{subtitle && <p>{subtitle}</p>}</div>
      {children}
    </div>
  );
}

export function Stat({ label, value, color }: { label: string; value: ReactNode; color?: string }) {
  return <div className="stat"><p>{label}</p><strong style={{ color }}>{value}</strong></div>;
}

export function StatusBadge({ status, missingAudio }: { status: ContentStatus; missingAudio?: boolean }) {
  if (status === 'APPROVED' && missingAudio) return <span className="badge warn">Thiếu audio</span>;
  const cls = status === 'APPROVED' ? 'ok' : status === 'PENDING_REVIEW' ? 'blue' : 'gray';
  return <span className={`badge ${cls}`}>{STATUS_NAME[status]}</span>;
}

export function LangTag({ lang, off }: { lang: Lang; off?: boolean }) {
  return <span className={`lang ${off ? 'off' : lang}`} title={`${LANG_NAME[lang]}${off ? ' · chưa có' : ''}`}>{lang === 'ja' ? 'JP' : lang.toUpperCase()}</span>;
}

export function ErrorBox({ message }: { message?: string }) {
  if (!message) return null;
  return <div className="alert error" role="alert">{message}</div>;
}

export function Empty({ children }: { children: ReactNode }) {
  return <div className="empty">{children}</div>;
}

export function Loading({ rows = 4 }: { rows?: number }) {
  return <div className="stack" aria-busy="true" aria-label="Đang tải">{Array.from({ length: rows }, (_, i) => <div key={i} className="skeleton" />)}</div>;
}

function useEscape(onClose: () => void) {
  useEffect(() => {
    const h = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); };
    window.addEventListener('keydown', h);
    return () => window.removeEventListener('keydown', h);
  }, [onClose]);
}

export function Drawer({ title, onClose, children, footer }: { title: string; onClose: () => void; children: ReactNode; footer?: ReactNode }) {
  useEscape(onClose);
  return (
    <div className="overlay" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <aside className="drawer" role="dialog" aria-modal="true" aria-label={title}>
        <div className="dialog-head"><h2>{title}</h2><button className="btn sm" onClick={onClose} aria-label="Đóng"><Icon name="close" size={16} /></button></div>
        {children}
        {footer && <div className="footer">{footer}</div>}
      </aside>
    </div>
  );
}

export function Modal({ title, onClose, children, footer }: { title: string; onClose: () => void; children: ReactNode; footer?: ReactNode }) {
  useEscape(onClose);
  return (
    <div className="overlay center" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div className="modal" role="dialog" aria-modal="true" aria-label={title}>
        <div className="dialog-head"><h2>{title}</h2><button className="btn sm" onClick={onClose} aria-label="Đóng"><Icon name="close" size={16} /></button></div>
        {children}
        {footer && <div className="footer">{footer}</div>}
      </div>
    </div>
  );
}

/** Hiện thông báo ngắn 3 giây */
export function useToast() {
  const [msg, setMsg] = useState<string>();
  useEffect(() => { if (!msg) return; const t = setTimeout(() => setMsg(undefined), 3000); return () => clearTimeout(t); }, [msg]);
  const node = msg ? <div className="toast" role="status">{msg}</div> : null;
  return { show: setMsg, node };
}

export function Pager({ page, pageSize, total, onPage }: { page: number; pageSize: number; total: number; onPage: (p: number) => void }) {
  const pages = Math.max(1, Math.ceil(total / pageSize));
  if (pages <= 1) return null;
  return (
    <div className="row" style={{ justifyContent: 'flex-end' }}>
      <span className="muted small">Trang {page}/{pages} · {total} mục</span>
      <button className="btn sm" disabled={page <= 1} onClick={() => onPage(page - 1)}>Trước</button>
      <button className="btn sm" disabled={page >= pages} onClick={() => onPage(page + 1)}>Sau</button>
    </div>
  );
}

export function Seg<T extends string | number>({ value, options, onChange, label }: { value: T; options: { value: T; label: string }[]; onChange: (v: T) => void; label: string }) {
  return (
    <div className="seg" role="group" aria-label={label}>
      {options.map((o) => (
        <button key={String(o.value)} className={o.value === value ? 'on' : ''} aria-pressed={o.value === value} onClick={() => onChange(o.value)}>{o.label}</button>
      ))}
    </div>
  );
}

export function Confirm({ title, message, confirmLabel = 'Xác nhận', danger, onConfirm, onClose }:
  { title: string; message: ReactNode; confirmLabel?: string; danger?: boolean; onConfirm: () => Promise<void> | void; onClose: () => void }) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string>();
  return (
    <Modal title={title} onClose={onClose} footer={<>
      <button className="btn" onClick={onClose}>Huỷ</button>
      <button className={`btn ${danger ? 'danger' : 'primary'}`} disabled={busy} onClick={async () => {
        setBusy(true); setError(undefined);
        try { await onConfirm(); onClose(); } catch (e) { setError(e instanceof Error ? e.message : String(e)); } finally { setBusy(false); }
      }}>{busy ? 'Đang xử lý…' : confirmLabel}</button>
    </>}>
      <div>{message}</div>
      <ErrorBox message={error} />
    </Modal>
  );
}
