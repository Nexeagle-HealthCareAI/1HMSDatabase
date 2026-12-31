-- Reverses health_wiki_19_article_comments.sql. The table is dropped, and every working comment is lost.
-- Run this only AFTER the API that reads this table has been rolled back.
IF OBJECT_ID('dbo.HealthArticleComment', 'U') IS NOT NULL
    DROP TABLE dbo.HealthArticleComment;
GO
