-- =============================================================================
-- Migration: Health Wiki, part 15 - an article's topics.
-- Description: A writer picks up to three topics for an article (for example digital-health, abdm). Doctor Dekho shows them on the
--              article and lists every article of a topic on that topic's page. They are stored on dbo.HealthArticle as slugs joined
--              by commas: at most three of 40 characters each, so 130 is enough. The API checks them when the article is saved.
--              NULL for every existing row. No data is touched.
--              Requires part 2. Guarded and idempotent. Run this BEFORE the API that reads this column.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticle', 'U') IS NULL
    THROW 51000, 'The HealthArticle table must exist before health_wiki_15_article_topics.sql', 1;
GO

IF COL_LENGTH('dbo.HealthArticle', 'Tags') IS NULL
    ALTER TABLE dbo.HealthArticle ADD Tags NVARCHAR(130) NULL;
GO
