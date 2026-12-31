-- Reverses health_wiki_17_email_sign_in.sql. Run this only AFTER the API that reads these columns has been rolled back.
-- People who joined by email keep their rows but can no longer sign in (they have no mobile number). Codes sent by email are
-- deleted, because ContributorOtp.Mobile becomes NOT NULL again; they last ten minutes, so nothing of value is lost.
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HWOtp_Target' AND parent_object_id = OBJECT_ID('dbo.ContributorOtp'))
    ALTER TABLE dbo.ContributorOtp DROP CONSTRAINT CK_HWOtp_Target;
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWOtp_Email' AND object_id = OBJECT_ID('dbo.ContributorOtp'))
    DROP INDEX IX_HWOtp_Email ON dbo.ContributorOtp;
GO
IF COL_LENGTH('dbo.ContributorOtp', 'Email') IS NOT NULL
BEGIN
    EXEC('DELETE FROM dbo.ContributorOtp WHERE Mobile IS NULL');
    ALTER TABLE dbo.ContributorOtp DROP COLUMN Email;
END
GO
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.ContributorOtp') AND name = 'Mobile' AND is_nullable = 1)
BEGIN
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWOtp_Mobile' AND object_id = OBJECT_ID('dbo.ContributorOtp'))
        DROP INDEX IX_HWOtp_Mobile ON dbo.ContributorOtp;
    ALTER TABLE dbo.ContributorOtp ALTER COLUMN Mobile NVARCHAR(16) NOT NULL;
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWOtp_Mobile' AND object_id = OBJECT_ID('dbo.ContributorOtp'))
    CREATE INDEX IX_HWOtp_Mobile ON dbo.ContributorOtp (Mobile, CreatedAt DESC);
GO
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HWContributor_LoginEmail' AND object_id = OBJECT_ID('dbo.HealthWikiContributor'))
    DROP INDEX UX_HWContributor_LoginEmail ON dbo.HealthWikiContributor;
GO
IF COL_LENGTH('dbo.HealthWikiContributor', 'LoginEmail') IS NOT NULL
    ALTER TABLE dbo.HealthWikiContributor DROP COLUMN LoginEmail;
GO
