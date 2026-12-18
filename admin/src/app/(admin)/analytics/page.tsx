'use client';
import { useState } from 'react';
import { PageHeader, Stat, ErrorBox, Loading, Empty, Seg } from '@/components/ui';
import { LineChart, Funnel } from '@/components/charts';
import { useApi } from '@/lib/api';
import { num, pct, shortDay, vnd } from '@/lib/format';
import type { Analytics } from '@/lib/types';

export default function AnalyticsPage() {
  const [days, setDays] = useState<7 | 30 | 90>(30);
  const { data, error, loading } = useApi<Analytics>(`analytics?days=${days}`);
  return (
    <>
      <PageHeader title="Thống kê" subtitle={`Tính từ hoạt động thật trong app · ${days} ngày gần nhất`}>
        <Seg label="Khoảng thời gian" value={days} onChange={setDays} options={[{ value: 7, label: '7 ngày' }, { value: 30, label: '30 ngày' }, { value: 90, label: '90 ngày' }]} />
      </PageHeader>
      <ErrorBox message={error} />
      {loading && !data ? <Loading rows={8} /> : data && <>
        <div className="stats">
          <Stat label="Người học mỗi ngày (trung bình)" value={num(data.avgDailyActive)} />
          <Stat label="Giữ chân ngày 7" value={pct(data.d7Retention)} />
          <Stat label="Chuyển đổi sang Premium" value={pct(data.conversion, 1)} />
          <Stat label="Doanh thu tháng" value={vnd(data.revenueMonthVnd)} />
        </div>
        <section className="card">
          <div className="card-head"><h2>Người học mỗi ngày</h2><span className="small muted">Số thiết bị có mở app trong ngày</span></div>
          <LineChart label="Người học" points={data.daily.map((d) => ({ x: shortDay(d.day), y: d.active }))} />
        </section>
        <div className="grid2">
          <section className="card">
            <div className="card-head"><h2>Tỷ lệ còn học theo ngày</h2></div>
            <p className="small muted" style={{ marginTop: -8 }}>% người học còn mở app sau N ngày kể từ lúc cài</p>
            <LineChart label="% còn học" yMax={1} format={(v) => pct(v)}
              points={data.retention.map((r) => ({ x: `D${r.day}`, y: r.rate }))} />
          </section>
          <section className="card">
            <div className="card-head"><h2>Phễu chuyển đổi</h2></div>
            <p className="small muted" style={{ marginTop: -8 }}>Từ lúc tải app đến lúc mua Premium</p>
            <Funnel steps={[
              { label: 'Tải app', value: data.funnel.installs },
              { label: 'Đăng ký', value: data.funnel.signups },
              { label: 'Học xong bài đầu', value: data.funnel.firstLesson },
              { label: 'Còn học ngày 7', value: data.funnel.activeD7 },
              { label: 'Mua Premium', value: data.funnel.premium },
            ]} />
          </section>
        </div>
        <section className="card">
          <div className="card-head"><h2>Bài học hay bị bỏ dở</h2></div>
          {data.dropoffs.length === 0 ? <Empty>Chưa có dữ liệu bài học</Empty> : (
            <div className="table-wrap"><table className="t">
              <thead><tr><th>Bài học</th><th>Ngôn ngữ</th><th className="num">Lượt bắt đầu</th><th className="num">Bỏ dở</th><th>Bỏ nhiều nhất ở</th></tr></thead>
              <tbody>{data.dropoffs.map((d) => (
                <tr key={d.lessonId}><td>{d.title}</td><td>{d.language}</td><td className="num">{num(d.starts)}</td>
                  <td className="num"><span className={`badge ${d.abandonRate >= 0.3 ? 'red' : d.abandonRate >= 0.2 ? 'warn' : 'gray'}`}>{pct(d.abandonRate)}</span></td>
                  <td>{d.topQuestion ?? '—'}</td></tr>
              ))}</tbody>
            </table></div>
          )}
        </section>
      </>}
    </>
  );
}
