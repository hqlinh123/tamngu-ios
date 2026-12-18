'use client';
import { useId, useMemo, useState } from 'react';
import { num } from '@/lib/format';

/**
 * Biểu đồ đường một chuỗi số liệu: đường 2px, lưới nhạt, rê chuột hiện giá trị (crosshair + tooltip),
 * có nút xem dạng bảng cho trình đọc màn hình và khi cần số chính xác.
 */
export function LineChart({ points, format = num, height = 220, yMax, label }: {
  points: { x: string; y: number | null }[];
  format?: (v: number) => string;
  height?: number;
  yMax?: number;
  label: string;
}) {
  const [hover, setHover] = useState<number | null>(null);
  const [asTable, setAsTable] = useState(false);
  const id = useId();
  const W = 640, H = height, L = 44, R = 12, T = 12, B = 28;
  const values = points.map((p) => p.y).filter((v): v is number => v !== null);
  const max = yMax ?? niceMax(Math.max(1, ...values));
  const x = (i: number) => L + (points.length <= 1 ? (W - L - R) / 2 : (i * (W - L - R)) / (points.length - 1));
  const y = (v: number) => T + (1 - v / max) * (H - T - B);
  const ticks = [0, 0.25, 0.5, 0.75, 1].map((f) => f * max);
  const path = useMemo(() => {
    let d = '', pen = false;
    points.forEach((p, i) => {
      if (p.y === null) { pen = false; return; }
      d += `${pen ? 'L' : 'M'}${x(i).toFixed(1)},${y(p.y).toFixed(1)}`; pen = true;
    });
    return d;
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [points, max]);
  const step = Math.max(1, Math.ceil(points.length / 8));

  if (!points.length) return <div className="empty">Chưa có dữ liệu</div>;

  return (
    <div className="chart">
      <div className="row" style={{ justifyContent: 'flex-end', marginBottom: 4 }}>
        <button className="btn sm" onClick={() => setAsTable(!asTable)} aria-pressed={asTable}>{asTable ? 'Xem biểu đồ' : 'Xem bảng'}</button>
      </div>
      {asTable ? (
        <div className="table-wrap"><table className="t" style={{ minWidth: 0 }}>
          <thead><tr><th>Mốc</th><th className="num">{label}</th></tr></thead>
          <tbody>{points.map((p) => <tr key={p.x}><td>{p.x}</td><td className="num">{p.y === null ? '—' : format(p.y)}</td></tr>)}</tbody>
        </table></div>
      ) : (
        <svg viewBox={`0 0 ${W} ${H}`} role="img" aria-labelledby={id}
          onMouseLeave={() => setHover(null)}
          onMouseMove={(e) => {
            const r = e.currentTarget.getBoundingClientRect();
            const px = ((e.clientX - r.left) / r.width) * W;
            let best = 0, dist = Infinity;
            points.forEach((_, i) => { const d = Math.abs(x(i) - px); if (d < dist) { dist = d; best = i; } });
            setHover(best);
          }}>
          <title id={id}>{label}</title>
          <g className="grid">{ticks.map((t) => <line key={t} x1={L} x2={W - R} y1={y(t)} y2={y(t)} />)}</g>
          <g className="axis">
            {ticks.map((t) => <text key={t} x={L - 8} y={y(t) + 4} textAnchor="end">{format(t)}</text>)}
            {points.map((p, i) => (i % step === 0 || i === points.length - 1) && <text key={p.x} x={x(i)} y={H - 8} textAnchor="middle">{p.x}</text>)}
          </g>
          <path d={path} fill="none" stroke="var(--en)" strokeWidth={2} strokeLinejoin="round" strokeLinecap="round" />
          {points.length <= 12 && points.map((p, i) => p.y !== null && (
            <circle key={p.x} cx={x(i)} cy={y(p.y)} r={4} fill="var(--en)" stroke="var(--surface)" strokeWidth={2} />
          ))}
          {hover !== null && points[hover].y !== null && <>
            <line x1={x(hover)} x2={x(hover)} y1={T} y2={H - B} stroke="var(--ink3)" strokeDasharray="3 3" />
            <circle cx={x(hover)} cy={y(points[hover].y!)} r={5} fill="var(--en)" stroke="var(--surface)" strokeWidth={2} />
          </>}
        </svg>
      )}
      {!asTable && hover !== null && points[hover].y !== null && (
        <div className="tip" style={{ left: `${(x(hover) / W) * 100}%`, top: `${(y(points[hover].y!) / H) * 100}%` }}>
          {points[hover].x}: <b>{format(points[hover].y!)}</b>
        </div>
      )}
    </div>
  );
}

function niceMax(v: number) {
  const p = Math.pow(10, Math.floor(Math.log10(v)));
  const n = v / p;
  return (n <= 1 ? 1 : n <= 2 ? 2 : n <= 5 ? 5 : 10) * p;
}

/** Phễu: thanh ngang một màu, tỉ lệ so với bước đầu, nhãn số nằm ngoài thanh */
export function Funnel({ steps }: { steps: { label: string; value: number }[] }) {
  const first = steps[0]?.value || 0;
  return (
    <div role="list" aria-label="Phễu chuyển đổi">
      {steps.map((s, i) => {
        const share = first ? s.value / first : 0;
        const prev = i > 0 && steps[i - 1].value ? s.value / steps[i - 1].value : null;
        return (
          <div className="funnel-row" role="listitem" key={s.label} title={prev !== null ? `${Math.round(prev * 100)}% so với bước trước` : undefined}>
            <span className="small">{s.label}</span>
            <div className="funnel-bar"><i style={{ width: `${Math.max(share * 100, s.value ? 1 : 0)}%` }} /></div>
            <span className="small" style={{ textAlign: 'right', fontVariantNumeric: 'tabular-nums' }}>
              <b>{num(s.value)}</b> <span className="muted">{first ? `${Math.round(share * 100)}%` : ''}</span>
            </span>
          </div>
        );
      })}
    </div>
  );
}
