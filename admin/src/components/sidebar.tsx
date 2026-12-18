'use client';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { Icon, IconName } from './icons';
import { useAdmin } from './admin-context';
import { ROLE_NAME } from '@/lib/format';

const MAIN: { href: string; label: string; icon: IconName; badge?: 'ai' }[] = [
  { href: '/', label: 'Tổng quan', icon: 'home' },
  { href: '/lessons', label: 'Bài học', icon: 'lessons' },
  { href: '/vocabulary', label: 'Từ vựng', icon: 'words' },
  { href: '/audio', label: 'Audio', icon: 'audio' },
  { href: '/ai', label: 'Nội dung AI', icon: 'ai', badge: 'ai' },
  { href: '/articles', label: 'Bài đọc', icon: 'article' },
  { href: '/traps', label: 'Cặp bẫy Nhật–Trung', icon: 'trap' },
  { href: '/users', label: 'Người dùng', icon: 'users' },
  { href: '/plans', label: 'Gói Premium', icon: 'crown' },
  { href: '/reminders', label: 'Thông báo nhắc học', icon: 'bell' },
  { href: '/tutors', label: 'Giáo viên 1-1', icon: 'tutor' },
  { href: '/analytics', label: 'Thống kê', icon: 'chart' },
  { href: '/settings', label: 'Cài đặt', icon: 'settings' },
];

export function Sidebar({ pendingAi }: { pendingAi?: number }) {
  const path = usePathname();
  const admin = useAdmin();
  const active = (href: string) => (href === '/' ? path === '/' : path.startsWith(href));
  return (
    <nav className="nav" aria-label="Quản trị">
      <div className="brand">
        <span className="logo" role="img" aria-label="Tam Ngữ">
          <i style={{ left: 5, top: 6, background: 'var(--en)' }} /><i style={{ right: 5, top: 6, background: 'var(--ja)' }} /><i style={{ left: 11, bottom: 5, background: 'var(--zh)' }} />
        </span>
        Tam Ngữ Admin
      </div>
      {MAIN.map((m) => (
        <Link key={m.href} href={m.href} className={active(m.href) ? 'active' : ''} aria-current={active(m.href) ? 'page' : undefined}>
          <Icon name={m.icon} />{m.label}
          {m.badge === 'ai' && !!pendingAi && <span className="count" aria-label={`${pendingAi} mục chờ duyệt`}>{pendingAi}</span>}
        </Link>
      ))}
      {admin && (
        <div className="me">
          <div style={{ fontWeight: 700 }}>{admin.name}</div>
          <div className="muted tiny">{admin.email} · {ROLE_NAME[admin.role]}</div>
          <button className="btn sm" style={{ marginTop: 8 }} onClick={async () => {
            await fetch('/api/auth/logout', { method: 'POST' });
            window.location.href = '/login';
          }}><Icon name="logout" size={15} />Đăng xuất</button>
        </div>
      )}
    </nav>
  );
}
