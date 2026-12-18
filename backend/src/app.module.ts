import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { APP_GUARD } from '@nestjs/core';
import { JwtModule } from '@nestjs/jwt';
import { PrismaModule } from './prisma/prisma.service';
import { AuditModule } from './common/audit.service';
import { AdminAuthGuard } from './common/auth';
import { AuthModule } from './auth/auth';
import { AdminsModule } from './admins/admins';
import { WordsModule } from './words/words';
import { UnitsModule } from './units/units';
import { ArticlesModule } from './articles/articles';
import { AudioModule } from './audio/audio';
import { AiModule } from './ai/ai';
import { UsersModule } from './users/users';
import { TutorsModule } from './tutors/tutors';
import { AnalyticsModule } from './analytics/analytics';
import { SettingsModule } from './settings/settings';
import { ReleasesModule } from './releases/releases';
import { AppApiModule } from './app-api/app-api';
import { OverviewModule } from './overview/overview';
import { HealthController } from './health';
import { AppAuthModule } from './app-auth/app-auth';
import { MeModule } from './me/me';
import { BookingModule } from './payments/booking';
import { AppleModule } from './payments/apple';
import { AiAppModule } from './ai/ai-app';
import { TrapsModule } from './traps/traps';
import { PlansModule } from './plans/plans';
import { RemindersModule } from './reminders/reminders';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    JwtModule.registerAsync({
      global: true,
      inject: [ConfigService],
      useFactory: (config: ConfigService) => {
        const secret = config.get<string>('JWT_SECRET');
        if (!secret || (process.env.NODE_ENV === 'production' && secret.length < 32)) {
          throw new Error('Cần đặt JWT_SECRET (tối thiểu 32 ký tự khi chạy production)');
        }
        return { secret, signOptions: { expiresIn: (config.get<string>('JWT_EXPIRES_IN') ?? '12h') as never } };
      },
    }),
    PrismaModule, AuditModule,
    AuthModule, AdminsModule, WordsModule, UnitsModule, ArticlesModule, AudioModule, AiModule, UsersModule,
    TutorsModule, AnalyticsModule, SettingsModule, ReleasesModule, AppApiModule, OverviewModule,
    AppAuthModule, MeModule, BookingModule, AppleModule, AiAppModule, TrapsModule, PlansModule, RemindersModule,
  ],
  controllers: [HealthController],
  providers: [{ provide: APP_GUARD, useClass: AdminAuthGuard }],
})
export class AppModule {}
