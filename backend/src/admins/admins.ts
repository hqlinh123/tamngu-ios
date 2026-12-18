import { BadRequestException, Body, Controller, Get, Injectable, Module, NotFoundException, Param, Patch, Post } from '@nestjs/common';
import { AdminRole } from '@prisma/client';
import { IsBoolean, IsEmail, IsEnum, IsOptional, IsString, MinLength } from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../common/audit.service';
import { AdminPrincipal, CurrentAdmin, Roles } from '../common/auth';
import { hashPassword } from '../auth/auth';

export class CreateAdminDto {
  @IsEmail() email: string;
  @IsString() @MinLength(1) name: string;
  @IsString() @MinLength(8) password: string;
  @IsEnum(AdminRole) role: AdminRole;
}

export class UpdateAdminDto {
  @IsOptional() @IsString() name?: string;
  @IsOptional() @IsEnum(AdminRole) role?: AdminRole;
  @IsOptional() @IsBoolean() active?: boolean;
  @IsOptional() @IsString() @MinLength(8) password?: string;
}

const select = { id: true, email: true, name: true, role: true, active: true, lastLoginAt: true, createdAt: true };

@Injectable()
export class AdminsService {
  constructor(private readonly prisma: PrismaService, private readonly audit: AuditService) {}

  list() {
    return this.prisma.adminUser.findMany({ select, orderBy: { createdAt: 'asc' } });
  }

  async create(by: AdminPrincipal, dto: CreateAdminDto) {
    const email = dto.email.toLowerCase();
    if (await this.prisma.adminUser.findUnique({ where: { email } })) throw new BadRequestException('Email đã được dùng');
    const admin = await this.prisma.adminUser.create({
      data: { email, name: dto.name, role: dto.role, passwordHash: await hashPassword(dto.password) }, select,
    });
    await this.audit.log(by.id, 'create', 'admin', admin.id, { email, role: dto.role });
    return admin;
  }

  async update(by: AdminPrincipal, id: string, dto: UpdateAdminDto) {
    const current = await this.prisma.adminUser.findUnique({ where: { id } });
    if (!current) throw new NotFoundException();
    // Không để hệ thống mất chủ sở hữu cuối cùng
    if (current.role === AdminRole.OWNER && (dto.role && dto.role !== AdminRole.OWNER || dto.active === false)) {
      const owners = await this.prisma.adminUser.count({ where: { role: AdminRole.OWNER, active: true } });
      if (owners <= 1) throw new BadRequestException('Cần giữ ít nhất một chủ sở hữu');
    }
    const admin = await this.prisma.adminUser.update({
      where: { id },
      data: {
        name: dto.name, role: dto.role, active: dto.active,
        passwordHash: dto.password ? await hashPassword(dto.password) : undefined,
      },
      select,
    });
    await this.audit.log(by.id, 'update', 'admin', id, { ...dto, password: dto.password ? '***' : undefined });
    return admin;
  }
}

@Controller('admin/admins')
@Roles(AdminRole.OWNER)
export class AdminsController {
  constructor(private readonly admins: AdminsService) {}
  @Get() list() { return this.admins.list(); }
  @Post() create(@CurrentAdmin() by: AdminPrincipal, @Body() dto: CreateAdminDto) { return this.admins.create(by, dto); }
  @Patch(':id') update(@CurrentAdmin() by: AdminPrincipal, @Param('id') id: string, @Body() dto: UpdateAdminDto) {
    return this.admins.update(by, id, dto);
  }
}

@Module({ controllers: [AdminsController], providers: [AdminsService] })
export class AdminsModule {}
