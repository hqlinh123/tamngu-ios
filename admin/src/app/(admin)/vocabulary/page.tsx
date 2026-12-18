'use client';
import { useMemo, useState } from 'react';
import Link from 'next/link';
import { PageHeader, Stat, ErrorBox, Loading, Empty, StatusBadge, LangTag, Pager, Modal, useToast } from '@/components/ui';
import { Icon } from '@/components/icons';
import { WordEditor } from '@/components/word-editor';
import { useCanEdit } from '@/components/admin-context';
import { api, useApi } from '@/lib/api';
import { num } from '@/lib/format';
import type { AiItem, Lang, Page, Unit, Word, WordStats } from '@/lib/types';

const LANGS: Lang[] = ['en', 'ja', 'zh'];

export default function VocabularyPage() {
  const canEdit = useCanEdit();
  const toast = useToast();
  const [q, setQ] = useState('');
  const [unitId, setUnitId] = useState('');
  const [level, setLevel] = useState('');
  const [status, setStatus] = useState('');
  const [missingAudio, setMissingAudio] = useState(false);
  const [page, setPage] = useState(1);
  const [editing, setEditing] = useState<Word | 'new' | null>(null);
  const [importing, setImporting] = useState(false);
  const [selected, setSelected] = useState<string[]>([]);

  const query = useMemo(() => {
    const p = new URLSearchParams({ page: String(page), pageSize: '25' });
    if (q.trim()) p.set('q', q.trim());
    if (unitId) p.set('unitId', unitId);
    if (level) p.set('level', level);
    if (status) p.set('status', status);
    if (missingAudio) p.set('missingAudio', 'true');
    return p.toString();
  }, [q, unitId, level, status, missingAudio, page]);

  const words = useApi<Page<Word>>(`words?${query}`);
  const stats = useApi<WordStats>('words/stats');
  const units = useApi<Unit[]>('units');
  const ai = useApi<AiItem[]>('ai-items?status=PENDING');
  const reset = (fn: () => void) => { fn(); setPage(1); };
  const refresh = () => { void words.reload(); void stats.reload(); };

  async function bulk(statusValue: string) {
    try {
      const r = await api.post<{ updated: number }>('words/bulk-status', { ids: selected, status: statusValue });
      toast.show(`Đã cập nhật ${r.updated} từ`); setSelected([]); refresh();
    } catch (e) { toast.show(e instanceof Error ? e.message : String(e)); }
  }

  const exportHref = `/api/admin/words/export.csv?${new URLSearchParams(Object.entries({ unitId, level, status, q }).filter(([, v]) => v)).toString()}`;

  return (
    <>
      <PageHeader title="Từ vựng" subtitle="Một mục = một nghĩa tiếng Việt, kèm Anh · Nhật · Trung và audio">
        <label className="search"><span><Icon name="search" size={16} /></span>
          <input className="input" type="search" aria-label="Tìm từ" placeholder="Tìm từ…" value={q} onChange={(e) => reset(() => setQ(e.target.value))} />
        </label>
        <a className="btn" href={exportHref}><Icon name="download" size={16} />Xuất CSV</a>
        {canEdit && <button className="btn" onClick={() => setImporting(true)}><Icon name="upload" size={16} />Nhập CSV</button>}
        {canEdit && <button className="btn primary" onClick={() => setEditing('new')}><Icon name="plus" size={16} />Thêm từ</button>}
      </PageHeader>

      <div className="stats">
        <Stat label="Tổng số mục từ" value={stats.data ? num(stats.data.total) : '…'} />
        <Stat label="Thiếu audio" value={stats.data ? num(stats.data.missingAudio) : '…'} color="var(--warn-ink)" />
        <Stat label="AI tạo · chờ duyệt" value={stats.data ? num(stats.data.pendingAi) : '…'} color="var(--en-ink)" />
        <Stat label="Cập nhật hôm nay" value={stats.data ? num(stats.data.updatedToday) : '…'} />
      </div>

      <div className="row" role="group" aria-label="Bộ lọc">
        <select className={`chip ${unitId ? 'on' : ''}`} aria-label="Bộ từ" value={unitId} onChange={(e) => reset(() => setUnitId(e.target.value))}>
          <option value="">Mọi bộ từ</option>{units.data?.map((u) => <option key={u.id} value={u.id}>Bộ: {u.title}</option>)}
        </select>
        <select className={`chip ${level ? 'on' : ''}`} aria-label="Cấp độ" value={level} onChange={(e) => reset(() => setLevel(e.target.value))}>
          <option value="">Mọi cấp độ</option>{['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].map((l) => <option key={l}>{l}</option>)}
        </select>
        <select className={`chip ${status ? 'on' : ''}`} aria-label="Trạng thái" value={status} onChange={(e) => reset(() => setStatus(e.target.value))}>
          <option value="">Mọi trạng thái</option><option value="DRAFT">Bản nháp</option><option value="PENDING_REVIEW">Chờ duyệt</option>
          <option value="APPROVED">Đã duyệt</option><option value="ARCHIVED">Lưu trữ</option>
        </select>
        <button className={`chip ${missingAudio ? 'on' : ''}`} aria-pressed={missingAudio} onClick={() => reset(() => setMissingAudio(!missingAudio))}>Thiếu audio</button>
        {selected.length > 0 && canEdit && <>
          <span className="spacer" />
          <span className="small muted">Đã chọn {selected.length}</span>
          <button className="btn sm ok" onClick={() => bulk('APPROVED')}>Duyệt</button>
          <button className="btn sm" onClick={() => bulk('DRAFT')}>Chuyển nháp</button>
          <button className="btn sm" onClick={() => bulk('ARCHIVED')}>Lưu trữ</button>
        </>}
      </div>

      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 20, alignItems: 'flex-start' }}>
        <div style={{ flex: '999 1 560px', minWidth: 0 }} className="stack">
          <ErrorBox message={words.error} />
          <div className="table-wrap">
            <table className="t">
              <thead><tr>
                {canEdit && <th style={{ width: 36 }}><input type="checkbox" aria-label="Chọn tất cả"
                  checked={!!words.data?.items.length && words.data.items.every((w) => selected.includes(w.id))}
                  onChange={(e) => setSelected(e.target.checked ? words.data?.items.map((w) => w.id) ?? [] : [])} /></th>}
                <th>Tiếng Việt</th><th>Anh</th><th>Nhật</th><th>Trung</th><th>Audio</th><th>Cấp</th><th>Trạng thái</th>
              </tr></thead>
              <tbody>
                {words.loading && !words.data && <tr><td colSpan={8}><Loading /></td></tr>}
                {words.data?.items.map((w) => (
                  <tr key={w.id} className="click" onClick={() => setEditing(w)}>
                    {canEdit && <td onClick={(e) => e.stopPropagation()}>
                      <input type="checkbox" aria-label={`Chọn ${w.vietnamese}`} checked={selected.includes(w.id)}
                        onChange={(e) => setSelected((s) => e.target.checked ? [...s, w.id] : s.filter((x) => x !== w.id))} />
                    </td>}
                    <td><b>{w.vietnamese}</b><div className="tiny muted">{w.unit?.title ?? 'Chưa xếp bộ'}{w.source === 'ai' && ' · AI'}</div></td>
                    <td>{w.english}</td>
                    <td className="jp">{w.japanese}{w.kana && w.kana !== w.japanese && <span className="muted"> · {w.kana}</span>}</td>
                    <td className="zh">{w.chinese}{w.pinyin && <span className="muted" style={{ fontFamily: 'inherit' }}> · {w.pinyin}</span>}</td>
                    <td>{LANGS.map((l) => <LangTag key={l} lang={l} off={w.missingAudio.includes(l)} />)}</td>
                    <td>{w.level}</td>
                    <td><StatusBadge status={w.status} missingAudio={w.missingAudio.length > 0} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
            {words.data && words.data.items.length === 0 && <Empty>Không có từ nào khớp bộ lọc</Empty>}
          </div>
          {words.data && <Pager page={words.data.page} pageSize={words.data.pageSize} total={words.data.total} onPage={setPage} />}
        </div>

        <aside className="card" style={{ flex: '1 1 300px' }} aria-label="Nội dung AI chờ duyệt">
          <div className="card-head"><h2>Nội dung AI chờ duyệt</h2><span className="badge blue">{ai.data?.length ?? 0} mục</span></div>
          {ai.data?.length === 0 && <p className="muted small">Không có mục nào chờ duyệt.</p>}
          <div className="stack">
            {ai.data?.slice(0, 4).map((i) => (
              <div key={i.id} style={{ borderTop: '1px solid var(--line2)', paddingTop: 12 }}>
                <b>{i.title}</b><div className="small muted">{i.summary}</div>
              </div>
            ))}
            {!!ai.data?.length && <Link href="/ai" className="btn sm" style={{ alignSelf: 'flex-start' }}>Mở hàng chờ duyệt</Link>}
          </div>
        </aside>
      </div>

      {editing && (
        <WordEditor word={editing === 'new' ? undefined : editing} units={units.data ?? []} onClose={() => setEditing(null)}
          onSaved={(w) => { setEditing(null); toast.show(`Đã lưu "${w.vietnamese}"`); refresh(); }} />
      )}
      {importing && <ImportCsv onClose={() => setImporting(false)} onDone={(m) => { setImporting(false); toast.show(m); refresh(); }} />}
      {toast.node}
    </>
  );
}

interface ImportResult { created: number; updated: number; errors: { line: number; message: string }[]; dryRun: boolean }

function ImportCsv({ onClose, onDone }: { onClose: () => void; onDone: (msg: string) => void }) {
  const [csv, setCsv] = useState('');
  const [preview, setPreview] = useState<ImportResult>();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string>();

  async function run(dryRun: boolean) {
    setBusy(true); setError(undefined);
    try {
      const r = await api.post<ImportResult>('words/import', { csv, dryRun });
      if (dryRun) setPreview(r);
      else onDone(`Đã thêm ${r.created}, cập nhật ${r.updated} từ${r.errors.length ? `, ${r.errors.length} dòng lỗi` : ''}`);
    } catch (e) { setError(e instanceof Error ? e.message : String(e)); } finally { setBusy(false); }
  }

  return (
    <Modal title="Nhập từ vựng từ CSV" onClose={onClose} footer={<>
      <button className="btn" onClick={onClose}>Huỷ</button>
      <button className="btn" disabled={!csv || busy} onClick={() => run(true)}>Kiểm tra</button>
      <button className="btn primary" disabled={!preview || busy || preview.created + preview.updated === 0} onClick={() => run(false)}>Nhập</button>
    </>}>
      <p className="small muted" style={{ margin: 0 }}>
        Cột bắt buộc: <code>vietnamese, english, japanese, chinese</code>. Cột thêm: <code>id, ipa, kana, romaji, pinyin, hanViet, level, unitId, status,
        en_sentence, ja_sentence, ja_reading, ja_tokens, zh_sentence, zh_reading, zh_tokens</code> (mảnh câu ngăn bằng |).
        Từ có mã trùng sẽ được cập nhật. Mẹo: bấm “Xuất CSV” để lấy file mẫu đúng định dạng.
      </p>
      <label className="btn sm" style={{ alignSelf: 'flex-start' }}><Icon name="upload" size={15} />Chọn file .csv
        <input type="file" accept=".csv,text/csv" hidden onChange={async (e) => { const f = e.target.files?.[0]; if (f) { setCsv(await f.text()); setPreview(undefined); } }} />
      </label>
      <textarea className="input" rows={6} placeholder="…hoặc dán nội dung CSV vào đây" value={csv} onChange={(e) => { setCsv(e.target.value); setPreview(undefined); }} />
      {preview && (
        <div className={`alert ${preview.errors.length ? 'error' : 'ok'}`}>
          Sẽ thêm {preview.created} và cập nhật {preview.updated} từ.
          {preview.errors.length > 0 && <ul style={{ margin: '6px 0 0', paddingLeft: 18 }}>{preview.errors.slice(0, 10).map((e) => <li key={e.line}>Dòng {e.line}: {e.message}</li>)}</ul>}
        </div>
      )}
      <ErrorBox message={error} />
    </Modal>
  );
}
