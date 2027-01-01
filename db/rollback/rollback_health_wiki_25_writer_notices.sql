-- Reverses health_wiki_25_writer_notices.sql. The record of who was already told by email is lost; nothing readers see changes.
-- Run this only AFTER the API that reads these has been rolled back.
IF COL_LENGTH('dbo.HealthArticleTranslation', 'ReviewerToldAt') IS NOT NULL
    ALTER TABLE dbo.HealthArticleTranslation DROP COLUMN ReviewerToldAt;
GO
IF COL_LENGTH('dbo.HealthArticleReaderComment', 'AuthorToldAt') IS NOT NULL
    ALTER TABLE dbo.HealthArticleReaderComment DROP COLUMN AuthorToldAt;
GO
