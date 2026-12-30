-- =============================================================================
-- Migration: Health Wiki, part 14 - links on a contributor's public profile.
-- Description: A writer's public page on Doctor Dekho shows who they are: photo, bio and, for a verified person, links to their
--              LinkedIn, ORCID, Google Scholar and website. Photo and bio are already on dbo.HealthWikiContributor; this adds the four
--              links. The API checks each one when it is saved (https only, on the site it names; an ORCID iD with a valid check digit),
--              and shows them to readers only for a verified contributor.
--              All four are NULL for every existing row. No data is touched.
--              Requires part 1. Guarded and idempotent. Run this BEFORE the API that reads these columns.
-- =============================================================================
IF OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL
    THROW 51000, 'health_wiki_01_contributor_tables.sql must run before health_wiki_14_public_profile_links.sql', 1;
GO

IF COL_LENGTH('dbo.HealthWikiContributor', 'LinkedInUrl') IS NULL
    ALTER TABLE dbo.HealthWikiContributor ADD LinkedInUrl NVARCHAR(300) NULL;
GO
-- The bare iD, e.g. 0000-0002-1825-0097 (19 characters).
IF COL_LENGTH('dbo.HealthWikiContributor', 'OrcidId') IS NULL
    ALTER TABLE dbo.HealthWikiContributor ADD OrcidId NVARCHAR(19) NULL;
GO
IF COL_LENGTH('dbo.HealthWikiContributor', 'ScholarUrl') IS NULL
    ALTER TABLE dbo.HealthWikiContributor ADD ScholarUrl NVARCHAR(300) NULL;
GO
IF COL_LENGTH('dbo.HealthWikiContributor', 'WebsiteUrl') IS NULL
    ALTER TABLE dbo.HealthWikiContributor ADD WebsiteUrl NVARCHAR(300) NULL;
GO
