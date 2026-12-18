import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { AdminRole, PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';
import { readFileSync } from 'fs';
import { resolve } from 'path';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/setup';
import { seedContent, seedPlans } from '../src/seed-content';

process.env.JWT_SECRET = process.env.JWT_SECRET ?? 'test-secret-test-secret-test-secret-123';
process.env.UPLOAD_DIR = process.env.UPLOAD_DIR ?? '/tmp/tamngu-test-uploads';
process.env.PUBLIC_BASE_URL = 'http://test.local';

export const PASSWORD = 'MatKhauThu123';

export async function createApp() {
  const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
  const app = moduleRef.createNestApplication();
  configureApp(app);
  await app.init();
  return app;
}

export async function resetDb(prisma: PrismaClient) {
  const tables = await prisma.$queryRaw<{ tablename: string }[]>`
    SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename <> '_prisma_migrations'`;
  if (tables.length) {
    await prisma.$executeRawUnsafe(`TRUNCATE ${tables.map((t) => `"${t.tablename}"`).join(', ')} RESTART IDENTITY CASCADE`);
  }
}

export async function createAdmin(prisma: PrismaClient, email: string, role: AdminRole) {
  return prisma.adminUser.create({ data: { email, name: email.split('@')[0], role, passwordHash: await bcrypt.hash(PASSWORD, 4) } });
}

export async function tokenFor(app: INestApplication, email: string) {
  const res = await request(app.getHttpServer()).post('/v1/admin/auth/login').send({ email, password: PASSWORD }).expect(200);
  return res.body.token as string;
}

export function course() {
  return JSON.parse(readFileSync(resolve(__dirname, '../../Packages/Core/Sources/DataLayer/Resources/course.json'), 'utf8'));
}

export async function seed(prisma: PrismaClient) {
  await seedContent(prisma, course());
  await seedPlans(prisma);
}
