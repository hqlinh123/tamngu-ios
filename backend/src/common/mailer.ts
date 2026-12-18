import { Injectable, Logger } from '@nestjs/common';

/**
 * Gửi email (mã đặt lại mật khẩu). Có MAIL_WEBHOOK_URL thì POST {to, subject, text} tới đó
 * (nối với dịch vụ gửi mail bất kỳ: SendGrid, Mailgun, Amazon SES qua một hàm nhỏ…).
 * Không cấu hình thì chỉ ghi log — dùng khi phát triển.
 */
@Injectable()
export class Mailer {
  private readonly log = new Logger('Mailer');
  /** Thư gửi gần nhất — chỉ dùng trong test */
  last?: { to: string; subject: string; text: string };

  async send(to: string, subject: string, text: string) {
    this.last = { to, subject, text };
    const url = process.env.MAIL_WEBHOOK_URL;
    if (!url) {
      if (process.env.NODE_ENV !== 'test') this.log.warn(`Chưa cấu hình MAIL_WEBHOOK_URL — thư tới ${to}: ${subject}`);
      return;
    }
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...(process.env.MAIL_WEBHOOK_TOKEN ? { Authorization: `Bearer ${process.env.MAIL_WEBHOOK_TOKEN}` } : {}) },
      body: JSON.stringify({ to, subject, text }),
    });
    if (!res.ok) this.log.error(`Gửi thư thất bại (${res.status})`);
  }
}
