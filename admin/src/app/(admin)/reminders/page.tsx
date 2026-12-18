'use client';
import { useEffect, useState } from 'react';
import { PageHeader, Stat, ErrorBox, Loading, useToast } from '@/components/ui';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { clock, num, parseTimes, pct, renderTemplate, unknownPlaceholders } from '@/lib/format';

type Kind = 'mainStudy' | 'dueReview' | 'quickWords' | 'streakGuard' | 'lockScreenWord' | 'quietHours';
interface Template { title: string; body: string }
interface Reminder {
  kind: Kind; isOn: boolean; hour: number; minute: number; weekdays: number[];
  endHour?: number; endMinute?: number; times?: number[]; minDueCards?: number; everyHours?: number;
}
interface Data {
  templates: Record<string, Template>; defaults: Reminder[]; placeholders: string[];
  stats: { usersWithProgress: number; usersWithReminders: number; enabled: Record<Kind, number>; studyHours: { hour: number; users: number }[] };
}

const NAMES: Record<Kind, string> = {
  mainStudy: 'Giờ học chính', dueReview: 'Ôn tập thẻ đến hạn', quickWords: 'Luyện từ nhanh',
  streakGuard: 'Giữ chuỗi ngày', lockScreenWord: 'Từ mới trên màn khoá', quietHours: 'Không làm phiền',
};
const WHEN: Record<string, string> = {
  mainStudy: 'Vào giờ đã chọn, bỏ qua nếu hôm nay đã đủ mục tiêu',
  dueReview: 'Khi số thẻ đến hạn đạt ngưỡng',
  quickWords: 'Mỗi mốc giờ, mỗi lần một từ khác',
  streakGuard: 'Chỉ khi hôm nay chưa học',
  lockScreenWord: 'Cách đều trong ngày, mỗi lần một từ',
};
const VAR_HELP: Record<string, string> = {
  phut: 'số phút còn thiếu', bai: 'bài tiếp theo', the: 'số thẻ đến hạn', chuoi: 'số ngày chuỗi',
  tu: 'từ (ngôn ngữ đang học)', doc: 'cách đọc', nghia: 'nghĩa tiếng Việt', tam_ngu: 'từ ở 2 ngôn ngữ kia',
};
const SAMPLE = { phut: '15', bai: 'Đặt phòng khách sạn', the: '12', chuoi: '6', tu: '駅', doc: 'えき', nghia: 'nhà ga', tam_ngu: 'station · 车站' };
const DAYS = [[2, 'T2'], [3, 'T3'], [4, 'T4'], [5, 'T5'], [6, 'T6'], [7, 'T7'], [1, 'CN']] as const;

export default function RemindersPage() {
  const data = useApi<Data>('reminders');
  const toast = useToast();
  return (
    <>
      <PageHeader title="Thông báo nhắc học" subtitle="iPhone của người học tự đặt thông báo (chạy cả khi không có mạng). Ở đây quyết định câu chữ thông báo và cài đặt mặc định cho người mới. App nhận thay đổi ở lần mở tiếp theo." />
      <ErrorBox message={data.error} />
      {!data.data ? <Loading rows={6} /> : (
        <>
          <Stats d={data.data} />
          <Templates d={data.data} onSaved={() => { toast.show('Đã lưu mẫu thông báo'); void data.reload(); }} />
          <Defaults d={data.data} onSaved={() => { toast.show('Đã lưu cài đặt mặc định'); void data.reload(); }} />
        </>
      )}
      {toast.node}
    </>
  );
}

function Stats({ d }: { d: Data }) {
  const s = d.stats;
  const base = Math.max(1, s.usersWithReminders);
  const peak = Math.max(1, ...s.studyHours.map((h) => h.users));
  const hours = s.studyHours.filter((h) => h.users > 0);
  return (
    <>
      <div className="stats">
        <Stat label="Người học đã lưu cài đặt nhắc" value={`${num(s.usersWithReminders)} / ${num(s.usersWithProgress)}`} />
        <Stat label="Bật giờ học chính" value={pct(s.enabled.mainStudy / base)} />
        <Stat label="Bật giữ chuỗi ngày" value={pct(s.enabled.streakGuard / base)} />
        <Stat label="Bật từ mới trên màn khoá" value={pct(s.enabled.lockScreenWord / base)} />
      </div>
      <section className="card">
        <div className="card-head"><h2>Giờ học chính người học chọn</h2><span className="small muted">Số người bật nhắc giờ học, theo giờ</span></div>
        {hours.length === 0 ? <p className="small muted">Chưa có ai lưu cài đặt nhắc học.</p> : (
          <div role="table" aria-label="Số người theo giờ học chính" className="stack" style={{ gap: 6 }}>
            {hours.map((h) => (
              <div role="row" key={h.hour} className="row small" style={{ gap: 10 }} title={`${clock(h.hour * 60)}: ${h.users} người`}>
                <span role="cell" style={{ width: 44 }}>{clock(h.hour * 60)}</span>
                <span role="cell" style={{ flex: 1 }}>
                  <span style={{ display: 'block', height: 14, width: `${(h.users / peak) * 100}%`, minWidth: 4, background: '#2F5BEA', borderRadius: '0 4px 4px 0' }} />
                </span>
                <span role="cell" style={{ width: 48, textAlign: 'right' }}>{num(h.users)}</span>
              </div>
            ))}
          </div>
        )}
      </section>
    </>
  );
}

function Templates({ d, onSaved }: { d: Data; onSaved: () => void }) {
  const canEdit = useCanEdit();
  const [t, setT] = useState(d.templates);
  const [error, setError] = useState<string>();
  useEffect(() => setT(d.templates), [d.templates]);
  const kinds = Object.keys(WHEN);
  const problems = kinds.flatMap((k) => unknownPlaceholders(`${t[k]?.title ?? ''} ${t[k]?.body ?? ''}`, d.placeholders).map((p) => `${NAMES[k as Kind]}: {${p}}`));
  const changed = JSON.stringify(t) !== JSON.stringify(d.templates);
  const edit = (k: string, field: keyof Template, v: string) => setT({ ...t, [k]: { ...(t[k] ?? { title: '', body: '' }), [field]: v } });
  return (
    <section className="card stack">
      <div className="card-head"><h2>Câu chữ thông báo</h2></div>
      <p className="small muted" style={{ marginTop: -8 }}>
        Biến dùng được: {d.placeholders.map((p) => <code key={p} title={VAR_HELP[p]} style={{ marginRight: 6 }}>{`{${p}}`}</code>)} — rê chuột để xem ý nghĩa. App thay bằng số liệu thật của từng người.
      </p>
      {kinds.map((k) => (
        <div key={k} className="grid2" style={{ alignItems: 'start' }}>
          <div className="stack">
            <b>{NAMES[k as Kind]}</b>
            <span className="small muted">{WHEN[k]}</span>
            <label className="field">Tiêu đề<input className="input" maxLength={60} value={t[k]?.title ?? ''} disabled={!canEdit} onChange={(e) => edit(k, 'title', e.target.value)} /></label>
            <label className="field">Nội dung<textarea className="input" rows={2} maxLength={180} value={t[k]?.body ?? ''} disabled={!canEdit} onChange={(e) => edit(k, 'body', e.target.value)} /></label>
          </div>
          <div aria-label={`Xem trước ${NAMES[k as Kind]}`} style={{ background: 'var(--bg)', borderRadius: 16, padding: 14, alignSelf: 'center' }}>
            <div className="tiny muted">TAM NGỮ · bây giờ</div>
            <div style={{ fontWeight: 700 }}>{renderTemplate(t[k]?.title ?? '', SAMPLE, d.placeholders)}</div>
            <div className="small">{renderTemplate(t[k]?.body ?? '', SAMPLE, d.placeholders)}</div>
          </div>
        </div>
      ))}
      {problems.length > 0 && <span className="small" style={{ color: 'var(--ja-ink)' }}>Biến không hợp lệ — {problems.join(', ')}</span>}
      <ErrorBox message={error} />
      {canEdit && (
        <div className="row">
          <button className="btn primary" disabled={!changed || problems.length > 0}
            onClick={async () => { try { await api.put('reminders/templates', { templates: t }); setError(undefined); onSaved(); } catch (e) { setError(e instanceof Error ? e.message : String(e)); } }}>Lưu câu chữ</button>
          {changed && <button className="btn" onClick={() => setT(d.templates)}>Huỷ thay đổi</button>}
        </div>
      )}
    </section>
  );
}

const toTime = (h: number, m: number) => `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
const fromTime = (v: string) => { const [h, m] = v.split(':').map(Number); return { h: h || 0, m: m || 0 }; };

function Defaults({ d, onSaved }: { d: Data; onSaved: () => void }) {
  const canEdit = useCanEdit();
  const [list, setList] = useState(d.defaults);
  const [quick, setQuick] = useState((d.defaults.find((r) => r.kind === 'quickWords')?.times ?? []).map(clock).join(', '));
  const [error, setError] = useState<string>();
  useEffect(() => { setList(d.defaults); setQuick((d.defaults.find((r) => r.kind === 'quickWords')?.times ?? []).map(clock).join(', ')); }, [d.defaults]);
  const quickParsed = parseTimes(quick);
  const set = (k: Kind, patch: Partial<Reminder>) => setList(list.map((r) => (r.kind === k ? { ...r, ...patch } : r)));
  const r = (k: Kind) => list.find((x) => x.kind === k)!;
  const changed = JSON.stringify(list) !== JSON.stringify(d.defaults) || (quickParsed?.join() ?? '') !== (d.defaults.find((x) => x.kind === 'quickWords')?.times ?? []).map(clock).join();

  async function save() {
    const times = (quickParsed ?? []).map((t) => { const { h, m } = fromTime(t); return h * 60 + m; });
    const body = list.map((x) => (x.kind === 'quickWords' ? { ...x, times } : x));
    try { await api.put('reminders/defaults', { defaults: body }); setError(undefined); onSaved(); }
    catch (e) { setError(e instanceof Error ? e.message : String(e)); }
  }
  const timeInput = (k: Kind, label: string, end = false) => {
    const x = r(k);
    const v = end ? toTime(x.endHour ?? 7, x.endMinute ?? 0) : toTime(x.hour, x.minute);
    return <input className="input" type="time" aria-label={label} value={v} disabled={!canEdit} style={{ width: 120 }}
      onChange={(e) => { const { h, m } = fromTime(e.target.value); set(k, end ? { endHour: h, endMinute: m } : { hour: h, minute: m }); }} />;
  };
  const toggle = (k: Kind) => (
    <label className="check"><input type="checkbox" checked={r(k).isOn} disabled={!canEdit} onChange={(e) => set(k, { isOn: e.target.checked })} />{NAMES[k]}</label>
  );

  return (
    <section className="card stack">
      <div className="card-head"><h2>Cài đặt mặc định cho người mới</h2><span className="small muted">Người học tự đổi được trong app; ai đã lưu cài đặt riêng thì không bị ảnh hưởng</span></div>
      <div className="row" style={{ flexWrap: 'wrap', gap: 12 }}>
        {toggle('mainStudy')} {timeInput('mainStudy', 'Giờ học chính')}
        <span className="row" style={{ gap: 4 }}>
          {DAYS.map(([n, label]) => {
            const on = r('mainStudy').weekdays.includes(n);
            return <button key={n} type="button" className={`chip ${on ? 'on' : ''}`} aria-pressed={on} disabled={!canEdit}
              onClick={() => set('mainStudy', { weekdays: on ? r('mainStudy').weekdays.filter((w) => w !== n) : [...r('mainStudy').weekdays, n] })}>{label}</button>;
          })}
        </span>
      </div>
      <div className="row" style={{ flexWrap: 'wrap', gap: 12 }}>
        {toggle('dueReview')} {timeInput('dueReview', 'Giờ nhắc ôn thẻ')}
        <label className="row small" style={{ gap: 6 }}>khi có từ
          <input className="input" type="number" min={1} max={100} style={{ width: 80 }} value={r('dueReview').minDueCards ?? 10} disabled={!canEdit}
            onChange={(e) => set('dueReview', { minDueCards: Number(e.target.value) })} /> thẻ</label>
      </div>
      <div className="row" style={{ flexWrap: 'wrap', gap: 12 }}>
        {toggle('quickWords')}
        <input className="input" aria-label="Các giờ luyện từ nhanh" aria-invalid={quickParsed === null} style={{ width: 240 }} value={quick} disabled={!canEdit}
          onChange={(e) => setQuick(e.target.value)} placeholder="08:00, 12:30, 21:30" />
        {quickParsed === null && <span className="small" style={{ color: 'var(--ja-ink)' }}>Giờ dạng HH:mm, ngăn bằng dấu phẩy</span>}
      </div>
      <div className="row" style={{ flexWrap: 'wrap', gap: 12 }}>{toggle('streakGuard')} {timeInput('streakGuard', 'Giờ nhắc giữ chuỗi')}</div>
      <div className="row" style={{ flexWrap: 'wrap', gap: 12 }}>
        {toggle('lockScreenWord')} từ {timeInput('lockScreenWord', 'Bắt đầu từ mới trên màn khoá')}
        <label className="row small" style={{ gap: 6 }}>mỗi
          <input className="input" type="number" min={1} max={6} style={{ width: 70 }} value={r('lockScreenWord').everyHours ?? 2} disabled={!canEdit}
            onChange={(e) => set('lockScreenWord', { everyHours: Number(e.target.value) })} /> giờ</label>
      </div>
      <div className="row" style={{ flexWrap: 'wrap', gap: 12 }}>
        {toggle('quietHours')} {timeInput('quietHours', 'Bắt đầu không làm phiền')} – {timeInput('quietHours', 'Kết thúc không làm phiền', true)}
      </div>
      <ErrorBox message={error} />
      {canEdit && <button className="btn primary" style={{ alignSelf: 'flex-start' }} disabled={!changed || quickParsed === null || (quickParsed?.length ?? 0) === 0} onClick={save}>Lưu cài đặt mặc định</button>}
    </section>
  );
}
