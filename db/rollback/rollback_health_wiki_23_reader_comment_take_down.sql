-- Reverses health_wiki_23_reader_comment_take_down.sql. Every comment that was taken down shows to readers again, and the record of
-- who took it down and why is lost. Run this only AFTER the API that reads these has been rolled back.
IF COL_LENGTH('dbo.HealthArticleReaderComment', 'TakenDownReason') IS NOT NULL
    ALTER TABLE dbo.HealthArticleReaderComment DROP COLUMN TakenDownReason;
GO
IF COL_LENGTH('dbo.HealthArticleReaderComment', 'TakenDownBy') IS NOT NULL
    ALTER TABLE dbo.HealthArticleReaderComment DROP COLUMN TakenDownBy;
GO
IF COL_LENGTH('dbo.HealthArticleReaderComment', 'TakenDownAt') IS NOT NULL
    ALTER TABLE dbo.HealthArticleReaderComment DROP COLUMN TakenDownAt;
GO
