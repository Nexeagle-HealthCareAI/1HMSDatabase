-- =============================================================================
-- Migration: Health Wiki, part 24 - an article in a second language (Hindi).
-- Description: dbo.HealthArticleTranslation: one row for an article and a language. Title, Description and Content are the working
--              copy its writers are editing (Status DRAFT, IN_REVIEW or PUBLISHED); LiveTitle, LiveDescription and LiveContent are
--              what readers see, copied from the working copy when it is approved, so a live version stays up while it is being
--              changed. LiveSourceHash is a hash of the English title, description and content the live version was checked
--              against: when the English changes, the hash no longer matches and the page says the version is out of date.
--              MachineDraftedAt: when a machine translation last filled the working copy.
--              A new table: no existing data is touched. Requires parts 1 and 2. Guarded and idempotent.
--              Run this BEFORE the API that reads it.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticle', 'U') IS NULL OR OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL
    THROW 51000, 'The HealthArticle and HealthWikiContributor tables must exist before health_wiki_24_hindi_versions.sql', 1;
GO

IF OBJECT_ID('dbo.HealthArticleTranslation', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HealthArticleTranslation (
        ArticleId               UNIQUEIDENTIFIER NOT NULL,
        Lang                    VARCHAR(5)       NOT NULL,
        Title                   NVARCHAR(300)    NOT NULL,
        [Description]           NVARCHAR(1000)   NULL,
        Content                 NVARCHAR(MAX)    NOT NULL,
        Status                  VARCHAR(12)      NOT NULL CONSTRAINT DF_HWTranslation_Status DEFAULT 'DRAFT',
        MachineDraftedAt        DATETIME2(3)     NULL,
        ReviewerNote            NVARCHAR(1000)   NULL,
        SubmittedAt             DATETIME2(3)     NULL,
        UpdatedAt               DATETIME2(3)     NOT NULL CONSTRAINT DF_HWTranslation_UpdatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedByContributorId  UNIQUEIDENTIFIER NULL,
        LiveTitle               NVARCHAR(300)    NULL,
        LiveDescription         NVARCHAR(1000)   NULL,
        LiveContent             NVARCHAR(MAX)    NULL,
        LiveSourceHash          CHAR(64)         NULL,
        PublishedAt             DATETIME2(3)     NULL,
        ApprovedByName          NVARCHAR(200)    NULL,
        CONSTRAINT PK_HWTranslation PRIMARY KEY (ArticleId, Lang),
        CONSTRAINT FK_HWTranslation_Article FOREIGN KEY (ArticleId) REFERENCES dbo.HealthArticle(ArticleId),
        CONSTRAINT FK_HWTranslation_UpdatedBy FOREIGN KEY (UpdatedByContributorId) REFERENCES dbo.HealthWikiContributor(ContributorId),
        CONSTRAINT CK_HWTranslation_Status CHECK (Status IN ('DRAFT', 'IN_REVIEW', 'PUBLISHED')),
        CONSTRAINT CK_HWTranslation_Lang CHECK (Lang IN ('hi'))
    );
END
GO

-- What is waiting for a reviewing doctor.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWTranslation_Status' AND object_id = OBJECT_ID('dbo.HealthArticleTranslation'))
    CREATE INDEX IX_HWTranslation_Status ON dbo.HealthArticleTranslation (Status) INCLUDE (SubmittedAt);
GO
