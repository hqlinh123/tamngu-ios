'use client';
import { FormEvent, Suspense, useState } from 'react';
import { useSearchParams } from 'next/navigation';
import { ErrorBox } from '@/components/ui';

function LoginForm() {
  const next = useSearchParams().get('next');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string>();
  const [busy, setBusy] = useState(false);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true); setError(undefined);
    const res = await fetch('/api/auth/login', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ email, password }) });
    setBusy(false);
    if (!res.ok) { setError((await res.json().catch(() => ({}))).message ?? 'Đăng nhập thất bại'); return; }
    // Chỉ chuyển tới đường dẫn nội bộ
    window.location.href = next && next.startsWith('/') && !next.startsWith('//') ? next : '/';
  }

  return (
    <form className="card stack" onSubmit={submit} style={{ padding: 28 }}>
      <div className="brand" style={{ padding: 0 }}>
        <span className="logo"><i style={{ left: 5, top: 6, background: 'var(--en)' }} /><i style={{ right: 5, top: 6, background: 'var(--ja)' }} /><i style={{ left: 11, bottom: 5, background: 'var(--zh)' }} /></span>
        Tam Ngữ Admin
      </div>
      <h1 style={{ fontSize: 22 }}>Đăng nhập quản trị</h1>
      <label className="field">Email<input className="input" type="email" autoComplete="username" required value={email} onChange={(e) => setEmail(e.target.value)} /></label>
      <label className="field">Mật khẩu<input className="input" type="password" autoComplete="current-password" required value={password} onChange={(e) => setPassword(e.target.value)} /></label>
      <ErrorBox message={error} />
      <button className="btn primary" disabled={busy} type="submit">{busy ? 'Đang đăng nhập…' : 'Đăng nhập'}</button>
    </form>
  );
}

export default function LoginPage() {
  return <div className="login"><Suspense><LoginForm /></Suspense></div>;
}
