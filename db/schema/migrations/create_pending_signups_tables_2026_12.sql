-- 2026-12: Sign-up option A (decision B26). The account is created only at the last step, so the mobile-number check
-- before it needs a place to keep the code that is not a user row. One row per mobile number being verified, plus one
-- row per code sent (for the 5-per-10-minutes cap, the 30-second gap and the daily ceiling).
-- No user data: only the number, the code (masked when masking is on) and counters.
-- Safe to run more than once. Run BEFORE deploying the API that has /auth/signup/*.
-- Rollback: db/rollback/rollback_create_pending_signups_tables_2026_12.sql.
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.PendingSignups','U') IS NULL
BEGIN
  CREATE TABLE dbo.PendingSignups
  (
    MobileNumber    NVARCHAR(20)     NOT NULL,                 -- the number being verified (10 digits as typed on the page)
    OtpHash         NVARCHAR(100)    NULL,                     -- the code, stored the way UserAuth.Otp is (masked when masking is on)
    OtpExpireAt     DATETIME2(3)     NULL,                     -- 3 minutes after sending
    IsOtpUsed       BIT              NOT NULL CONSTRAINT DF_PSg_IsOtpUsed DEFAULT (0),
    FailedAttempts  INT              NOT NULL CONSTRAINT DF_PSg_Failed DEFAULT (0),
    IsLocked        BIT              NOT NULL CONSTRAINT DF_PSg_Locked DEFAULT (0),   -- 5 wrong guesses; a new code clears it
    VerifiedAt      DATETIME2(3)     NULL,                     -- set when the code is right
    TokenId         UNIQUEIDENTIFIER NULL,                     -- id of the signup token issued at VerifiedAt; makes it single-use
    CreatedAt       DATETIME2(3)     NOT NULL CONSTRAINT DF_PSg_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt       DATETIME2(3)     NOT NULL CONSTRAINT DF_PSg_UpdatedAt DEFAULT SYSUTCDATETIME(),  -- last activity; the night job purges on this

    CONSTRAINT PK_PendingSignups PRIMARY KEY CLUSTERED (MobileNumber)
  );
END
GO

IF OBJECT_ID('dbo.PendingSignupSends','U') IS NULL
BEGIN
  CREATE TABLE dbo.PendingSignupSends
  (
    SendId        BIGINT IDENTITY(1,1) NOT NULL,
    MobileNumber  NVARCHAR(20)     NOT NULL,
    SentAt        DATETIME2(3)     NOT NULL CONSTRAINT DF_PSS_SentAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_PendingSignupSends PRIMARY KEY CLUSTERED (SendId),
    CONSTRAINT FK_PSS_PendingSignups FOREIGN KEY (MobileNumber) REFERENCES dbo.PendingSignups (MobileNumber) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_PSS_Mobile_SentAt' AND object_id=OBJECT_ID('dbo.PendingSignupSends'))
  CREATE INDEX IX_PSS_Mobile_SentAt ON dbo.PendingSignupSends (MobileNumber, SentAt);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_PSg_UpdatedAt' AND object_id=OBJECT_ID('dbo.PendingSignups'))
  CREATE INDEX IX_PSg_UpdatedAt ON dbo.PendingSignups (UpdatedAt);   -- for the night job's purge
GO

-- The night job (1HMSNightJob, step PurgePendingSignups) deletes rows with no activity for a day. It is switched on here (IsActive = 1),
-- unlike the opt-in jobs, because it removes only expired codes and holds no user data. Turn it off with:
--   UPDATE dbo.JobSettings SET IsActive = 0 WHERE JobName = 'PurgePendingSignups';
IF OBJECT_ID('dbo.JobSettings', 'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM dbo.JobSettings WHERE JobName = N'PurgePendingSignups')
BEGIN
    INSERT INTO dbo.JobSettings (JobName, IsActive, LastExecutionDateUTC)
    VALUES (N'PurgePendingSignups', 1, CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'India Standard Time' AS DATETIME2(3)));
END
GO
