-- =============================================================================
-- Migration: Health Wiki, part 22 - readers' comments on a live article.
-- Description: dbo.HealthArticleReaderComment: what a reader wrote under an article, with the name they gave. No account and no
--              contact detail is kept; VisitorKeyHash is a keyed hash of the anonymous cookie id, used only to limit how often one
--              visitor posts. Status is VISIBLE, or HELD when the words check stopped it until a moderator allows it. A comment is
--              never deleted or hidden once visible. A row with ParentCommentId is a reply from the article's author, a co-author
--              or its reviewing doctor (ContributorId says who).
--              dbo.HealthArticleReaderCommentReport: one row per visitor who reported a comment.
--              dbo.HealthArticle.CommentsOff: the author switched comments off for the article.
--              New tables and one new column: no existing data is touched. Requires parts 1 and 2. Guarded and idempotent.
--              Run this BEFORE the API that reads these.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticle', 'U') IS NULL OR OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL
    THROW 51000, 'The HealthArticle and HealthWikiContributor tables must exist before health_wiki_22_reader_comments.sql', 1;
GO

IF OBJECT_ID('dbo.HealthArticleReaderComment', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HealthArticleReaderComment (
        CommentId          UNIQUEIDENTIFIER NOT NULL,
        ArticleId          UNIQUEIDENTIFIER NOT NULL,
        ParentCommentId    UNIQUEIDENTIFIER NULL,
        AuthorName         NVARCHAR(60)     NOT NULL,
        ContributorId      UNIQUEIDENTIFIER NULL,
        VisitorKeyHash     CHAR(64)         NULL,
        Body               NVARCHAR(1000)   NOT NULL,
        Status             VARCHAR(10)      NOT NULL CONSTRAINT DF_HWReaderComment_Status DEFAULT 'VISIBLE',
        ReportCount        INT              NOT NULL CONSTRAINT DF_HWReaderComment_ReportCount DEFAULT 0,
        -- Reports a moderator has already looked at. ReportCount above this means there is something new to look at.
        ReportsSeen        INT              NOT NULL CONSTRAINT DF_HWReaderComment_ReportsSeen DEFAULT 0,
        CreatedAt          DATETIME2(3)     NOT NULL CONSTRAINT DF_HWReaderComment_CreatedAt DEFAULT SYSUTCDATETIME(),
        AllowedAt          DATETIME2(3)     NULL,
        AllowedBy          NVARCHAR(120)    NULL,
        CONSTRAINT PK_HWReaderComment PRIMARY KEY NONCLUSTERED (CommentId),
        CONSTRAINT FK_HWReaderComment_Article FOREIGN KEY (ArticleId) REFERENCES dbo.HealthArticle(ArticleId),
        CONSTRAINT FK_HWReaderComment_Parent FOREIGN KEY (ParentCommentId) REFERENCES dbo.HealthArticleReaderComment(CommentId),
        CONSTRAINT FK_HWReaderComment_Contributor FOREIGN KEY (ContributorId) REFERENCES dbo.HealthWikiContributor(ContributorId),
        CONSTRAINT CK_HWReaderComment_Status CHECK (Status IN ('VISIBLE', 'HELD'))
    );
END
GO

-- An article's comments in the order they were written.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWReaderComment_Article' AND object_id = OBJECT_ID('dbo.HealthArticleReaderComment'))
    CREATE CLUSTERED INDEX IX_HWReaderComment_Article ON dbo.HealthArticleReaderComment (ArticleId, CreatedAt);
GO
-- How much one visitor has posted lately.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWReaderComment_Visitor' AND object_id = OBJECT_ID('dbo.HealthArticleReaderComment'))
    CREATE INDEX IX_HWReaderComment_Visitor ON dbo.HealthArticleReaderComment (VisitorKeyHash, CreatedAt);
GO

IF OBJECT_ID('dbo.HealthArticleReaderCommentReport', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HealthArticleReaderCommentReport (
        CommentId       UNIQUEIDENTIFIER NOT NULL,
        VisitorKeyHash  CHAR(64)         NOT NULL,
        CreatedAt       DATETIME2(3)     NOT NULL CONSTRAINT DF_HWReaderCommentReport_CreatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_HWReaderCommentReport PRIMARY KEY (CommentId, VisitorKeyHash),
        CONSTRAINT FK_HWReaderCommentReport_Comment FOREIGN KEY (CommentId) REFERENCES dbo.HealthArticleReaderComment(CommentId)
    );
END
GO

IF COL_LENGTH('dbo.HealthArticle', 'CommentsOff') IS NULL
    ALTER TABLE dbo.HealthArticle ADD CommentsOff BIT NOT NULL CONSTRAINT DF_HealthArticle_CommentsOff DEFAULT 0;
GO
