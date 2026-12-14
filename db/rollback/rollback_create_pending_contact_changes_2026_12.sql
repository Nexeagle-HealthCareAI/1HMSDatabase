-- Rollback for db/schema/migrations/create_pending_contact_changes_2026_12.sql.
-- Deploy the API without /user/contact-change/* first. Pending codes are lost; the change log (history of old/new numbers) is lost too.
IF OBJECT_ID('dbo.PendingContactChanges', 'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.PendingContactChanges;
END
GO
IF OBJECT_ID('dbo.UserContactChangeLog', 'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.UserContactChangeLog;
END
GO
