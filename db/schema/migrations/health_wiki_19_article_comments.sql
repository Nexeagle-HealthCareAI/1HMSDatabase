-- =============================================================================
-- Migration: Health Wiki, part 19 - working comments on an article.
-- Description: dbo.HealthArticleComment: notes from the people working on an article (its author, accepted co-authors, its reviewer),
--              usually about one sentence, whose words are kept in Quote. Never shown to readers. ResolvedAt marks one done.
--              A new table only: no existing data is touched. Requires parts 1 and 2. Guarded and idempotent.
--              Run this BEFORE the API that reads this table.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticle', 'U') IS NULL OR OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL
    THROW 51000, 'The HealthArticle and HealthWikiContributor tables must exist before health_wiki_19_article_comments.sql', 1;
GO

IF OBJECT_ID('dbo.HealthArticleComment', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HealthArticleComment (
        CommentId                UNIQUEIDENTIFIER NOT NULL,
        ArticleId                UNIQUEIDENTIFIER NOT NULL,
        ContributorId            UNIQUEIDENTIFIER NOT NULL,
        Quote                    NVARCHAR(500)    NULL,
        Body                     NVARCHAR(2000)   NOT NULL,
        CreatedAt                DATETIME2(3)     NOT NULL CONSTRAINT DF_HWComment_CreatedAt DEFAULT SYSUTCDATETIME(),
        ResolvedAt               DATETIME2(3)     NULL,
        ResolvedByContributorId  UNIQUEIDENTIFIER NULL,
        CONSTRAINT PK_HWComment PRIMARY KEY NONCLUSTERED (CommentId),
        CONSTRAINT FK_HWComment_Article FOREIGN KEY (ArticleId) REFERENCES dbo.HealthArticle(ArticleId),
        CONSTRAINT FK_HWComment_Contributor FOREIGN KEY (ContributorId) REFERENCES dbo.HealthWikiContributor(ContributorId)
    );
END
GO

-- An article's comments, open ones first.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWComment_Article' AND object_id = OBJECT_ID('dbo.HealthArticleComment'))
    CREATE CLUSTERED INDEX IX_HWComment_Article ON dbo.HealthArticleComment (ArticleId, CreatedAt);
GO
