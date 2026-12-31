-- =============================================================================
-- Migration: Health Wiki, part 17 - signing in by email.
-- Description: A contributor may join and sign in with a code sent to their email, with no mobile number.
--              1. dbo.HealthWikiContributor.LoginEmail: the email the person signs in with, proven by a code. Lower case, unique.
--                 It is separate from the existing Email column, which the team may have typed in and nobody has proven, so that
--                 column can never open anyone's account. NULL for every existing row.
--              2. dbo.ContributorOtp.Email: the address a code was sent to. Mobile becomes NULLable there: a code belongs to a number
--                 or to an email, never both and never neither (CK_HWOtp_Target). The existing check on the shape of Mobile stays
--                 (a NULL passes it). The index on Mobile is dropped and recreated around the column change.
--              No data is touched. Requires parts 1 and 12. Guarded and idempotent. Run this BEFORE the API that reads these columns.
-- =============================================================================
IF OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL OR OBJECT_ID('dbo.ContributorOtp', 'U') IS NULL
    THROW 51000, 'health_wiki_01_contributor_tables.sql must run before health_wiki_17_email_sign_in.sql', 1;
GO

IF COL_LENGTH('dbo.HealthWikiContributor', 'LoginEmail') IS NULL
    ALTER TABLE dbo.HealthWikiContributor ADD LoginEmail NVARCHAR(200) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HWContributor_LoginEmail' AND object_id = OBJECT_ID('dbo.HealthWikiContributor'))
    CREATE UNIQUE INDEX UX_HWContributor_LoginEmail ON dbo.HealthWikiContributor (LoginEmail) WHERE LoginEmail IS NOT NULL;
GO

IF COL_LENGTH('dbo.ContributorOtp', 'Email') IS NULL
    ALTER TABLE dbo.ContributorOtp ADD Email NVARCHAR(200) NULL;
GO
-- Mobile: NOT NULL -> NULL. The index on it has to go first and comes back straight after.
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.ContributorOtp') AND name = 'Mobile' AND is_nullable = 0)
BEGIN
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWOtp_Mobile' AND object_id = OBJECT_ID('dbo.ContributorOtp'))
        DROP INDEX IX_HWOtp_Mobile ON dbo.ContributorOtp;
    ALTER TABLE dbo.ContributorOtp ALTER COLUMN Mobile NVARCHAR(16) NULL;
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWOtp_Mobile' AND object_id = OBJECT_ID('dbo.ContributorOtp'))
    CREATE INDEX IX_HWOtp_Mobile ON dbo.ContributorOtp (Mobile, CreatedAt DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HWOtp_Email' AND object_id = OBJECT_ID('dbo.ContributorOtp'))
    CREATE INDEX IX_HWOtp_Email ON dbo.ContributorOtp (Email, CreatedAt DESC) WHERE Email IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HWOtp_Target' AND parent_object_id = OBJECT_ID('dbo.ContributorOtp'))
    ALTER TABLE dbo.ContributorOtp ADD CONSTRAINT CK_HWOtp_Target CHECK (
        (Mobile IS NOT NULL AND Email IS NULL) OR (Mobile IS NULL AND Email IS NOT NULL));
GO
