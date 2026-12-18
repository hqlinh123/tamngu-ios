import { INestApplication } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import { createHmac, generateKeyPairSync, sign as cryptoSign, X509Certificate } from 'crypto';
import { execSync } from 'child_process';
import { mkdtempSync, readFileSync, writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
import request from 'supertest';
import { createAdmin, createApp, resetDb, seed, tokenFor } from './helpers';
import { Mailer } from '../src/common/mailer';
import { ClaudeClient } from '../src/ai/claude';
import { vnpaySignData, momoCreateSignature } from '../src/payments/gateways';
import { vnDayKey } from '../src/common/vn-time';

/** Tạo chuỗi chứng chỉ giả (gốc → trung gian → lá) bằng openssl để thử xác thực App Store */
function makeChain(dir: string, prefix: string) {
  const run = (cmd: string) => execSync(cmd, { cwd: dir, stdio: 'pipe' });
  run(`openssl ecparam -name prime256v1 -genkey -noout -out ${prefix}root.key`);
  run(`openssl req -x509 -new -key ${prefix}root.key -subj "/CN=${prefix}Root" -days 30 -out ${prefix}root.pem -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign"`);
  writeFileSync(join(dir, 'ca.ext'), 'basicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign\n');
  writeFileSync(join(dir, 'leaf.ext'), 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\n');
  run(`openssl ecparam -name prime256v1 -genkey -noout -out ${prefix}int.key`);
  run(`openssl req -new -key ${prefix}int.key -subj "/CN=${prefix}Intermediate" -out ${prefix}int.csr`);
  run(`openssl x509 -req -in ${prefix}int.csr -CA ${prefix}root.pem -CAkey ${prefix}root.key -CAcreateserial -days 30 -extfile ca.ext -out ${prefix}int.pem`);
  run(`openssl ecparam -name prime256v1 -genkey -noout -out ${prefix}leaf.key`);
  run(`openssl req -new -key ${prefix}leaf.key -subj "/CN=${prefix}Leaf" -out ${prefix}leaf.csr`);
  run(`openssl x509 -req -in ${prefix}leaf.csr -CA ${prefix}int.pem -CAkey ${prefix}int.key -CAcreateserial -days 30 -extfile leaf.ext -out ${prefix}leaf.pem`);
  const der = (f: string) => new X509Certificate(readFileSync(join(dir, f))).raw.toString('base64');
  return { x5c: [der(`${prefix}leaf.pem`), der(`${prefix}int.pem`), der(`${prefix}root.pem`)], leafKey: readFileSync(join(dir, `${prefix}leaf.key`)), rootPath: join(dir, `${prefix}root.pem`) };
}

function jws(x5c: string[], key: Buffer, payload: object) {
  const enc = (o: object) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const head = `${enc({ alg: 'ES256', x5c })}.${enc(payload)}`;
  const sig = cryptoSign('sha256', Buffer.from(head), { key, dsaEncoding: 'ieee-p1363' });
  return `${head}.${sig.toString('base64url')}`;
}

describe('API cho app (người học)', () => {
  let app: INestApplication;
  const prisma = new PrismaClient();
  const http = () => request(app.getHttpServer());
  const as = (token: string) => ({
    get: (url: string) => http().get(url).set('Authorization', `Bearer ${token}`),
    post: (url: string) => http().post(url).set('Authorization', `Bearer ${token}`),
    patch: (url: string) => http().patch(url).set('Authorization', `Bearer ${token}`),
    put: (url: string) => http().put(url).set('Authorization', `Bearer ${token}`),
    delete: (url: string) => http().delete(url).set('Authorization', `Bearer ${token}`),
  });
  let linh: string, an: string, adminToken: string;
  const future = vnDayKey(new Date(Date.now() + 3 * 86400_000));

  beforeAll(async () => {
    await resetDb(prisma);
    await seed(prisma);
    await createAdmin(prisma, 'owner@tamngu.vn', 'OWNER');
    await prisma.tutor.create({
      data: { id: 'minh-anh', name: 'Minh Anh', initial: 'A', language: 'en', headline: 'IELTS 8.0', tags: ['IELTS'], priceVnd: 250000,
        availability: Object.fromEntries(['1', '2', '3', '4', '5', '6', '7'].map((d) => [d, ['19:00', '20:00']])) },
    });
    await prisma.tutor.create({ data: { id: 'nghi', name: 'Nghỉ', initial: 'N', language: 'ja', headline: '-', tags: [], priceVnd: 1, active: false } });
    app = await createApp();
    adminToken = await tokenFor(app, 'owner@tamngu.vn');
  });

  afterAll(async () => { await app.close(); await prisma.$disconnect(); });

  describe('Tài khoản', () => {
    it('đăng ký trả token và hồ sơ', async () => {
      const r = await http().post('/v1/auth/sign-up').send({ name: 'Linh', email: ' Linh@Example.com ', password: 'matkhau123', dailyGoalMinutes: 30, languages: ['en', 'ja'] }).expect(201);
      expect(r.body.user).toMatchObject({ name: 'Linh', email: 'linh@example.com', isPremium: false, dailyGoalMinutes: 30, languages: ['en', 'ja'] });
      expect(r.body.user.referralCode).toBeTruthy();
      linh = r.body.accessToken;
      an = (await http().post('/v1/auth/sign-up').send({ name: 'An', email: 'an@example.com', password: 'matkhau456' }).expect(201)).body.accessToken;
    });
    it('không cho đăng ký trùng email', () => http().post('/v1/auth/sign-up').send({ name: 'X', email: 'linh@example.com', password: 'matkhau123' }).expect(409));
    it('mật khẩu ngắn bị từ chối', () => http().post('/v1/auth/sign-up').send({ name: 'X', email: 'x@example.com', password: '123' }).expect(400));
    it('đăng nhập sai mật khẩu', () => http().post('/v1/auth/sign-in').send({ email: 'linh@example.com', password: 'sai-roi' }).expect(401));
    it('đăng nhập đúng', async () => {
      const r = await http().post('/v1/auth/sign-in').send({ email: 'LINH@example.com', password: 'matkhau123' }).expect(200);
      expect(r.body.accessToken).toBeTruthy();
    });
    it('GET/PATCH /me', async () => {
      await as(linh).get('/v1/me').expect(200).expect((r) => expect(r.body.email).toBe('linh@example.com'));
      const r = await as(linh).patch('/v1/me').send({ name: 'Hoàng Linh', dailyGoalMinutes: 20 }).expect(200);
      expect(r.body.name).toBe('Hoàng Linh');
      await as(linh).patch('/v1/me').send({ plan: 'PREMIUM' }).expect(400);
    });
    it('token người học không dùng được cho API quản trị và ngược lại', async () => {
      await as(linh).get('/v1/admin/words').expect(401);
      await as(adminToken).get('/v1/me').expect(401);
      await http().get('/v1/me').expect(401);
    });
    it('đặt lại mật khẩu bằng mã gửi qua email, đăng xuất phiên cũ', async () => {
      const mailer = app.get(Mailer);
      mailer.last = undefined;
      await http().post('/v1/auth/reset-code').send({ email: 'khong-co@example.com' }).expect(204);
      expect(mailer.last).toBeUndefined();
      const temp = (await http().post('/v1/auth/sign-up').send({ name: 'Tạm', email: 'tam@example.com', password: 'matkhau789' }).expect(201)).body.accessToken;
      await http().post('/v1/auth/reset-code').send({ email: 'tam@example.com' }).expect(204);
      const code = /(\d{6})/.exec(mailer.last!.text)![1];
      const wrong = code === '000000' ? '111111' : '000000';
      await http().post('/v1/auth/reset-password').send({ email: 'tam@example.com', code: wrong, newPassword: 'moi12345678' }).expect(400);
      await http().post('/v1/auth/reset-password').send({ email: 'tam@example.com', code, newPassword: 'moi12345678' }).expect(204);
      await http().post('/v1/auth/reset-password').send({ email: 'tam@example.com', code, newPassword: 'lai12345678' }).expect(400);
      await as(temp).get('/v1/me').expect(401);
      await http().post('/v1/auth/sign-in').send({ email: 'tam@example.com', password: 'moi12345678' }).expect(200);
    });
    it('tài khoản bị khoá không gọi được API', async () => {
      const t = (await http().post('/v1/auth/sign-up').send({ name: 'Khoá', email: 'khoa@example.com', password: 'matkhau123' }).expect(201)).body.accessToken;
      await prisma.appUser.update({ where: { email: 'khoa@example.com' }, data: { blocked: true } });
      await as(t).get('/v1/me').expect(403);
      await http().post('/v1/auth/sign-in').send({ email: 'khoa@example.com', password: 'matkhau123' }).expect(403);
    });
  });

  describe('Đồng bộ tiến độ', () => {
    const today = vnDayKey();
    const progress = (xp: number) => ({
      totalXP: xp, dailyGoalMinutes: 25, languages: ['en', 'zh'],
      activity: { [today]: { minutes: 12, xp, lessons: 2 }, [vnDayKey(new Date(Date.now() - 86400_000))]: { minutes: 5, xp: 0, lessons: 0 } },
      cards: { hello: { interval: 30 * 86400, reps: 4 }, thanks: { interval: 86400, reps: 1 } },
      completedLessons: ['en.greetings.1'],
    });
    it('lưu theo phiên bản, tính chuỗi ngày và XP tuần', async () => {
      const empty = await as(linh).get('/v1/me/progress').expect(200);
      expect(empty.body).toEqual({ version: 0, progress: null });
      const r = await as(linh).put('/v1/me/progress').send({ baseVersion: 0, progress: progress(120) }).expect(200);
      expect(r.body.version).toBe(1);
      expect(r.body.user).toMatchObject({ totalXp: 120, streakDays: 2, masteredWords: 1, dailyGoalMinutes: 25, languages: ['en', 'zh'] });
      const back = await as(linh).get('/v1/me/progress').expect(200);
      expect(back.body.progress.completedLessons).toEqual(['en.greetings.1']);
    });
    it('máy khác gửi bản cũ → 409 kèm phiên bản hiện tại', async () => {
      const r = await as(linh).put('/v1/me/progress').send({ baseVersion: 0, progress: progress(5) }).expect(409);
      expect(r.body.version).toBe(1);
    });
    it('bảng xếp hạng tuần', async () => {
      await as(an).put('/v1/me/progress').send({ baseVersion: 0, progress: progress(300) }).expect(200);
      const r = await as(linh).get('/v1/leaderboard').expect(200);
      expect(r.body.entries.slice(0, 2)).toEqual([
        { rank: 1, name: 'An', xp: 300, isMe: false },
        { rank: 2, name: 'Hoàng Linh', xp: 120, isMe: true },
      ]);
    });
  });

  describe('Giáo viên và đặt lịch', () => {
    afterEach(() => { delete process.env.PAYMENT_SANDBOX; delete process.env.VNPAY_TMN_CODE; delete process.env.VNPAY_SECRET; });

    it('chỉ liệt kê giáo viên đang nhận lịch', async () => {
      const r = await http().get('/v1/tutors').expect(200);
      expect(r.body.map((t: { id: string }) => t.id)).toEqual(['minh-anh']);
      await http().get('/v1/tutors?language=ja').expect(200).expect((x) => expect(x.body).toEqual([]));
      await http().get('/v1/tutors/nghi').expect(404);
    });
    it('giờ trống theo lịch rảnh; giờ đã qua không đặt được', async () => {
      const r = await http().get(`/v1/tutors/minh-anh/slots?day=${future}`).expect(200);
      expect(r.body).toEqual([{ time: '19:00', available: true }, { time: '20:00', available: true }]);
      const past = await http().get(`/v1/tutors/minh-anh/slots?day=${vnDayKey(new Date(Date.now() - 2 * 86400_000))}`).expect(200);
      expect(past.body.every((s: { available: boolean }) => !s.available)).toBe(true);
    });
    it('chưa bật cổng thanh toán → 503 và nhả giờ', async () => {
      await as(linh).post('/v1/bookings').send({ tutorId: 'minh-anh', day: future, time: '19:00', method: 'momo' }).expect(503);
      const r = await http().get(`/v1/tutors/minh-anh/slots?day=${future}`).expect(200);
      expect(r.body[0].available).toBe(true);
    });
    it('chế độ thử: đặt xong là đã thanh toán, giờ đó hết trống', async () => {
      process.env.PAYMENT_SANDBOX = '1';
      const r = await as(linh).post('/v1/bookings').send({ tutorId: 'minh-anh', day: future, time: '19:00', method: 'momo' }).expect(201);
      expect(r.body.paymentUrl).toContain('tamngu://payment-result');
      await as(linh).get(`/v1/bookings/${r.body.bookingId}`).expect(200).expect((x) => expect(x.body.status).toBe('PAID'));
      await as(an).get(`/v1/bookings/${r.body.bookingId}`).expect(404);
      await as(an).post('/v1/bookings').send({ tutorId: 'minh-anh', day: future, time: '19:00', method: 'momo' }).expect(409);
      const pay = await as(linh).get('/v1/me/payments').expect(200);
      expect(pay.body[0]).toMatchObject({ provider: 'momo', amount: 250000, status: 'PAID' });
      const mine = await as(linh).get('/v1/me/bookings').expect(200);
      expect(mine.body[0].tutor.name).toBe('Minh Anh');
    });
    it('VNPay: URL có chữ ký, IPN đúng chữ ký mới ghi nhận, chạy lại không ghi trùng', async () => {
      process.env.VNPAY_TMN_CODE = 'TAMNGU01'; process.env.VNPAY_SECRET = 'SECRETVNPAY';
      const r = await as(an).post('/v1/bookings').send({ tutorId: 'minh-anh', day: future, time: '20:00', method: 'vnpay' }).expect(201);
      const url = new URL(r.body.paymentUrl);
      expect(url.searchParams.get('vnp_BankCode')).toBe('VNPAYQR');
      expect(url.searchParams.get('vnp_Amount')).toBe('25000000');
      const ref = url.searchParams.get('vnp_TxnRef')!;
      const params: Record<string, string> = { vnp_TmnCode: 'TAMNGU01', vnp_Amount: '25000000', vnp_TxnRef: ref, vnp_ResponseCode: '00', vnp_TransactionStatus: '00', vnp_TransactionNo: '14000001', vnp_OrderInfo: 'Tam Ngu hoc 1-1' };
      const hash = createHmac('sha512', 'SECRETVNPAY').update(vnpaySignData(params)).digest('hex');
      await http().get('/v1/payments/vnpay/ipn').query({ ...params, vnp_SecureHash: 'abc' }).expect(200).expect((x) => expect(x.body.RspCode).toBe('97'));
      await http().get('/v1/payments/vnpay/ipn').query({ ...params, vnp_Amount: '100', vnp_SecureHash: hash }).expect(200).expect((x) => expect(x.body.RspCode).toBe('97'));
      await http().get('/v1/payments/vnpay/ipn').query({ ...params, vnp_SecureHash: hash }).expect(200).expect((x) => expect(x.body.RspCode).toBe('00'));
      await http().get('/v1/payments/vnpay/ipn').query({ ...params, vnp_SecureHash: hash }).expect(200).expect((x) => expect(x.body.RspCode).toBe('02'));
      await as(an).get(`/v1/bookings/${r.body.bookingId}`).expect(200).expect((x) => expect(x.body.status).toBe('PAID'));
      expect(await prisma.payment.count({ where: { externalRef: 'vnpay:14000001' } })).toBe(1);
    });
    it('MoMo IPN sai chữ ký bị từ chối; trang quay về mở lại app', async () => {
      process.env.MOMO_PARTNER_CODE = 'MOMO'; process.env.MOMO_ACCESS_KEY = 'ak'; process.env.MOMO_SECRET_KEY = 'sk';
      await http().post('/v1/payments/momo/ipn').send({ partnerCode: 'MOMO', orderId: 'x', requestId: 'x', amount: 1, orderInfo: '', orderType: 'momo_wallet', transId: 1, resultCode: 0, message: '', payType: 'qr', responseTime: 1, extraData: '', signature: 'sai' }).expect(400);
      delete process.env.MOMO_PARTNER_CODE; delete process.env.MOMO_ACCESS_KEY; delete process.env.MOMO_SECRET_KEY;
      const sig = momoCreateSignature({ partnerCode: 'P', accessKey: 'A', secretKey: 'S', endpoint: '' }, { amount: 1, extraData: '', ipnUrl: 'i', orderId: 'o', orderInfo: 'n', redirectUrl: 'r', requestId: 'q', requestType: 'captureWallet' });
      expect(sig).toBe(createHmac('sha256', 'S').update('accessKey=A&amount=1&extraData=&ipnUrl=i&orderId=o&orderInfo=n&partnerCode=P&redirectUrl=r&requestId=q&requestType=captureWallet').digest('hex'));
      await http().get('/v1/payments/return?booking=abc123defg456').expect(302).expect('Location', 'tamngu://payment-result?booking=abc123defg456');
    });
    it('trang quản trị thấy lịch học và giao dịch mới', async () => {
      const r = await as(adminToken).get('/v1/admin/bookings').expect(200);
      expect(r.body.filter((b: { status: string }) => b.status === 'PAID')).toHaveLength(2);
      await as(adminToken).patch('/v1/admin/tutors/minh-anh').send({ availability: { 8: ['19:00'] } }).expect(400);
      await as(adminToken).patch('/v1/admin/tutors/minh-anh').send({ availability: { 1: ['07:30'] }, sessionMinutes: 45 }).expect(200);
    });
  });

  describe('Mua Premium qua App Store', () => {
    let chain: ReturnType<typeof makeChain>, fake: ReturnType<typeof makeChain>;
    const tx = (over: object = {}) => ({
      transactionId: '2000000001', originalTransactionId: '2000000001', bundleId: 'vn.tamngu.TamNgu', productId: 'vn.tamngu.premium.yearly',
      purchaseDate: Date.now(), expiresDate: Date.now() + 365 * 86400_000, type: 'Auto-Renewable Subscription', environment: 'Production',
      price: 899000000, currency: 'VND', ...over,
    });
    beforeAll(() => {
      const dir = mkdtempSync(join(tmpdir(), 'apple-'));
      chain = makeChain(dir, 'a'); fake = makeChain(dir, 'b');
      process.env.APPLE_ROOT_CA_PATH = chain.rootPath;
    });
    it('giao dịch hợp lệ → Premium, ghi doanh thu đúng một lần', async () => {
      const r = await as(linh).post('/v1/me/purchases/apple').send({ signedTransaction: jws(chain.x5c, chain.leafKey, tx()) }).expect(200);
      expect(r.body.isPremium).toBe(true);
      expect(r.body.premiumProductId).toBe('vn.tamngu.premium.yearly');
      await as(linh).post('/v1/me/purchases/apple').send({ signedTransaction: jws(chain.x5c, chain.leafKey, tx()) }).expect(200);
      const pays = await prisma.payment.findMany({ where: { provider: 'appstore' } });
      expect(pays).toHaveLength(1);
      expect(pays[0].amount).toBe(899000);
    });
    it('giao dịch của người khác không gắn được sang tài khoản này', () =>
      as(an).post('/v1/me/purchases/apple').send({ signedTransaction: jws(chain.x5c, chain.leafKey, tx()) }).expect(400));
    it('từ chối chứng chỉ giả, sai ứng dụng, giao dịch thử, đã hoàn tiền, chữ ký bị sửa', async () => {
      await as(an).post('/v1/me/purchases/apple').send({ signedTransaction: jws(fake.x5c, fake.leafKey, tx({ transactionId: '9' })) }).expect(400);
      await as(an).post('/v1/me/purchases/apple').send({ signedTransaction: jws(chain.x5c, chain.leafKey, tx({ transactionId: '10', bundleId: 'com.other' })) }).expect(400);
      await as(an).post('/v1/me/purchases/apple').send({ signedTransaction: jws(chain.x5c, chain.leafKey, tx({ transactionId: '11', environment: 'Sandbox' })) }).expect(400);
      await as(an).post('/v1/me/purchases/apple').send({ signedTransaction: jws(chain.x5c, chain.leafKey, tx({ transactionId: '12', revocationDate: Date.now() })) }).expect(400);
      await as(an).post('/v1/me/purchases/apple').send({ signedTransaction: jws(chain.x5c, chain.leafKey, tx({ transactionId: '13', productId: 'khac' })) }).expect(400);
      const good = jws(chain.x5c, chain.leafKey, tx({ transactionId: '14' }));
      const [h, , s] = good.split('.');
      const tampered = `${h}.${Buffer.from(JSON.stringify(tx({ transactionId: '14', productId: 'vn.tamngu.premium.family' }))).toString('base64url')}.${s}`;
      await as(an).post('/v1/me/purchases/apple').send({ signedTransaction: tampered }).expect(400);
      await as(an).get('/v1/me').expect(200).expect((r) => expect(r.body.isPremium).toBe(false));
    });
  });

  describe('AI', () => {
    let calls = 0;
    let fail = false;
    beforeAll(async () => {
      process.env.ANTHROPIC_API_KEY = 'test-key';
      await as(adminToken).put('/v1/admin/settings/aiFreeTurnsPerDay').send({ value: 2 }).expect(200);
      const claude = app.get(ClaudeClient);
      claude.fetcher = (async (_url: string, init: RequestInit) => {
        calls++;
        const body = JSON.parse(String(init.body));
        expect((init.headers as Record<string, string>)['x-api-key']).toBe('test-key');
        expect(body.system).toBeTruthy();
        if (fail) return new Response('overloaded', { status: 529 });
        return new Response(JSON.stringify({ content: [{ type: 'text', text: '```json\n{"correction":"Nên nói \\"I would like\\".","reply":"Sure! Hot or iced?","translation":"Được! Nóng hay đá?"}\n```' }] }), { status: 200 });
      }) as unknown as typeof fetch;
    });
    afterAll(() => { delete process.env.ANTHROPIC_API_KEY; });

    it('trả lời roleplay kèm sửa lỗi, trừ lượt miễn phí', async () => {
      await as(an).get('/v1/ai/quota').expect(200).expect((r) => expect(r.body).toEqual({ remaining: 2, enabled: true }));
      const r = await as(an).post('/v1/ai/roleplay').send({ language: 'en', scenario: 'Gọi cà phê', history: [{ role: 'assistant', text: 'Hi!' }, { role: 'user', text: 'I want coffee' }] }).expect(200);
      expect(r.body.messages).toEqual([
        { role: 'correction', text: 'Nên nói "I would like".' },
        { role: 'assistant', text: 'Sure! Hot or iced?', translation: 'Được! Nóng hay đá?' },
      ]);
      expect(r.body.remaining).toBe(1);
    });
    it('AI lỗi thì hoàn lượt', async () => {
      fail = true;
      await as(an).post('/v1/ai/tutor').send({ question: 'Khi nào dùng "a" và "the"?' }).expect(503);
      fail = false;
      await as(an).get('/v1/ai/quota').expect(200).expect((r) => expect(r.body.remaining).toBe(1));
    });
    it('hết lượt → 402; Premium không giới hạn', async () => {
      await as(an).post('/v1/ai/tutor').send({ question: 'Câu 1' }).expect(200);
      const before = calls;
      const r = await as(an).post('/v1/ai/tutor').send({ question: 'Câu 2' }).expect(402);
      expect(r.body.code).toBe('AI_QUOTA');
      expect(calls).toBe(before);
      await as(linh).get('/v1/ai/quota').expect(200).expect((x) => expect(x.body.remaining).toBeNull());
      await as(linh).post('/v1/ai/tutor').send({ question: 'Câu 3' }).expect(200);
    });
  });

  describe('Xoá tài khoản', () => {
    it('cần đúng mật khẩu, xoá xong không đăng nhập được', async () => {
      await as(an).delete('/v1/me').send({ password: 'sai' }).expect(401);
      await as(an).delete('/v1/me').send({ password: 'matkhau456' }).expect(204);
      await http().post('/v1/auth/sign-in').send({ email: 'an@example.com', password: 'matkhau456' }).expect(401);
    });
  });
});

describe('Cặp bẫy Nhật – Trung (CMS → bản xuất bản)', () => {
  let app: INestApplication;
  const prisma = new PrismaClient();
  let owner: string;
  beforeAll(async () => {
    await resetDb(prisma);
    await seed(prisma);
    await createAdmin(prisma, 'owner@tamngu.vn', 'OWNER');
    app = await createApp();
    owner = await tokenFor(app, 'owner@tamngu.vn');
  });
  afterAll(async () => { await app.close(); await prisma.$disconnect(); });

  it('quản lý cặp bẫy và chỉ cặp đã duyệt mới vào bản xuất bản', async () => {
    const http = () => request(app.getHttpServer());
    const list = await http().get('/v1/admin/traps').set('Authorization', `Bearer ${owner}`).expect(200);
    expect(list.body.length).toBeGreaterThanOrEqual(6);
    await http().post('/v1/admin/traps').set('Authorization', `Bearer ${owner}`)
      .send({ id: 'nhap', japanese: '大丈夫', japaneseReading: 'だいじょうぶ', japaneseMeaning: 'không sao', chinese: '大丈夫', chineseReading: 'dàzhàngfu', chineseMeaning: 'đấng nam nhi' }).expect(201);
    await http().post('/v1/admin/traps').set('Authorization', `Bearer ${owner}`).send({ id: 'Sai Ma', japanese: 'x' }).expect(400);
    await http().post('/v1/admin/releases').set('Authorization', `Bearer ${owner}`).send({ note: 'có cặp bẫy' }).expect(201);
    const content = await http().get('/v1/content/latest').expect(200);
    const ids = content.body.traps.map((t: { id: string }) => t.id);
    expect(ids).toContain('tegami');
    expect(ids).not.toContain('nhap'); // bản nháp chưa lên app
  });
});

describe('Gói Premium (CMS → app)', () => {
  let app: INestApplication;
  const prisma = new PrismaClient();
  let owner: string, viewer: string;
  const http = () => request(app.getHttpServer());
  beforeAll(async () => {
    await resetDb(prisma);
    await seed(prisma);
    await createAdmin(prisma, 'owner@tamngu.vn', 'OWNER');
    await createAdmin(prisma, 'viewer@tamngu.vn', 'VIEWER');
    app = await createApp();
    owner = await tokenFor(app, 'owner@tamngu.vn');
    viewer = await tokenFor(app, 'viewer@tamngu.vn');
  });
  afterAll(async () => { await app.close(); await prisma.$disconnect(); });

  it('app nhận gói đang bán theo thứ tự và quyền lợi', async () => {
    const r = await http().get('/v1/plans').expect(200);
    expect(r.body.plans.map((p: { id: string }) => p.id)).toEqual(['vn.tamngu.premium.yearly', 'vn.tamngu.premium.monthly', 'vn.tamngu.premium.family']);
    expect(r.body.plans[0]).toMatchObject({ title: 'Theo năm', badge: 'Tiết kiệm nhất', periodMonths: 12, trialDays: 7 });
    expect(r.body.benefits.length).toBeGreaterThan(0);
    const c = await http().get('/v1/config').expect(200);
    expect(c.body.premiumProducts[0]).toBe('vn.tamngu.premium.yearly');
  });

  it('CMS sửa, sắp xếp, ngừng bán gói và sửa quyền lợi', async () => {
    const auth = (t: string) => ({ Authorization: `Bearer ${t}` });
    await http().patch('/v1/admin/plans/vn.tamngu.premium.monthly').set(auth(viewer)).send({ title: 'x' }).expect(403);
    await http().post('/v1/admin/plans').set(auth(owner)).send({ id: 'có dấu cách', title: 'x' }).expect(400);
    await http().post('/v1/admin/plans').set(auth(owner)).send({ id: 'vn.tamngu.premium.lifetime', title: 'Trọn đời', badge: 'Mới', referencePriceVnd: 2490000, sortOrder: 0 }).expect(201);
    await http().patch('/v1/admin/plans/vn.tamngu.premium.family').set(auth(owner)).send({ active: false }).expect(200);
    await http().patch('/v1/admin/plans/vn.tamngu.premium.monthly').set(auth(owner)).send({ badge: '', trialDays: 3 }).expect(200);
    await http().put('/v1/admin/plans/benefits').set(auth(owner)).send({ benefits: ['  Không quảng cáo ', '', 'AI không giới hạn'] }).expect(200);
    const r = await http().get('/v1/plans').expect(200);
    expect(r.body.plans.map((p: { id: string }) => p.id)).toEqual(['vn.tamngu.premium.lifetime', 'vn.tamngu.premium.yearly', 'vn.tamngu.premium.monthly']);
    expect(r.body.plans[0].periodMonths).toBeNull();
    expect(r.body.plans[2]).toMatchObject({ badge: null, trialDays: 3 });
    expect(r.body.benefits).toEqual(['Không quảng cáo', 'AI không giới hạn']);
    const list = await http().get('/v1/admin/plans').set(auth(viewer)).expect(200);
    expect(list.body.plans).toHaveLength(4);
  });

  it('gói đã có giao dịch không xoá được, gói chưa ai mua thì xoá được', async () => {
    const auth = { Authorization: `Bearer ${owner}` };
    const u = await prisma.appUser.create({ data: { email: 'mua@example.com', name: 'Mua' } });
    await prisma.payment.create({ data: { userId: u.id, provider: 'appstore', productId: 'vn.tamngu.premium.yearly', amount: 899000 } });
    await http().delete('/v1/admin/plans/vn.tamngu.premium.yearly').set(auth).expect(400);
    await http().delete('/v1/admin/plans/vn.tamngu.premium.lifetime').set(auth).expect(200);
  });
});

describe('Nhắc học (CMS → app)', () => {
  let app: INestApplication;
  const prisma = new PrismaClient();
  let owner: string, viewer: string;
  const http = () => request(app.getHttpServer());
  beforeAll(async () => {
    await resetDb(prisma);
    await seed(prisma);
    await createAdmin(prisma, 'owner@tamngu.vn', 'OWNER');
    await createAdmin(prisma, 'viewer@tamngu.vn', 'VIEWER');
    app = await createApp();
    owner = await tokenFor(app, 'owner@tamngu.vn');
    viewer = await tokenFor(app, 'viewer@tamngu.vn');
  });
  afterAll(async () => { await app.close(); await prisma.$disconnect(); });
  const auth = (t: string) => ({ Authorization: `Bearer ${t}` });

  it('app nhận mẫu câu và cài đặt mặc định qua /v1/config', async () => {
    const r = await http().get('/v1/config').expect(200);
    expect(r.body.reminderTemplates.mainStudy.title).toBe('Đến giờ học rồi!');
    expect(r.body.reminderDefaults.find((d: { kind: string }) => d.kind === 'quietHours')).toMatchObject({ hour: 23, endHour: 7 });
  });

  it('sửa mẫu câu có kiểm tra biến và độ dài', async () => {
    await http().put('/v1/admin/reminders/templates').set(auth(viewer)).send({ templates: { mainStudy: { title: 'x', body: '' } } }).expect(403);
    const bad = await http().put('/v1/admin/reminders/templates').set(auth(owner)).send({ templates: { mainStudy: { title: 'Học nào {ten}', body: '' } } }).expect(400);
    expect(bad.body.message).toContain('{ten}');
    await http().put('/v1/admin/reminders/templates').set(auth(owner)).send({ templates: { quietHours: { title: 'x', body: '' } } }).expect(400);
    await http().put('/v1/admin/reminders/templates').set(auth(owner)).send({ templates: { mainStudy: { title: '  Vào học thôi! ', body: '{bai} đang chờ bạn' } } }).expect(200);
    const r = await http().get('/v1/config').expect(200);
    expect(r.body.reminderTemplates.mainStudy).toEqual({ title: 'Vào học thôi!', body: '{bai} đang chờ bạn' });
    expect(r.body.reminderTemplates.streakGuard.title).toBe('Giữ chuỗi {chuoi} ngày nhé'); // loại khác giữ nguyên
    // Không sửa được qua trang Cài đặt chung (bỏ qua kiểm tra)
    await http().put('/v1/admin/settings/reminderTemplates').set(auth(owner)).send({ value: {} }).expect(400);
  });

  it('sửa cài đặt mặc định cho người mới', async () => {
    const cur = (await http().get('/v1/admin/reminders').set(auth(viewer)).expect(200)).body.defaults as Record<string, unknown>[];
    const next = cur.map((d) => (d.kind === 'mainStudy' ? { ...d, hour: 21, minute: 30, weekdays: [7, 1, 1] } : d));
    const saved = await http().put('/v1/admin/reminders/defaults').set(auth(owner)).send({ defaults: next }).expect(200);
    expect(saved.body.find((d: { kind: string }) => d.kind === 'mainStudy')).toMatchObject({ hour: 21, minute: 30, weekdays: [1, 7] });
    await http().put('/v1/admin/reminders/defaults').set(auth(owner)).send({ defaults: [{ kind: 'mainStudy', isOn: true, hour: 25, minute: 0, weekdays: [] }] }).expect(400);
    await http().put('/v1/admin/reminders/defaults').set(auth(owner)).send({ defaults: [{ kind: 'quickWords', isOn: true, hour: 8, minute: 0, weekdays: [1], times: [] }] }).expect(400);
  });

  it('thống kê người bật nhắc từ tiến độ đã đồng bộ', async () => {
    const reminders = (hour: number, streak: boolean) => [
      { kind: 'mainStudy', isOn: true, hour, minute: 0, weekdays: [2] },
      { kind: 'streakGuard', isOn: streak, hour: 22, minute: 0, weekdays: [2] },
    ];
    await prisma.appUser.create({ data: { email: 'a@x.vn', name: 'A', progress: { reminders: reminders(20, true) } } });
    await prisma.appUser.create({ data: { email: 'b@x.vn', name: 'B', progress: { reminders: reminders(20, false) } } });
    await prisma.appUser.create({ data: { email: 'c@x.vn', name: 'C', progress: { reminders: reminders(7, true) } } });
    await prisma.appUser.create({ data: { email: 'd@x.vn', name: 'D', progress: { totalXP: 10 } } });
    const r = await http().get('/v1/admin/reminders').set(auth(viewer)).expect(200);
    expect(r.body.stats).toMatchObject({ usersWithProgress: 4, usersWithReminders: 3 });
    expect(r.body.stats.enabled).toMatchObject({ mainStudy: 3, streakGuard: 2 });
    expect(r.body.stats.studyHours[20].users).toBe(2);
    expect(r.body.stats.studyHours[7].users).toBe(1);
  });
});
