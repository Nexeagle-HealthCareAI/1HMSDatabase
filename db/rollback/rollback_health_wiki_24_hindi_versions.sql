-- Reverses health_wiki_24_hindi_versions.sql. Every Hindi version, live or in progress, is lost.
-- Run this only AFTER the API that reads it has been rolled back.
IF OBJECT_ID('dbo.HealthArticleTranslation', 'U') IS NOT NULL
    DROP TABLE dbo.HealthArticleTranslation;
GO
