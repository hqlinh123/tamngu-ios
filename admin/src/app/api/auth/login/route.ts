import { NextRequest, NextResponse } from 'next/server';
import { SESSION_COOKIE, SESSION_MAX_AGE, apiUrl } from '@/lib/session';

export async function POST(req: NextRequest) {
  const body = await req.text();
  let res: Response;
  try {
    res = await fetch(`${apiUrl()}/v1/admin/auth/login`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body });
  } catch {
    return NextResponse.json({ message: 'Không kết nối được máy chủ' }, { status: 502 });
  }
  const data = await res.json().catch(() => ({}));
  if (!res.ok) return NextResponse.json({ message: data.message ?? 'Đăng nhập thất bại' }, { status: res.status });
  const out = NextResponse.json({ admin: data.admin });
  out.cookies.set(SESSION_COOKIE, data.token, {
    httpOnly: true, sameSite: 'lax', secure: process.env.NODE_ENV === 'production', path: '/', maxAge: SESSION_MAX_AGE,
  });
  return out;
}
