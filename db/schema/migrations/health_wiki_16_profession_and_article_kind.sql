-- =============================================================================
-- Migration: Health Wiki, part 16 - a writer's profession and a sector update's kind.
-- Description: 1. dbo.HealthWikiContributor.Profession: what a writer or health worker is, shown with their name: RESEARCHER, ENGINEER,
--                 FOUNDER_EXECUTIVE, POLICY, JOURNALIST, STUDENT or OTHER. NULL for doctors and for everyone who joined before.
--              2. dbo.HealthArticle.Kind: the kind of sector update: ANALYSIS, OPINION, RESEARCH, CASE_STUDY or ENGINEERING.
--                 NULL for medical articles and for every existing article.
--              The API checks both values when they are saved, so there is no CHECK constraint to change when a value is added.
--              No data is touched. Requires parts 1 and 2. Guarded and idempotent. Run this BEFORE the API that reads these columns.
-- =============================================================================
IF OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL OR OBJECT_ID('dbo.HealthArticle', 'U') IS NULL
    THROW 51000, 'The HealthWikiContributor and HealthArticle tables must exist before health_wiki_16_profession_and_article_kind.sql', 1;
GO

IF COL_LENGTH('dbo.HealthWikiContributor', 'Profession') IS NULL
    ALTER TABLE dbo.HealthWikiContributor ADD Profession NVARCHAR(30) NULL;
GO
IF COL_LENGTH('dbo.HealthArticle', 'Kind') IS NULL
    ALTER TABLE dbo.HealthArticle ADD Kind NVARCHAR(30) NULL;
GO
