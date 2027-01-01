-- =============================================================================
-- Migration: Health Wiki, part 25 - emails to an article's people.
-- Description: dbo.HealthArticleReaderComment gains AuthorToldAt: when the article's author was told by email about the comment.
--              dbo.HealthArticleTranslation gains ReviewerToldAt: when the checking doctor was told that a Hindi version waits.
--              NULL means "not told yet", so every row that exists now is marked as told: nobody gets an email about something
--              that happened before this was deployed.
--              Two new nullable columns and one update of each table. Requires parts 22 and 24. Guarded and idempotent.
--              Run this BEFORE the API that reads these.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticleReaderComment', 'U') IS NULL
    THROW 51000, 'Run health_wiki_22_reader_comments.sql before health_wiki_25_writer_notices.sql', 1;
IF OBJECT_ID('dbo.HealthArticleTranslation', 'U') IS NULL
    THROW 51000, 'Run health_wiki_24_hindi_versions.sql before health_wiki_25_writer_notices.sql', 1;
GO

IF COL_LENGTH('dbo.HealthArticleReaderComment', 'AuthorToldAt') IS NULL
BEGIN
    ALTER TABLE dbo.HealthArticleReaderComment ADD AuthorToldAt DATETIME2(3) NULL;
    -- In its own batch below the column exists; dynamic SQL keeps this block one unit, so a second run does not mark newer rows.
    EXEC('UPDATE dbo.HealthArticleReaderComment SET AuthorToldAt = SYSUTCDATETIME() WHERE AuthorToldAt IS NULL');
END
GO

IF COL_LENGTH('dbo.HealthArticleTranslation', 'ReviewerToldAt') IS NULL
BEGIN
    ALTER TABLE dbo.HealthArticleTranslation ADD ReviewerToldAt DATETIME2(3) NULL;
    EXEC('UPDATE dbo.HealthArticleTranslation SET ReviewerToldAt = SYSUTCDATETIME() WHERE ReviewerToldAt IS NULL');
END
GO
