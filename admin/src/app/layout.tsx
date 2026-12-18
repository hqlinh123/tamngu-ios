import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = { title: 'Tam Ngữ Admin', robots: { index: false, follow: false } };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return <html lang="vi"><body>{children}</body></html>;
}
