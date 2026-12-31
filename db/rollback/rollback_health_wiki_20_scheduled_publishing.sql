-- Reverses health_wiki_20_scheduled_publishing.sql. The column is dropped.
-- CAREFUL: an approved article that was waiting for its date becomes visible to readers at once, because nothing holds it back any more.
-- Run this only AFTER the API that reads this column has been rolled back.
IF COL_LENGTH('dbo.HealthArticle', 'ScheduledFor') IS NOT NULL
    ALTER TABLE dbo.HealthArticle DROP COLUMN ScheduledFor;
GO
