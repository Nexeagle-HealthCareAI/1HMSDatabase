-- =============================================================================
-- Migration: Health Wiki, part 23 - the team can take a reader's comment down.
-- Description: dbo.HealthArticleReaderComment gains TakenDownAt, TakenDownBy and TakenDownReason. A comment (or a reply) with
--              TakenDownAt set is no longer shown to readers; the row, who took it down and why are kept. Only the NexEagle
--              team does this, from the CMS; clearing the three columns puts the comment back.
--              Three new nullable columns: no existing data is touched. Requires part 22. Guarded and idempotent.
--              Run this BEFORE the API that reads these.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticleReaderComment', 'U') IS NULL
    THROW 51000, 'Run health_wiki_22_reader_comments.sql before health_wiki_23_reader_comment_take_down.sql', 1;
GO

IF COL_LENGTH('dbo.HealthArticleReaderComment', 'TakenDownAt') IS NULL
    ALTER TABLE dbo.HealthArticleReaderComment ADD TakenDownAt DATETIME2(3) NULL;
GO
IF COL_LENGTH('dbo.HealthArticleReaderComment', 'TakenDownBy') IS NULL
    ALTER TABLE dbo.HealthArticleReaderComment ADD TakenDownBy NVARCHAR(120) NULL;
GO
IF COL_LENGTH('dbo.HealthArticleReaderComment', 'TakenDownReason') IS NULL
    ALTER TABLE dbo.HealthArticleReaderComment ADD TakenDownReason NVARCHAR(300) NULL;
GO
