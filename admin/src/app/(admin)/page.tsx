'use client';
import Link from 'next/link';
import { PageHeader, Stat, ErrorBox, Loading } from '@/components/ui';
import { LineChart } from '@/components/charts';
import { useApi } from '@/lib/api';
import { ACTION_NAME, ENTITY_NAME, dateTime, num, shortDay, vnd } from '@/lib/format';
import type { Overview } from '@/lib/types';

export default function OverviewPage() {
  const { data, error, loading } = useApi<Overview>('overview');
  return (
    <>
      <PageHeader title="Tổng quan" subtitle="Nội dung, người học và hoạt động gần đây" />
      <ErrorBox message={error} />
      {loading && !data ? <Loading rows={6} /> : data && <>
        <div className="stats">
          <Stat label="Tổng số mục từ" value={num(data.content.total)} />
          <Stat label="Thiếu audio" value={num(data.content.missingAudio)} color="var(--warn-ink)" />
          <Stat label="AI tạo · chờ duyệt" value={num(data.content.pendingAi)} color="var(--en-ink)" />
          <Stat label="Người dùng" value={num(data.users.total)} />
          <Stat label="Premium" value={num(data.users.premium)} />
          <Stat label="Doanh thu tháng này" value={vnd(data.revenueMonthVnd)} />
        </div>
        <div className="grid2">
          <section className="card">
            <div className="card-head"><h2>Người học mỗi ngày · 7 ngày</h2><Link href="/analytics" className="small">Xem thống kê</Link></div>
            <LineChart label="Người học mỗi ngày" points={data.dailyActive.map((d) => ({ x: shortDay(d.day), y: d.active }))} />
          </section>
          <section className="card">
            <div className="card-head"><h2>Nội dung trên app</h2><Link href="/lessons" className="small">Quản lý bài học</Link></div>
            <div className="stack small">
              <div className="row"><span className="spacer">Bộ từ</span><b>{num(data.units)}</b></div>
              <div className="row"><span className="spacer">Bài đọc</span><b>{num(data.articles)}</b></div>
              <div className="row"><span className="spacer">Từ đã duyệt</span><b>{num(data.content.byStatus.APPROVED ?? 0)}</b></div>
              <div className="row"><span className="spacer">Từ nháp / chờ duyệt</span><b>{num((data.content.byStatus.DRAFT ?? 0) + (data.content.byStatus.PENDING_REVIEW ?? 0))}</b></div>
              <div className="row"><span className="spacer">Bản nội dung đang phát hành</span>
                <b>{data.lastRelease ? `v${data.lastRelease.version} · ${dateTime(data.lastRelease.createdAt)}` : 'Chưa xuất bản'}</b></div>
              <div className="row"><span className="spacer">Người dùng mới 7 ngày</span><b>{num(data.users.newThisWeek)}</b></div>
            </div>
          </section>
        </div>
        <section className="card">
          <div className="card-head"><h2>Hoạt động gần đây</h2><Link href="/settings#audit" className="small">Xem nhật ký</Link></div>
          {data.recentActivity.length === 0 ? <p className="muted">Chưa có hoạt động</p> : (
            <div className="stack small">
              {data.recentActivity.map((a) => (
                <div className="row" key={a.id}>
                  <span className="spacer"><b>{a.admin?.name ?? 'Hệ thống'}</b> {ACTION_NAME[a.action] ?? a.action} {ENTITY_NAME[a.entity] ?? a.entity} {a.entityId && <code>{a.entityId}</code>}</span>
                  <span className="muted">{dateTime(a.createdAt)}</span>
                </div>
              ))}
            </div>
          )}
        </section>
      </>}
    </>
  );
}
