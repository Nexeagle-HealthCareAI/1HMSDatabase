-- Reverses health_wiki_18_co_authors.sql. The table is dropped, and every co-author and invitation is lost.
-- Run this only AFTER the API that reads this table has been rolled back.
IF OBJECT_ID('dbo.HealthArticleCoAuthor', 'U') IS NOT NULL
    DROP TABLE dbo.HealthArticleCoAuthor;
GO
