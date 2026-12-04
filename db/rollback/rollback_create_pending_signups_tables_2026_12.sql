-- Rollback for db/schema/migrations/create_pending_signups_tables_2026_12.sql.
IF OBJECT_ID('dbo.JobSettings', 'U') IS NOT NULL
BEGIN
    DELETE FROM dbo.JobSettings WHERE JobName = N'PurgePendingSignups';
END
GO
-- Only pending sign-up codes are lost (no user data lives in these tables). Deploy the API without /auth/signup/* first.
IF OBJECT_ID('dbo.PendingSignupSends', 'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.PendingSignupSends;
END
GO
IF OBJECT_ID('dbo.PendingSignups', 'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.PendingSignups;
END
GO
