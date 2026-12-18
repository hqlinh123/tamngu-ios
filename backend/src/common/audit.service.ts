import { Global, Injectable, Module } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

/** Ghi lại ai đã làm gì trong trang quản trị */
@Injectable()
export class AuditService {
  constructor(private readonly prisma: PrismaService) {}

  async log(adminId: string | undefined, action: string, entity: string, entityId?: string, detail?: unknown) {
    await this.prisma.auditLog.create({
      data: {
        adminId: adminId ?? null,
        action,
        entity,
        entityId: entityId ?? null,
        detail: detail === undefined ? Prisma.JsonNull : (detail as Prisma.InputJsonValue),
      },
    });
  }

  list(take = 50) {
    return this.prisma.auditLog.findMany({
      orderBy: { createdAt: 'desc' },
      take,
      include: { admin: { select: { name: true, email: true } } },
    });
  }
}

@Global()
@Module({ providers: [AuditService], exports: [AuditService] })
export class AuditModule {}
