-- 2026-12: End a user's signed-in sessions from the server. Staff sign-in is a stateless JWT (30-day lifetime), so there was no way to
-- sign someone out. One row per user: every token issued BEFORE ValidAfter is refused (checked when a token is validated, see
-- ITokenRevocationService). Written when an admin changes a team member's mobile number or e-mail, so a stolen or old session does not
-- survive the change. A user with no row has no revocation.
-- A separate table (not a column on dbo.Users) so the API keeps working on a database where this has not run yet: the check fails open.
-- Safe to run more than once. Rollback: db/rollback/rollback_create_user_token_revocations_2026_12.sql.
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.UserTokenRevocations','U') IS NULL
BEGIN
  CREATE TABLE dbo.UserTokenRevocations
  (
    UserId      UNIQUEIDENTIFIER NOT NULL,
    ValidAfter  DATETIME2(3)     NOT NULL,   -- tokens issued before this moment (UTC) are refused
    Reason      NVARCHAR(60)     NULL,       -- e.g. 'admin-contact-change'
    RevokedBy   UNIQUEIDENTIFIER NULL,       -- who ended the sessions
    UpdatedAt   DATETIME2(3)     NOT NULL CONSTRAINT DF_UTR_UpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_UserTokenRevocations PRIMARY KEY CLUSTERED (UserId),
    CONSTRAINT FK_UTR_Users FOREIGN KEY (UserId) REFERENCES dbo.Users (UserID) ON DELETE CASCADE
  );
END
GO
