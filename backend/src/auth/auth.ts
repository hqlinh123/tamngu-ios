import { Body, Controller, Get, HttpCode, Injectable, Module, Post, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { IsEmail, IsString, MinLength } from 'class-validator';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin, Public } from '../common/auth';

export class LoginDto {
  @IsEmail() email: string;
  @IsString() @MinLength(1) password: string;
}

@Injectable()
export class AuthService {
  constructor(private readonly prisma: PrismaService, private readonly jwt: JwtService, private readonly audit: AuditService) {}

  async login(email: string, password: string) {
    const admin = await this.prisma.adminUser.findUnique({ where: { email: email.toLowerCase() } });
    // So sánh mật khẩu kể cả khi không có tài khoản để thời gian trả lời như nhau
    const ok = await bcrypt.compare(password, admin?.passwordHash ?? '$2a$10$invalidinvalidinvalidinvalidinvalidinvalidinvalidinva');
    if (!admin || !ok || !admin.active) throw new UnauthorizedException('Email hoặc mật khẩu không đúng');
    await this.prisma.adminUser.update({ where: { id: admin.id }, data: { lastLoginAt: new Date() } });
    await this.audit.log(admin.id, 'login', 'admin', admin.id);
    const token = await this.jwt.signAsync({ sub: admin.id, email: admin.email, role: admin.role });
    return { token, admin: { id: admin.id, email: admin.email, name: admin.name, role: admin.role } };
  }

  async me(id: string) {
    const admin = await this.prisma.adminUser.findUnique({
      where: { id }, select: { id: true, email: true, name: true, role: true, active: true },
    });
    if (!admin || !admin.active) throw new UnauthorizedException();
    return admin;
  }
}

@Controller('admin/auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Public() @Post('login') @HttpCode(200)
  login(@Body() dto: LoginDto) {
    return this.auth.login(dto.email, dto.password);
  }

  @Get('me')
  me(@CurrentAdmin() admin: AdminPrincipal) {
    return this.auth.me(admin.id);
  }
}

@Module({ controllers: [AuthController], providers: [AuthService] })
export class AuthModule {}

export async function hashPassword(password: string) {
  return bcrypt.hash(password, 10);
}
