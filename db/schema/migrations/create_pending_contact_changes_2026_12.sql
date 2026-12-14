-- 2026-12: A user changing their OWN sign-in mobile number or e-mail must prove it (PR "own contact change with OTP").
-- The new value is not saved on the user until the code sent to it is entered, plus proof of the current identity:
-- the current password, or - for an account with no password - a code sent to the current mobile number.
--   PendingContactChanges : one row per (user, channel) with the new value, the code(s) (masked when masking is on) and counters.
--                           Overwritten by the next request, deleted when the change is confirmed. No history lives here.
--   UserContactChangeLog  : one row per saved change of a mobile number or e-mail (old value, new value, who, when, how).
-- Safe to run more than once. Run BEFORE deploying the API that has /user/contact-change/*.
-- Rollback: db/rollback/rollback_create_pending_contact_changes_2026_12.sql.
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.PendingContactChanges','U') IS NULL
BEGIN
  CREATE TABLE dbo.PendingContactChanges
  (
    UserId                UNIQUEIDENTIFIER NOT NULL,
    Channel               NVARCHAR(10)     NOT NULL,                 -- 'mobile' or 'email'
    NewValue              NVARCHAR(256)    NOT NULL,                 -- the number or address being verified
    NewOtpHash            NVARCHAR(100)    NULL,                     -- code sent to NewValue
    NewOtpExpireAt        DATETIME2(3)     NULL,                     -- 3 minutes after sending
    CurrentOtpHash        NVARCHAR(100)    NULL,                     -- code sent to the CURRENT mobile; only for an account with no password
    CurrentOtpExpireAt    DATETIME2(3)     NULL,
    FailedAttempts        INT              NOT NULL CONSTRAINT DF_PCC_Failed DEFAULT (0),     -- wrong codes; 5 lock the request until a new one is made
    IsLocked              BIT              NOT NULL CONSTRAINT DF_PCC_Locked DEFAULT (0),
    PasswordFailures      INT              NOT NULL CONSTRAINT DF_PCC_PwdFail DEFAULT (0),    -- wrong current-password attempts
    LockedUntil           DATETIME2(3)     NULL,                     -- set after 5 wrong passwords: no new request until then
    LastSentAt            DATETIME2(3)     NULL,
    SendWindowStart       DATETIME2(3)     NULL,                     -- start of the 10-minute send window
    SendCountInWindow     INT              NOT NULL CONSTRAINT DF_PCC_SendCount DEFAULT (0),
    CreatedAt             DATETIME2(3)     NOT NULL CONSTRAINT DF_PCC_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt             DATETIME2(3)     NOT NULL CONSTRAINT DF_PCC_UpdatedAt DEFAULT SYSUTCDATETIME(),   -- concurrency token

    CONSTRAINT PK_PendingContactChanges PRIMARY KEY CLUSTERED (UserId, Channel),
    CONSTRAINT FK_PCC_Users FOREIGN KEY (UserId) REFERENCES dbo.Users (UserID) ON DELETE CASCADE,
    CONSTRAINT CK_PCC_Channel CHECK (Channel IN (N'mobile', N'email'))
  );
END
GO

IF OBJECT_ID('dbo.UserContactChangeLog','U') IS NULL
BEGIN
  CREATE TABLE dbo.UserContactChangeLog
  (
    LogId       BIGINT IDENTITY(1,1) NOT NULL,
    UserId      UNIQUEIDENTIFIER NOT NULL,                           -- the account whose number or address changed
    Channel     NVARCHAR(10)     NOT NULL,                           -- 'mobile' or 'email'
    OldValue    NVARCHAR(256)    NULL,
    NewValue    NVARCHAR(256)    NULL,
    ChangedBy   UNIQUEIDENTIFIER NOT NULL,                           -- the user who made the change (the account itself, or an admin)
    Method      NVARCHAR(30)     NOT NULL,                           -- 'self-otp' for now; 'admin' when the team edit writes here
    ChangedAt   DATETIME2(3)     NOT NULL CONSTRAINT DF_UCCL_ChangedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_UserContactChangeLog PRIMARY KEY CLUSTERED (LogId)
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_UCCL_User_ChangedAt' AND object_id=OBJECT_ID('dbo.UserContactChangeLog'))
  CREATE INDEX IX_UCCL_User_ChangedAt ON dbo.UserContactChangeLog (UserId, ChangedAt);
GO
