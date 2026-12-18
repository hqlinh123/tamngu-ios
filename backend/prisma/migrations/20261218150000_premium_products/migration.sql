-- AlterTable
ALTER TABLE "AppUser" ADD COLUMN     "premiumProductId" TEXT;

-- CreateTable
CREATE TABLE "PremiumProduct" (
    "id" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "note" TEXT NOT NULL DEFAULT '',
    "badge" TEXT,
    "periodMonths" INTEGER,
    "trialDays" INTEGER NOT NULL DEFAULT 0,
    "referencePriceVnd" INTEGER NOT NULL DEFAULT 0,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "active" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "PremiumProduct_pkey" PRIMARY KEY ("id")
);


-- Gói mặc định (giữ nguyên nếu đã có), để app và việc xác minh App Store chạy ngay sau khi nâng cấp
INSERT INTO "PremiumProduct" ("id", "title", "note", "badge", "periodMonths", "trialDays", "referencePriceVnd", "sortOrder", "active", "updatedAt") VALUES
  ('vn.tamngu.premium.yearly', 'Theo năm', 'Thanh toán 1 lần mỗi năm', 'Tiết kiệm nhất', 12, 7, 899000, 1, true, CURRENT_TIMESTAMP),
  ('vn.tamngu.premium.monthly', 'Theo tháng', 'Huỷ bất cứ lúc nào', NULL, 1, 0, 129000, 2, true, CURRENT_TIMESTAMP),
  ('vn.tamngu.premium.family', 'Gia đình', 'Tối đa 6 người qua Chia sẻ trong gia đình', NULL, 12, 0, 1490000, 3, true, CURRENT_TIMESTAMP)
ON CONFLICT ("id") DO NOTHING;
