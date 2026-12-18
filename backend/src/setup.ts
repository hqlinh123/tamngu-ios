import { INestApplication, ValidationPipe } from '@nestjs/common';
import { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { json } from 'express';
import { resolve } from 'path';

/** Cấu hình dùng chung cho máy chủ thật và test */
export function configureApp(app: INestApplication) {
  app.setGlobalPrefix('v1', { exclude: ['health'] });
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }));
  // CSV nhập từ vựng có thể lớn
  app.use(json({ limit: '5mb' }));
  const origins = (process.env.ADMIN_ORIGIN ?? 'http://localhost:3000').split(',').map((s) => s.trim());
  app.enableCors({ origin: origins, credentials: false });
  const express = app as NestExpressApplication;
  express.disable('x-powered-by');
  express.useStaticAssets(resolve(process.env.UPLOAD_DIR ?? './uploads'), { prefix: '/uploads', maxAge: '7d' });
  return app;
}

export function setupSwagger(app: INestApplication) {
  const doc = SwaggerModule.createDocument(app, new DocumentBuilder()
    .setTitle('Tam Ngữ API').setDescription('API quản trị nội dung và API cho app iOS').setVersion('1.0').addBearerAuth().build());
  SwaggerModule.setup('docs', app, doc);
}
