-- The original migration only created Campaign/Url/ApiKey with a subset of
-- columns, while schema.prisma and the code use many more fields plus
-- UrlValidation/UrlTimeline/SubmissionLog. Align the DB with the code.
-- (Unused SaaS models in schema.prisma — Organization, User, Billing, etc. —
-- are intentionally not created; nothing queries them yet.)

ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "orgId" TEXT;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "clientId" TEXT;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "createdById" TEXT;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "priority" INTEGER NOT NULL DEFAULT 5;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "tags" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "notes" TEXT;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "totalUrls" INTEGER NOT NULL DEFAULT 0;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "submittedUrls" INTEGER NOT NULL DEFAULT 0;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "completedUrls" INTEGER NOT NULL DEFAULT 0;
ALTER TABLE "Campaign" ADD COLUMN IF NOT EXISTS "failedUrls" INTEGER NOT NULL DEFAULT 0;
CREATE INDEX IF NOT EXISTS "Campaign_orgId_idx" ON "Campaign"("orgId");
CREATE INDEX IF NOT EXISTS "Campaign_clientId_idx" ON "Campaign"("clientId");

ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "priority" INTEGER NOT NULL DEFAULT 5;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "maxRetries" INTEGER NOT NULL DEFAULT 3;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "nextRetryAt" TIMESTAMP(3);
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "scheduledAt" TIMESTAMP(3);
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "errorClass" TEXT;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "lastAttemptAt" TIMESTAMP(3);
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "discoveredAt" TIMESTAMP(3);
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "isIndexed" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "lastIndexCheckAt" TIMESTAMP(3);
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "healthScore" INTEGER;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "technicalScore" INTEGER;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "contentScore" INTEGER;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "indexabilityScore" INTEGER;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "discoveryScore" INTEGER;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "validationStatus" TEXT;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "httpStatus" INTEGER;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "isHttps" BOOLEAN;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "responseTimeMs" INTEGER;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "robotsBlocked" BOOLEAN;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "hasNoindex" BOOLEAN;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "canonicalMismatch" BOOLEAN;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "redirectChain" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "contentType" TEXT;
ALTER TABLE "Url" ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP;
CREATE INDEX IF NOT EXISTS "Url_campaignId_status_idx" ON "Url"("campaignId", "status");
CREATE INDEX IF NOT EXISTS "Url_status_idx" ON "Url"("status");
CREATE INDEX IF NOT EXISTS "Url_link_idx" ON "Url"("link");
CREATE INDEX IF NOT EXISTS "Url_nextRetryAt_idx" ON "Url"("nextRetryAt");

ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "orgId" TEXT;
ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "scopes" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];
ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "rateLimit" INTEGER NOT NULL DEFAULT 100;
ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "lastUsedAt" TIMESTAMP(3);
ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "requestCount" INTEGER NOT NULL DEFAULT 0;
ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "isActive" BOOLEAN NOT NULL DEFAULT true;
ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "expiresAt" TIMESTAMP(3);
CREATE INDEX IF NOT EXISTS "ApiKey_orgId_idx" ON "ApiKey"("orgId");

CREATE TABLE IF NOT EXISTS "UrlValidation" (
    "id" TEXT NOT NULL, "urlId" TEXT NOT NULL,
    "dnsResolved" BOOLEAN NOT NULL DEFAULT false, "dnsError" TEXT, "ipAddress" TEXT,
    "httpStatus" INTEGER, "finalUrl" TEXT,
    "redirectChain" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    "redirectCount" INTEGER NOT NULL DEFAULT 0, "responseTimeMs" INTEGER,
    "contentType" TEXT, "contentLength" INTEGER,
    "isHttps" BOOLEAN NOT NULL DEFAULT false, "sslValid" BOOLEAN, "sslExpiry" TIMESTAMP(3),
    "robotsTxtBlocked" BOOLEAN NOT NULL DEFAULT false, "robotsRule" TEXT,
    "metaRobotsNoindex" BOOLEAN NOT NULL DEFAULT false, "canonicalUrl" TEXT,
    "canonicalMismatch" BOOLEAN NOT NULL DEFAULT false,
    "technicalScore" INTEGER, "contentScore" INTEGER, "indexabilityScore" INTEGER,
    "checkedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "UrlValidation_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "UrlValidation_urlId_fkey" FOREIGN KEY ("urlId") REFERENCES "Url"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE UNIQUE INDEX IF NOT EXISTS "UrlValidation_urlId_key" ON "UrlValidation"("urlId");

CREATE TABLE IF NOT EXISTS "UrlTimeline" (
    "id" TEXT NOT NULL, "urlId" TEXT NOT NULL, "event" TEXT NOT NULL,
    "detail" TEXT, "metadata" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "UrlTimeline_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "UrlTimeline_urlId_fkey" FOREIGN KEY ("urlId") REFERENCES "Url"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "UrlTimeline_urlId_createdAt_idx" ON "UrlTimeline"("urlId", "createdAt");

CREATE TABLE IF NOT EXISTS "SubmissionLog" (
    "id" TEXT NOT NULL, "urlId" TEXT NOT NULL, "adapter" TEXT NOT NULL,
    "status" TEXT NOT NULL, "httpStatus" INTEGER, "responseBody" TEXT,
    "errorMessage" TEXT, "durationMs" INTEGER,
    "attemptNo" INTEGER NOT NULL DEFAULT 1,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "SubmissionLog_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "SubmissionLog_urlId_fkey" FOREIGN KEY ("urlId") REFERENCES "Url"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS "SubmissionLog_urlId_createdAt_idx" ON "SubmissionLog"("urlId", "createdAt");
CREATE INDEX IF NOT EXISTS "SubmissionLog_adapter_status_idx" ON "SubmissionLog"("adapter", "status");
