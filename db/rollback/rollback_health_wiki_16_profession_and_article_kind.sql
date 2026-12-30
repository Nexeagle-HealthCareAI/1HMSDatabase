-- Reverses health_wiki_16_profession_and_article_kind.sql. Both columns are dropped, and what writers chose in them is lost.
-- Run this only AFTER the API that reads these columns has been rolled back.
IF COL_LENGTH('dbo.HealthWikiContributor', 'Profession') IS NOT NULL
    ALTER TABLE dbo.HealthWikiContributor DROP COLUMN Profession;
GO
IF COL_LENGTH('dbo.HealthArticle', 'Kind') IS NOT NULL
    ALTER TABLE dbo.HealthArticle DROP COLUMN Kind;
GO
