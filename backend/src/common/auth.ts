import {
  CanActivate, ExecutionContext, ForbiddenException, Injectable, SetMetadata, UnauthorizedException,
  createParamDecorator,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import { AdminRole } from '@prisma/client';
import type { Request } from 'express';

export interface AdminPrincipal {
  id: string;
  email: string;
  role: AdminRole;
}

const IS_PUBLIC = 'isPublic';
const ROLES = 'roles';

/** API không cần đăng nhập (dành cho app iOS, đăng nhập quản trị) */
export const Public = () => SetMetadata(IS_PUBLIC, true);
/** Chỉ các vai trò này được gọi */
export const Roles = (...roles: AdminRole[]) => SetMetadata(ROLES, roles);

export const CurrentAdmin = createParamDecorator((_: unknown, ctx: ExecutionContext): AdminPrincipal => {
  return ctx.switchToHttp().getRequest<Request & { admin: AdminPrincipal }>().admin;
});

/**
 * Bảo vệ API quản trị bằng JWT.
 * - VIEWER chỉ được đọc (GET); ghi cần EDITOR hoặc OWNER.
 * - @Roles(...) giới hạn thêm theo vai trò.
 */
@Injectable()
export class AdminAuthGuard implements CanActivate {
  constructor(private readonly jwt: JwtService, private readonly reflector: Reflector) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    const targets = [ctx.getHandler(), ctx.getClass()];
    if (this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, targets)) return true;

    const req = ctx.switchToHttp().getRequest<Request & { admin?: AdminPrincipal }>();
    const header = req.headers.authorization ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : undefined;
    if (!token) throw new UnauthorizedException('Chưa đăng nhập');

    let admin: AdminPrincipal;
    try {
      const payload = await this.jwt.verifyAsync<{ sub: string; email: string; role: AdminRole; typ?: string }>(token);
      // Token của người học (typ = app) không bao giờ được dùng cho API quản trị
      if (payload.typ === 'app' || !payload.role) throw new Error('not an admin token');
      admin = { id: payload.sub, email: payload.email, role: payload.role };
    } catch {
      throw new UnauthorizedException('Phiên đăng nhập đã hết hạn');
    }
    req.admin = admin;

    const roles = this.reflector.getAllAndOverride<AdminRole[] | undefined>(ROLES, targets);
    if (roles && !roles.includes(admin.role)) throw new ForbiddenException('Bạn không có quyền thực hiện thao tác này');
    if (req.method !== 'GET' && admin.role === AdminRole.VIEWER) {
      throw new ForbiddenException('Tài khoản chỉ xem không được thay đổi dữ liệu');
    }
    return true;
  }
}
