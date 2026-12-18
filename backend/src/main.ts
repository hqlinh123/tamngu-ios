import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from './app.module';
import { configureApp, setupSwagger } from './setup';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  configureApp(app);
  if (process.env.NODE_ENV !== 'production') setupSwagger(app);
  app.enableShutdownHooks();
  await app.listen(Number(process.env.PORT ?? 4000));
}
bootstrap();
