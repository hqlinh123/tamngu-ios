-- AlterTable
ALTER TABLE "AppUser" ADD COLUMN     "aiDay" TEXT,
ADD COLUMN     "aiTurnsUsed" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "masteredWords" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "passwordHash" TEXT,
ADD COLUMN     "progress" JSONB,
ADD COLUMN     "progressVersion" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "referralCode" TEXT,
ADD COLUMN     "tokenVersion" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "weekKey" TEXT,
ADD COLUMN     "weekXp" INTEGER NOT NULL DEFAULT 0;

-- AlterTable
ALTER TABLE "Booking" ADD COLUMN     "expiresAt" TIMESTAMP(3),
ADD COLUMN     "orderRef" TEXT,
ADD COLUMN     "paidAt" TIMESTAMP(3);

-- Điền giá trị cho dữ liệu cũ rồi mới bắt buộc
UPDATE "AppUser" SET "referralCode" = md5(random()::text || id) WHERE "referralCode" IS NULL;
ALTER TABLE "AppUser" ALTER COLUMN "referralCode" SET NOT NULL;
UPDATE "Booking" SET "orderRef" = md5(random()::text || id) WHERE "orderRef" IS NULL;
ALTER TABLE "Booking" ALTER COLUMN "orderRef" SET NOT NULL;

-- AlterTable
ALTER TABLE "Payment" ADD COLUMN     "bookingId" TEXT,
ADD COLUMN     "externalRef" TEXT;

-- AlterTable
ALTER TABLE "Tutor" ADD COLUMN     "availability" JSONB NOT NULL DEFAULT '{}',
ADD COLUMN     "sessionMinutes" INTEGER NOT NULL DEFAULT 50;

-- CreateTable
CREATE TABLE "PasswordReset" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "codeHash" TEXT NOT NULL,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "usedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "PasswordReset_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "PasswordReset_userId_createdAt_idx" ON "PasswordReset"("userId", "createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "AppUser_referralCode_key" ON "AppUser"("referralCode");

-- CreateIndex
CREATE INDEX "AppUser_weekKey_weekXp_idx" ON "AppUser"("weekKey", "weekXp");

-- CreateIndex
CREATE UNIQUE INDEX "Booking_orderRef_key" ON "Booking"("orderRef");

-- CreateIndex
CREATE INDEX "Booking_tutorId_startsAt_idx" ON "Booking"("tutorId", "startsAt");

-- CreateIndex
CREATE INDEX "Booking_userId_createdAt_idx" ON "Booking"("userId", "createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "Payment_externalRef_key" ON "Payment"("externalRef");

-- CreateIndex
CREATE UNIQUE INDEX "Payment_bookingId_key" ON "Payment"("bookingId");

-- CreateIndex
CREATE INDEX "Payment_userId_createdAt_idx" ON "Payment"("userId", "createdAt");

-- AddForeignKey
ALTER TABLE "PasswordReset" ADD CONSTRAINT "PasswordReset_userId_fkey" FOREIGN KEY ("userId") REFERENCES "AppUser"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Payment" ADD CONSTRAINT "Payment_bookingId_fkey" FOREIGN KEY ("bookingId") REFERENCES "Booking"("id") ON DELETE SET NULL ON UPDATE CASCADE;

