-- =============================================================================
-- Migration: Health Wiki, part 21 - readers who follow a writer.
-- Description: dbo.HealthWikiFollower: a reader's email address and the writer they asked to hear from. A row starts PENDING and
--              becomes CONFIRMED when the reader opens the link sent to that address; only confirmed rows are ever written to.
--              Unsubscribing deletes the row.
--              dbo.HealthArticle.FollowersNotifiedAt: when the "new article" email went to the writer's followers. Every article
--              that is already live is marked as done here, so that switching this on sends nothing about old articles.
--              Requires parts 1, 2 and 20. Guarded and idempotent. Run this BEFORE the API that reads these.
-- =============================================================================
IF OBJECT_ID('dbo.HealthArticle', 'U') IS NULL OR OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL
    THROW 51000, 'The HealthArticle and HealthWikiContributor tables must exist before health_wiki_21_followers.sql', 1;
GO
IF COL_LENGTH('dbo.HealthArticle', 'ScheduledFor') IS NULL
    THROW 51000, 'Run health_wiki_20_scheduled_publishing.sql before health_wiki_21_followers.sql', 1;
GO

IF OBJECT_ID('dbo.HealthWikiFollower', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HealthWikiFollower (
        FollowerId     UNIQUEIDENTIFIER NOT NULL,
        ContributorId  UNIQUEIDENTIFIER NOT NULL,
        Email          NVARCHAR(254)    NOT NULL,
        Status         VARCHAR(12)      NOT NULL CONSTRAINT DF_HWFollower_Status DEFAULT 'PENDING',
        CreatedAt      DATETIME2(3)     NOT NULL CONSTRAINT DF_HWFollower_CreatedAt DEFAULT SYSUTCDATETIME(),
        ConfirmedAt    DATETIME2(3)     NULL,
        -- When the last "please confirm" email went out, so one address is not sent them over and over.
        LastAskedAt    DATETIME2(3)     NULL,
        CONSTRAINT PK_HWFollower PRIMARY KEY NONCLUSTERED (FollowerId),
        CONSTRAINT FK_HWFollower_Contributor FOREIGN KEY (ContributorId) REFERENCES dbo.HealthWikiContributor(ContributorId),
        CONSTRAINT CK_HWFollower_Status CHECK (Status IN ('PENDING', 'CONFIRMED'))
    );
END
GO

-- One row for a reader and a writer; also the lookup of a writer's followers.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HWFollower_Writer_Email' AND object_id = OBJECT_ID('dbo.HealthWikiFollower'))
    CREATE UNIQUE CLUSTERED INDEX UX_HWFollower_Writer_Email ON dbo.HealthWikiFollower (ContributorId, Email);
GO
-- How many confirmation emails one address has been sent lately.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWFollower_Email' AND object_id = OBJECT_ID('dbo.HealthWikiFollower'))
    CREATE INDEX IX_HWFollower_Email ON dbo.HealthWikiFollower (Email) INCLUDE (Status, LastAskedAt);
GO

IF COL_LENGTH('dbo.HealthArticle', 'FollowersNotifiedAt') IS NULL
BEGIN
    ALTER TABLE dbo.HealthArticle ADD FollowersNotifiedAt DATETIME2(0) NULL;
    -- Everything already live counts as told. Dynamic SQL: the column does not exist when this batch is compiled.
    EXEC sp_executesql N'UPDATE dbo.HealthArticle SET FollowersNotifiedAt = SYSUTCDATETIME()
                         WHERE Status = ''PUBLISHED'' AND (ScheduledFor IS NULL OR ScheduledFor <= SYSUTCDATETIME());';
END
GO
