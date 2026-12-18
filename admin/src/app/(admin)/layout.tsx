'use client';
import { ReactNode } from 'react';
import { Sidebar } from '@/components/sidebar';
import { AdminProvider } from '@/components/admin-context';
import { useApi } from '@/lib/api';
import type { Admin, WordStats } from '@/lib/types';

export default function AdminLayout({ children }: { children: ReactNode }) {
  const me = useApi<Admin>('auth/me');
  const stats = useApi<WordStats>('words/stats');
  return (
    <AdminProvider admin={me.data ?? null}>
      <div className="shell">
        <Sidebar pendingAi={stats.data?.pendingAi} />
        <main className="main">{children}</main>
      </div>
    </AdminProvider>
  );
}
