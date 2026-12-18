import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { readFileSync } from 'fs';
import { resolve } from 'path';
import { seedContent, seedPlans } from '../src/seed-content';

/**
 * Tạo tài khoản quản trị đầu tiên và nạp nội dung khoá học có sẵn trong app iOS.
 * Chạy: npm run db:seed
 */
async function main() {
  const prisma = new PrismaClient();
  const email = (process.env.ADMIN_EMAIL ?? 'admin@tamngu.vn').toLowerCase();
  const password = process.env.ADMIN_PASSWORD;
  if (!password || password.length < 10) throw new Error('Đặt ADMIN_PASSWORD (tối thiểu 10 ký tự) trước khi seed');
  await prisma.adminUser.upsert({
    where: { email },
    create: { email, name: 'Quản trị viên', role: 'OWNER', passwordHash: await bcrypt.hash(password, 10) },
    update: {},
  });
  const coursePath = resolve(__dirname, '../../Packages/Core/Sources/DataLayer/Resources/course.json');
  await seedContent(prisma, JSON.parse(readFileSync(coursePath, 'utf8')));
  await seedPlans(prisma);
  console.log(`Đã tạo tài khoản ${email} và nạp nội dung khoá học`);
  await prisma.$disconnect();
}

main().catch((e) => { console.error(e); process.exit(1); });
