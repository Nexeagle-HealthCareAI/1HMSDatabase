-- Reverses health_wiki_15_article_topics.sql. The topics column is dropped, and the topics writers chose are lost.
-- Run this only AFTER the API that reads this column has been rolled back.
IF COL_LENGTH('dbo.HealthArticle', 'Tags') IS NOT NULL
    ALTER TABLE dbo.HealthArticle DROP COLUMN Tags;
GO
