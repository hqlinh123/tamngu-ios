import { INestApplication } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import request from 'supertest';
import { PASSWORD, createAdmin, createApp, resetDb, seed, tokenFor } from './helpers';

describe('Tam Ngữ API', () => {
  let app: INestApplication;
  const prisma = new PrismaClient();
  let owner: string, editor: string, viewer: string;
  const http = () => request(app.getHttpServer());
  const as = (token: string) => ({
    get: (url: string) => http().get(url).set('Authorization', `Bearer ${token}`),
    post: (url: string) => http().post(url).set('Authorization', `Bearer ${token}`),
    patch: (url: string) => http().patch(url).set('Authorization', `Bearer ${token}`),
    put: (url: string) => http().put(url).set('Authorization', `Bearer ${token}`),
    delete: (url: string) => http().delete(url).set('Authorization', `Bearer ${token}`),
  });

  beforeAll(async () => {
    await resetDb(prisma);
    await seed(prisma);
    await createAdmin(prisma, 'owner@tamngu.vn', 'OWNER');
    await createAdmin(prisma, 'editor@tamngu.vn', 'EDITOR');
    await createAdmin(prisma, 'viewer@tamngu.vn', 'VIEWER');
    app = await createApp();
    owner = await tokenFor(app, 'owner@tamngu.vn');
    editor = await tokenFor(app, 'editor@tamngu.vn');
    viewer = await tokenFor(app, 'viewer@tamngu.vn');
  });

  afterAll(async () => {
    await app.close();
    await prisma.$disconnect();
  });

  describe('Đăng nhập & phân quyền', () => {
    it('từ chối sai mật khẩu', () => http().post('/v1/admin/auth/login').send({ email: 'owner@tamngu.vn', password: 'sai' }).expect(401));
    it('chặn khi chưa đăng nhập', () => http().get('/v1/admin/words').expect(401));
    it('trả thông tin tài khoản', async () => {
      const r = await as(editor).get('/v1/admin/auth/me').expect(200);
      expect(r.body).toMatchObject({ email: 'editor@tamngu.vn', role: 'EDITOR' });
    });
    it('tài khoản chỉ xem không được ghi', async () => {
      await as(viewer).get('/v1/admin/words').expect(200);
      await as(viewer).post('/v1/admin/units').send({ id: 'x', title: 'X' }).expect(403);
    });
    it('chỉ chủ sở hữu quản lý tài khoản quản trị', async () => {
      await as(editor).get('/v1/admin/admins').expect(403);
      const r = await as(owner).post('/v1/admin/admins').send({ email: 'new@tamngu.vn', name: 'Mới', password: 'MotMatKhau1', role: 'EDITOR' }).expect(201);
      expect(r.body.passwordHash).toBeUndefined();
      const login = await http().post('/v1/admin/auth/login').send({ email: 'new@tamngu.vn', password: 'MotMatKhau1' }).expect(200);
      expect(login.body.admin.role).toBe('EDITOR');
    });
    it('không cho bỏ chủ sở hữu cuối cùng', async () => {
      const me = await as(owner).get('/v1/admin/auth/me').expect(200);
      await as(owner).patch(`/v1/admin/admins/${me.body.id}`).send({ role: 'EDITOR' }).expect(400);
    });
    it('tài khoản bị khoá không đăng nhập được', async () => {
      const r = await as(owner).get('/v1/admin/admins');
      const target = r.body.find((a: { email: string }) => a.email === 'new@tamngu.vn');
      await as(owner).patch(`/v1/admin/admins/${target.id}`).send({ active: false }).expect(200);
      await http().post('/v1/admin/auth/login').send({ email: 'new@tamngu.vn', password: 'MotMatKhau1' }).expect(401);
    });
  });

  describe('Từ vựng', () => {
    it('liệt kê và lọc', async () => {
      const all = await as(viewer).get('/v1/admin/words?pageSize=100').expect(200);
      expect(all.body.total).toBe(48);
      const travel = await as(viewer).get('/v1/admin/words?unitId=travel').expect(200);
      expect(travel.body.total).toBe(8);
      const search = await as(viewer).get('/v1/admin/words?q=駅').expect(200);
      expect(search.body.items[0].id).toBe('station');
      expect(search.body.items[0].missingAudio).toEqual(['en', 'ja', 'zh']);
      const missing = await as(viewer).get('/v1/admin/words?missingAudio=true').expect(200);
      expect(missing.body.total).toBe(48);
    });

    it('thêm từ kèm câu ví dụ và kiểm tra mảnh câu', async () => {
      const bad = await as(editor).post('/v1/admin/words').send({
        vietnamese: 'hành lý', english: 'luggage', japanese: '荷物', chinese: '行李',
        sentences: [{ language: 'ja', text: '荷物が重いです。', vietnamese: 'Hành lý nặng.', tokens: ['荷物が', '重い'] }],
      }).expect(400);
      expect(bad.body.message).toContain('không khớp');
      const ok = await as(editor).post('/v1/admin/words').send({
        vietnamese: 'hành lý', english: 'luggage', japanese: '荷物', kana: 'にもつ', chinese: '行李', pinyin: 'xíngli', unitId: 'travel', level: 'A2',
        sentences: [
          { language: 'en', text: 'My luggage is heavy.', vietnamese: 'Hành lý của tôi nặng.' },
          { language: 'ja', text: '荷物が重いです。', vietnamese: 'Hành lý nặng.', tokens: ['荷物が', '重い', 'です。'] },
        ],
      }).expect(201);
      expect(ok.body.id).toBe('luggage');
      expect(ok.body.status).toBe('DRAFT');
      expect(ok.body.sentences.find((s: { language: string }) => s.language === 'en').tokens).toEqual(['My', 'luggage', 'is', 'heavy.']);
    });

    it('sửa, đổi trạng thái hàng loạt và xoá', async () => {
      await as(editor).patch('/v1/admin/words/luggage').send({ level: 'A1' }).expect(200);
      const r = await as(editor).post('/v1/admin/words/bulk-status').send({ ids: ['luggage'], status: 'APPROVED' }).expect(201);
      expect(r.body.updated).toBe(1);
      await as(editor).delete('/v1/admin/words/luggage').expect(200);
      await as(editor).get('/v1/admin/words/luggage').expect(404);
    });

    it('nhập và xuất CSV', async () => {
      const csv = [
        'id,vietnamese,english,japanese,kana,chinese,pinyin,level,unitId,status,en_sentence,ja_sentence,ja_tokens',
        'boarding-gate,cửa lên máy bay,boarding gate,搭乗口,とうじょうぐち,登机口,dēngjīkǒu,B1,travel,DRAFT,"Go to the boarding gate, please.",搭乗口はどこですか。,搭乗口は|どこ|ですか。',
        'station,nhà ga (sửa),station,駅,えき,车站,chēzhàn,A1,travel,APPROVED,,,',
        ',thiếu tiếng Anh,,x,,y,,,,,,,',
        'bad-level,sai,bad,x,,y,,Z9,,,,,',
      ].join('\n');
      const dry = await as(editor).post('/v1/admin/words/import').send({ csv, dryRun: true }).expect(201);
      expect(dry.body).toMatchObject({ created: 1, updated: 1, dryRun: true });
      const r = await as(editor).post('/v1/admin/words/import').send({ csv }).expect(201);
      expect(r.body.created).toBe(1);
      expect(r.body.updated).toBe(1);
      expect(r.body.errors.map((e: { line: number }) => e.line)).toEqual([4, 5]);
      const gate = await as(viewer).get('/v1/admin/words/boarding-gate').expect(200);
      expect(gate.body.sentences).toHaveLength(2);
      const station = await as(viewer).get('/v1/admin/words/station').expect(200);
      expect(station.body.vietnamese).toBe('nhà ga (sửa)');
      const exp = await as(viewer).get('/v1/admin/words/export.csv?unitId=travel').expect(200);
      expect(exp.headers['content-type']).toContain('text/csv');
      expect(exp.text).toContain('boarding-gate');
      expect(exp.text.split('\r\n').length).toBeGreaterThan(9);
    });

    it('thống kê', async () => {
      const s = await as(viewer).get('/v1/admin/words/stats').expect(200);
      expect(s.body.total).toBe(49);
      expect(s.body.missingAudio).toBe(49);
      expect(s.body.updatedToday).toBeGreaterThan(0);
    });
  });

  describe('Bộ từ & bài học', () => {
    it('tạo bộ, thêm bài, đổi thứ tự, xoá', async () => {
      await as(editor).post('/v1/admin/units').send({ id: 'airport', title: 'Sân bay', icon: 'airplane' }).expect(201);
      await as(editor).post('/v1/admin/units/airport/lessons').send({ wordIds: ['airport', 'passport', 'ticket'] }).expect(201);
      await as(editor).post('/v1/admin/units/airport/lessons').send({ wordIds: ['boarding-gate'], title: 'Lên máy bay' }).expect(201);
      await as(editor).post('/v1/admin/units/airport/lessons').send({ wordIds: ['nope'] }).expect(400);
      const unit = await as(viewer).get('/v1/admin/units/airport').expect(200);
      expect(unit.body.lessons).toHaveLength(2);
      const second = unit.body.lessons[1];
      const moved = await as(editor).post(`/v1/admin/lessons/${second.id}/move`).send({ position: 1 }).expect(201);
      expect(moved.body.lessons[0].title).toBe('Lên máy bay');
      const afterDelete = await as(editor).delete(`/v1/admin/lessons/${second.id}`).expect(200);
      expect(afterDelete.body.lessons).toHaveLength(1);
      expect(afterDelete.body.lessons[0].position).toBe(1);
      const list = await as(viewer).get('/v1/admin/units').expect(200);
      expect(list.body.map((u: { id: string }) => u.id)).toContain('airport');
      await as(editor).delete('/v1/admin/units/airport').expect(200);
    });

    it('sắp xếp lại các bộ', async () => {
      const list = await as(viewer).get('/v1/admin/units');
      const ids = list.body.map((u: { id: string }) => u.id).reverse();
      const r = await as(editor).post('/v1/admin/units/reorder').send({ ids }).expect(201);
      expect(r.body[0].id).toBe(ids[0]);
      await as(editor).post('/v1/admin/units/reorder').send({ ids: ids.reverse() }).expect(201);
    });
  });

  describe('Nội dung AI chờ duyệt', () => {
    it('duyệt danh sách từ do AI tạo', async () => {
      const item = await as(editor).post('/v1/admin/ai-items').send({
        kind: 'WORDS', title: '2 từ bộ Du lịch', summary: 'Anh · Nhật · Trung',
        payload: { words: [{ id: 'exchange-money', vietnamese: 'đổi tiền', english: 'exchange money', japanese: '両替', kana: 'りょうがえ', chinese: '换钱', unitId: 'travel' }] },
      }).expect(201);
      const pending = await as(viewer).get('/v1/admin/ai-items').expect(200);
      expect(pending.body.some((i: { id: string }) => i.id === item.body.id)).toBe(true);
      const r = await as(editor).post(`/v1/admin/ai-items/${item.body.id}/approve`).send({}).expect(201);
      expect(r.body.applied.words).toEqual(['exchange-money']);
      const w = await as(viewer).get('/v1/admin/words/exchange-money').expect(200);
      expect(w.body).toMatchObject({ status: 'APPROVED', source: 'ai' });
      await as(editor).post(`/v1/admin/ai-items/${item.body.id}/approve`).send({}).expect(400);
    });

    it('báo lỗi khi nội dung AI không hợp lệ, cho sửa rồi duyệt', async () => {
      const item = await as(editor).post('/v1/admin/ai-items').send({
        kind: 'ARTICLE', title: 'Bài đọc: コンビニの一日', summary: 'N5',
        payload: { id: 'konbini', language: 'ja', title: 'コンビニの一日', vietnameseTitle: 'Một ngày ở cửa hàng tiện lợi', level: 'N5' },
      }).expect(201);
      await as(editor).post(`/v1/admin/ai-items/${item.body.id}/approve`).send({}).expect(400);
      await as(editor).patch(`/v1/admin/ai-items/${item.body.id}`).send({
        payload: { id: 'konbini', language: 'ja', title: 'コンビニの一日', vietnameseTitle: 'Một ngày ở cửa hàng tiện lợi', level: 'N5',
                   paragraphs: [{ text: 'コンビニは便利です。', reading: 'コンビニはべんりです。', vietnamese: 'Cửa hàng tiện lợi rất tiện.' }] },
      }).expect(200);
      await as(editor).post(`/v1/admin/ai-items/${item.body.id}/approve`).send({}).expect(201);
      const a = await as(viewer).get('/v1/admin/articles/konbini').expect(200);
      expect(a.body.status).toBe('APPROVED');
    });

    it('từ chối', async () => {
      const item = await as(editor).post('/v1/admin/ai-items').send({ kind: 'GAME_SET', title: 'Trò chơi hôm nay', summary: '5 ván', payload: { games: [] } }).expect(201);
      const r = await as(editor).post(`/v1/admin/ai-items/${item.body.id}/reject`).send({ note: 'Trùng nội dung' }).expect(201);
      expect(r.body.status).toBe('REJECTED');
      const rejected = await as(viewer).get('/v1/admin/ai-items?status=REJECTED').expect(200);
      expect(rejected.body).toHaveLength(1);
    });
  });

  describe('Xuất bản nội dung cho app', () => {
    it('chưa xuất bản thì app nhận 404', () => http().get('/v1/content/latest').expect(404));

    it('xuất bản và app tải đúng định dạng CourseContent', async () => {
      const preview = await as(viewer).get('/v1/admin/releases/preview').expect(200);
      expect(preview.body.units).toBe(6);
      const r = await as(editor).post('/v1/admin/releases').send({ note: 'Bản đầu' }).expect(201);
      expect(r.body.version).toBe(1);
      const c = await http().get('/v1/content/latest').expect(200);
      expect(c.body.version).toBe(1);
      expect(c.body.units).toHaveLength(6);
      expect(c.body.units[0]).toEqual(expect.objectContaining({ id: 'greetings', lessons: expect.any(Array) }));
      const station = c.body.entries.find((e: { word: { id: string } }) => e.word.id === 'station');
      expect(station.word).toMatchObject({ vietnamese: 'nhà ga (sửa)', mastery: 'new', collocations: [] });
      expect(Object.keys(station.sentences).sort()).toEqual(['en', 'ja', 'zh']);
      expect(station.sentences.ja.tokens.join('')).toBe(station.sentences.ja.text);
      // Từ nháp (boarding-gate) không lên app
      expect(c.body.entries.some((e: { word: { id: string } }) => e.word.id === 'boarding-gate')).toBe(false);
      expect(c.body.articles.find((a: { id: string }) => a.id === 'konbini').paragraphs[0].tokens).toEqual([]);
      await http().get('/v1/content/latest?since=1').expect(204);
    });

    it('cấu hình công khai cho app', async () => {
      const r = await http().get('/v1/config').expect(200);
      expect(r.body.aiFreeTurnsPerDay).toBe(5);
    });
  });

  describe('Audio', () => {
    it('tải file phát âm và cập nhật danh sách thiếu audio', async () => {
      const before = await as(viewer).get('/v1/admin/audio/missing?language=en').expect(200);
      await as(editor).post('/v1/admin/audio/station/en').attach('file', Buffer.from('ID3fake-mp3'), { filename: 'station.mp3', contentType: 'audio/mpeg' }).expect(201);
      const after = await as(viewer).get('/v1/admin/audio/missing?language=en').expect(200);
      expect(after.body.missingByLanguage.en).toBe(before.body.missingByLanguage.en - 1);
      const w = await as(viewer).get('/v1/admin/words/station');
      expect(w.body.missingAudio).toEqual(['ja', 'zh']);
      await as(editor).post('/v1/admin/audio/station/ja').attach('file', Buffer.from('hello'), { filename: 'x.txt', contentType: 'text/plain' }).expect(400);
      await as(editor).post('/v1/admin/audio/station/xx').attach('file', Buffer.from('ID3'), { filename: 'a.mp3', contentType: 'audio/mpeg' }).expect(400);
      await as(editor).delete('/v1/admin/audio/station/en').expect(200);
    });
  });

  describe('Người dùng, thanh toán, giáo viên', () => {
    let userId: string;
    beforeAll(async () => {
      const u = await prisma.appUser.create({ data: { email: 'hoc@vien.vn', name: 'Học Viên', languages: ['en', 'ja'] } });
      userId = u.id;
      await prisma.payment.create({ data: { userId, provider: 'appstore', productId: 'vn.tamngu.premium.yearly', amount: 899000 } });
    });

    it('tìm kiếm, xem chi tiết, cấp Premium, khoá', async () => {
      const list = await as(viewer).get('/v1/admin/users?q=hoc@').expect(200);
      expect(list.body.total).toBe(1);
      const detail = await as(viewer).get(`/v1/admin/users/${userId}`).expect(200);
      expect(detail.body.payments).toHaveLength(1);
      const r = await as(editor).patch(`/v1/admin/users/${userId}`).send({ plan: 'PREMIUM', premiumUntil: '2027-12-31T00:00:00.000Z', blocked: true }).expect(200);
      expect(r.body).toMatchObject({ plan: 'PREMIUM', blocked: true });
      const pays = await as(viewer).get('/v1/admin/payments').expect(200);
      expect(pays.body.totalPaid).toBe(899000);
    });

    it('quản lý giáo viên và lịch học', async () => {
      await as(editor).post('/v1/admin/tutors').send({ id: 'minh-anh', name: 'Nguyễn Minh Anh', language: 'en', headline: 'IELTS 8.0', priceVnd: 250000, tags: ['IELTS'] }).expect(201);
      const t = await as(viewer).get('/v1/admin/tutors').expect(200);
      expect(t.body[0].initial).toBe('A');
      const b = await prisma.booking.create({ data: { tutorId: 'minh-anh', userId, startsAt: new Date(), amount: 250000, method: 'momo' } });
      await as(editor).patch(`/v1/admin/bookings/${b.id}`).send({ status: 'DONE' }).expect(200);
      const bookings = await as(viewer).get('/v1/admin/bookings?status=DONE').expect(200);
      expect(bookings.body).toHaveLength(1);
    });
  });

  describe('Cài đặt', () => {
    it('đọc, sửa, kiểm tra kiểu dữ liệu', async () => {
      const s = await as(viewer).get('/v1/admin/settings').expect(200);
      expect(s.body.aiFreeTurnsPerDay).toBe(5);
      await as(editor).put('/v1/admin/settings/aiFreeTurnsPerDay').send({ value: 'nhiều' }).expect(400);
      await as(editor).put('/v1/admin/settings/khong-co').send({ value: 1 }).expect(400);
      const r = await as(editor).put('/v1/admin/settings/aiFreeTurnsPerDay').send({ value: 10 }).expect(200);
      expect(r.body.aiFreeTurnsPerDay).toBe(10);
      await as(viewer).put('/v1/admin/settings/aiFreeTurnsPerDay').send({ value: 3 }).expect(403);
    });
  });

  describe('Sự kiện & thống kê', () => {
    it('nhận sự kiện từ app và tính thống kê', async () => {
      const day = 86_400_000;
      const now = Date.now();
      const at = (daysAgo: number) => new Date(now - daysAgo * day).toISOString();
      // 4 thiết bị cài 10 ngày trước; 2 còn mở app ngày 7; 1 mua Premium
      for (const [i, device] of ['dev-aaaa-1', 'dev-bbbb-2', 'dev-cccc-3', 'dev-dddd-4'].entries()) {
        const events = [
          { name: 'app_open', at: at(10) },
          { name: 'signup', at: at(10) },
          { name: 'lesson_start', at: at(10), lessonId: 'en.travel.1' },
        ];
        if (i < 3) events.push({ name: 'lesson_complete', at: at(10), lessonId: 'en.travel.1' });
        else events.push({ name: 'lesson_abandon', at: at(10), lessonId: 'en.travel.1', props: { questionIndex: 7, kind: 'dictation' } } as never);
        if (i < 2) events.push({ name: 'app_open', at: at(3) });
        if (i === 0) events.push({ name: 'purchase', at: at(3) });
        await http().post('/v1/events').send({ deviceId: device, events }).expect(202);
      }
      await http().post('/v1/events').send({ deviceId: 'x', events: [] }).expect(400);
      await http().post('/v1/events').send({ deviceId: 'dev-eeee-5', events: [{ name: 'hack', at: at(0) }] }).expect(400);

      const r = await as(viewer).get('/v1/admin/analytics?days=30').expect(200);
      expect(r.body.funnel).toEqual({ installs: 4, signups: 4, firstLesson: 3, activeD7: 2, premium: 1 });
      expect(r.body.conversion).toBeCloseTo(0.25);
      expect(r.body.d7Retention).toBeCloseTo(0.5);
      const d0 = r.body.retention.find((x: { day: number }) => x.day === 0);
      expect(d0.rate).toBe(1);
      expect(r.body.dropoffs[0]).toMatchObject({ lessonId: 'en.travel.1', starts: 4, language: 'Anh' });
      expect(r.body.dropoffs[0].abandonRate).toBeCloseTo(0.25);
      expect(r.body.dropoffs[0].topQuestion).toBe('Câu 7 · dictation');
      expect(r.body.revenueMonthVnd).toBe(899000);
      await as(viewer).get('/v1/admin/analytics?days=12').expect(400);
    });

    it('trang tổng quan và nhật ký', async () => {
      const o = await as(viewer).get('/v1/admin/overview').expect(200);
      expect(o.body.content.total).toBeGreaterThan(48);
      expect(o.body.lastRelease.version).toBe(1);
      expect(o.body.recentActivity.length).toBeGreaterThan(0);
      const audit = await as(viewer).get('/v1/admin/audit').expect(200);
      expect(audit.body.some((a: { action: string }) => a.action === 'publish')).toBe(true);
    });
  });

  it('health', () => http().get('/health').expect(200));
  void PASSWORD;
});
