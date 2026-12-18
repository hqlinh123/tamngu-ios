-- CreateTable
CREATE TABLE "TrapPair" (
    "id" TEXT NOT NULL,
    "japanese" TEXT NOT NULL,
    "japaneseReading" TEXT NOT NULL,
    "japaneseMeaning" TEXT NOT NULL,
    "chinese" TEXT NOT NULL,
    "chineseReading" TEXT NOT NULL,
    "chineseMeaning" TEXT NOT NULL,
    "tip" TEXT,
    "status" "ContentStatus" NOT NULL DEFAULT 'DRAFT',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "TrapPair_pkey" PRIMARY KEY ("id")
);

