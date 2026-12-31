-- Reverses health_wiki_22_reader_comments.sql. Every reader comment, reply and report is lost.
-- Run this only AFTER the API that reads these has been rolled back.
IF COL_LENGTH('dbo.HealthArticle', 'CommentsOff') IS NOT NULL
BEGIN
    IF OBJECT_ID('dbo.DF_HealthArticle_CommentsOff', 'D') IS NOT NULL
        ALTER TABLE dbo.HealthArticle DROP CONSTRAINT DF_HealthArticle_CommentsOff;
    ALTER TABLE dbo.HealthArticle DROP COLUMN CommentsOff;
END
GO
IF OBJECT_ID('dbo.HealthArticleReaderCommentReport', 'U') IS NOT NULL
    DROP TABLE dbo.HealthArticleReaderCommentReport;
GO
IF OBJECT_ID('dbo.HealthArticleReaderComment', 'U') IS NOT NULL
    DROP TABLE dbo.HealthArticleReaderComment;
GO
