import { NextRequest, NextResponse } from 'next/server';
import { SESSION_COOKIE, adminTarget } from '@/lib/session';

/**
 * Chuyển tiếp mọi lời gọi /api/admin/* tới backend /v1/admin/*, gắn token từ cookie httpOnly.
 * Trình duyệt không bao giờ thấy token.
 */
async function forward(req: NextRequest, ctx: { params: Promise<{ path: string[] }> }) {
  const { path } = await ctx.params;
  const token = req.cookies.get(SESSION_COOKIE)?.value;
  if (!token) return NextResponse.json({ message: 'Chưa đăng nhập' }, { status: 401 });
  let target: string;
  try { target = adminTarget(path, req.nextUrl.search); } catch { return NextResponse.json({ message: 'Đường dẫn không hợp lệ' }, { status: 400 }); }

  const headers: Record<string, string> = { Authorization: `Bearer ${token}` };
  const type = req.headers.get('content-type');
  if (type) headers['Content-Type'] = type;
  const hasBody = !['GET', 'HEAD'].includes(req.method);
  let res: Response;
  try {
    res = await fetch(target, { method: req.method, headers, body: hasBody ? await req.arrayBuffer() : undefined, cache: 'no-store' });
  } catch {
    return NextResponse.json({ message: 'Không kết nối được máy chủ' }, { status: 502 });
  }
  const out = new NextResponse(res.status === 204 ? null : await res.arrayBuffer(), { status: res.status });
  for (const h of ['content-type', 'content-disposition']) {
    const v = res.headers.get(h);
    if (v) out.headers.set(h, v);
  }
  if (res.status === 401) out.cookies.set(SESSION_COOKIE, '', { path: '/', maxAge: 0 });
  return out;
}

export { forward as GET, forward as POST, forward as PATCH, forward as PUT, forward as DELETE };
