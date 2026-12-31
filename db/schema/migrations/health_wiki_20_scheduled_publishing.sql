-- =============================================================================
-- Migration: Health Wiki, part 20 - a publishing date.
-- Description: dbo.HealthArticle.ScheduledFor: the moment (UTC, to the minute) the author asked for the article to go live. The
--              article is reviewed and approved as usual; while Status is PUBLISHED and this date is still ahead, the public API
--              leaves the article out, so readers do not see it. NULL (every existing row): live as soon as it is approved.
--              No data is touched. Requires part 2. Guarded and idempotent. Run this BEFORE the API that reads this column.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticle', 'U') IS NULL
    THROW 51000, 'The HealthArticle table must exist before health_wiki_20_scheduled_publishing.sql', 1;
GO

IF COL_LENGTH('dbo.HealthArticle', 'ScheduledFor') IS NULL
    ALTER TABLE dbo.HealthArticle ADD ScheduledFor DATETIME2(0) NULL;
GO
