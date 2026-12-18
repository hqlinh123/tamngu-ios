/** Tên cookie giữ phiên đăng nhập quản trị (httpOnly — JavaScript trên trang không đọc được) */
export const SESSION_COOKIE = 'tn_admin';
export const SESSION_MAX_AGE = 12 * 60 * 60;

export function apiUrl() {
  return (process.env.API_URL ?? 'http://localhost:4000').replace(/\/$/, '');
}

/** Ghép URL backend cho một đường dẫn quản trị; chặn ".." để không thoát khỏi /v1/admin */
export function adminTarget(path: string[], search: string) {
  if (path.some((p) => p === '..' || p === '.' || p.includes('/'))) throw new Error('Đường dẫn không hợp lệ');
  return `${apiUrl()}/v1/admin/${path.map(encodeURIComponent).join('/')}${search}`;
}
