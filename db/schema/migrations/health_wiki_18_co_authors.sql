-- =============================================================================
-- Migration: Health Wiki, part 18 - co-authors.
-- Description: dbo.HealthArticleCoAuthor: the other writers of an article. The author invites a verified contributor (Status INVITED);
--              the person accepts or declines. Only ACCEPTED rows are shown to readers, so nobody's name can be put on an article
--              without their say. One row per article and person; removing a co-author deletes the row.
--              A new table only: no existing data is touched. Requires parts 1 and 2. Guarded and idempotent.
--              Run this BEFORE the API that reads this table.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticle', 'U') IS NULL OR OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL
    THROW 51000, 'The HealthArticle and HealthWikiContributor tables must exist before health_wiki_18_co_authors.sql', 1;
GO

IF OBJECT_ID('dbo.HealthArticleCoAuthor', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HealthArticleCoAuthor (
        ArticleId      UNIQUEIDENTIFIER NOT NULL,
        ContributorId  UNIQUEIDENTIFIER NOT NULL,
        Status         NVARCHAR(10)     NOT NULL CONSTRAINT DF_HWCoAuthor_Status DEFAULT 'INVITED',
        InvitedAt      DATETIME2(3)     NOT NULL CONSTRAINT DF_HWCoAuthor_InvitedAt DEFAULT SYSUTCDATETIME(),
        RespondedAt    DATETIME2(3)     NULL,
        CONSTRAINT PK_HWCoAuthor PRIMARY KEY CLUSTERED (ArticleId, ContributorId),
        CONSTRAINT FK_HWCoAuthor_Article FOREIGN KEY (ArticleId) REFERENCES dbo.HealthArticle(ArticleId),
        CONSTRAINT FK_HWCoAuthor_Contributor FOREIGN KEY (ContributorId) REFERENCES dbo.HealthWikiContributor(ContributorId),
        CONSTRAINT CK_HWCoAuthor_Status CHECK (Status IN ('INVITED', 'ACCEPTED', 'DECLINED'))
    );
END
GO

-- "Invitations waiting for me", and a person's co-written articles.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWCoAuthor_Contributor' AND object_id = OBJECT_ID('dbo.HealthArticleCoAuthor'))
    CREATE INDEX IX_HWCoAuthor_Contributor ON dbo.HealthArticleCoAuthor (ContributorId, Status);
GO
