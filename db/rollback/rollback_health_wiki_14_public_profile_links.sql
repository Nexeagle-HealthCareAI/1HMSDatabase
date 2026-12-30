-- Reverses health_wiki_14_public_profile_links.sql. The four profile links are dropped, and what contributors typed into them is lost.
-- Run this only AFTER the API that reads these columns has been rolled back.
IF COL_LENGTH('dbo.HealthWikiContributor', 'LinkedInUrl') IS NOT NULL
    ALTER TABLE dbo.HealthWikiContributor DROP COLUMN LinkedInUrl;
GO
IF COL_LENGTH('dbo.HealthWikiContributor', 'OrcidId') IS NOT NULL
    ALTER TABLE dbo.HealthWikiContributor DROP COLUMN OrcidId;
GO
IF COL_LENGTH('dbo.HealthWikiContributor', 'ScholarUrl') IS NOT NULL
    ALTER TABLE dbo.HealthWikiContributor DROP COLUMN ScholarUrl;
GO
IF COL_LENGTH('dbo.HealthWikiContributor', 'WebsiteUrl') IS NOT NULL
    ALTER TABLE dbo.HealthWikiContributor DROP COLUMN WebsiteUrl;
GO
