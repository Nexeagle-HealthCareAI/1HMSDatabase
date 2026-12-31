-- Reverses health_wiki_21_followers.sql. Every follower is lost: readers would have to follow again.
-- Run this only AFTER the API that reads these has been rolled back.
IF COL_LENGTH('dbo.HealthArticle', 'FollowersNotifiedAt') IS NOT NULL
    ALTER TABLE dbo.HealthArticle DROP COLUMN FollowersNotifiedAt;
GO
IF OBJECT_ID('dbo.HealthWikiFollower', 'U') IS NOT NULL
    DROP TABLE dbo.HealthWikiFollower;
GO
