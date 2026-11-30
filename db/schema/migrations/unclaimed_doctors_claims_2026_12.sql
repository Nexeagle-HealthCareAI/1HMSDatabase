-- 2026-12: Claim and join 1HMS for unclaimed doctors (claude/unclaimed-doctors-plan.md). A doctor, or the clinic's staff, claims
-- an unclaimed profile on Doctor Dekho: a WhatsApp code goes only to the clinic's mobile number already on file (never one typed
-- in; with only a landline, staff call instead), the registration number is compared with ours, and staff approve in the CMS.
-- Safe to run more than once. Run after unclaimed_doctors_2026_11.sql and BEFORE deploying the API.
-- Rollback: db/rollback/rollback_unclaimed_doctors_claims_2026_12.sql.
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.DoctorClaims','U') IS NULL
BEGIN
  CREATE TABLE dbo.DoctorClaims
  (
    ClaimId              UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DCl_Id DEFAULT NEWSEQUENTIALID(),
    DoctorId             UNIQUEIDENTIFIER NOT NULL,
    ClaimantName         NVARCHAR(150)    NOT NULL,
    ClaimantRole         NVARCHAR(12)     NOT NULL,          -- doctor, clinic_staff
    RegistrationNumber   NVARCHAR(50)     NULL,
    RegistrationCouncil  NVARCHAR(100)    NULL,
    RegistrationMatches  BIT              NULL,              -- null: we have no number on file to compare
    Corrections          NVARCHAR(1000)   NULL,
    WantsOneHms          BIT              NOT NULL CONSTRAINT DF_DCl_WantsOneHms DEFAULT (0),
    CodeSentTo           NVARCHAR(16)     NULL,              -- the clinic number the code went to (from our record)
    CodeHash             CHAR(64)         NULL,
    CodeExpiresAt        DATETIME2(3)     NULL,
    CodeAttempts         INT              NOT NULL CONSTRAINT DF_DCl_Attempts DEFAULT (0),
    CodeSends            INT              NOT NULL CONSTRAINT DF_DCl_Sends DEFAULT (0),
    CodeVerifiedAt       DATETIME2(3)     NULL,
    RequestLinksConsent  BIT              NOT NULL CONSTRAINT DF_DCl_Consent DEFAULT (0),
    ConsentText          NVARCHAR(500)    NULL,
    [Status]             NVARCHAR(16)     NOT NULL CONSTRAINT DF_DCl_Status DEFAULT 'code_sent',
    ReviewedBy           NVARCHAR(100)    NULL,
    ReviewedAt           DATETIME2(3)     NULL,
    ReviewNote           NVARCHAR(500)    NULL,
    OneHmsStatus         NVARCHAR(16)     NULL,              -- interested, demo_booked, joined, not_now
    CreatedAt            DATETIME2(3)     NOT NULL CONSTRAINT DF_DCl_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt            DATETIME2(3)     NOT NULL CONSTRAINT DF_DCl_UpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_DoctorClaims PRIMARY KEY CLUSTERED (ClaimId),
    CONSTRAINT FK_DCl_Doctor FOREIGN KEY (DoctorId) REFERENCES dbo.UnclaimedDoctors (DoctorId),
    CONSTRAINT CK_DCl_Role   CHECK (ClaimantRole IN ('doctor','clinic_staff')),
    CONSTRAINT CK_DCl_Status CHECK ([Status] IN ('code_sent','needs_call','verified','approved','rejected','expired')),
    CONSTRAINT CK_DCl_OneHms CHECK (OneHmsStatus IS NULL OR OneHmsStatus IN ('interested','demo_booked','joined','not_now'))
  );
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_DCl_Status' AND object_id=OBJECT_ID('dbo.DoctorClaims'))
  CREATE INDEX IX_DCl_Status ON dbo.DoctorClaims ([Status], CreatedAt) INCLUDE (DoctorId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_DCl_Doctor' AND object_id=OBJECT_ID('dbo.DoctorClaims'))
  CREATE INDEX IX_DCl_Doctor ON dbo.DoctorClaims (DoctorId, CreatedAt);
GO

-- The profile was confirmed by its doctor or clinic: the "not yet claimed" notice comes off.
IF COL_LENGTH('dbo.UnclaimedDoctors','OwnerVerifiedAt') IS NULL
  ALTER TABLE dbo.UnclaimedDoctors ADD OwnerVerifiedAt DATETIME2(3) NULL;
GO
IF COL_LENGTH('dbo.UnclaimedDoctors','OwnerClaimId') IS NULL
  ALTER TABLE dbo.UnclaimedDoctors ADD OwnerClaimId UNIQUEIDENTIFIER NULL;
GO

PRINT 'unclaimed_doctors_claims_2026_12: ready';
GO
