-- 2026-12: NHCX beneficiary verification (phase 6 part 3 of the NHCX integration, NHA nhcx-full skill spec D31).
-- NhcxBiometricAuth: one row per attempt to authenticate a beneficiary against their ABHA through ABDM's biometric service
-- (fingerprint, iris or face), and the user token that results, which the sends to the insurer carry as proof of presence.
-- A row made before admission belongs to the case alone (PatientId null); linking the admission hands it to the patient.
-- PatientId is dbo.Patients' id; no foreign key, so a patient record can still be merged or archived the usual 1HMS way.
-- UserToken and RefreshToken are server only: no screen or API answer ever shows them. Rows are kept as the record of
-- every capture, which the scheme checks against the cycles of a cyclic case.
-- Requires create_nhcx_claims_2026_12.sql. Safe to run more than once. Run BEFORE deploying the API.
-- Rollback: db/rollback/rollback_create_nhcx_biometric_auth_2026_12.sql.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.NhcxBiometricAuth','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxBiometricAuth
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [PatientId] UNIQUEIDENTIFIER NULL,
    [ClaimId] INT NULL,
    [PayerCode] NVARCHAR(100) NOT NULL,
    [Stage] NVARCHAR(20) NOT NULL,
    [Method] NVARCHAR(20) NOT NULL,
    [Status] NVARCHAR(20) NOT NULL CONSTRAINT DF_NhcxBiometricAuth_Status DEFAULT N'initiated',
    [TxnId] NVARCHAR(100) NULL,
    [AbhaNumber] NVARCHAR(20) NULL,
    [UserToken] NVARCHAR(MAX) NULL,
    [TokenExpiresAt] DATETIMEOFFSET NULL,
    [RefreshToken] NVARCHAR(MAX) NULL,
    [RefreshExpiresAt] DATETIMEOFFSET NULL,
    [Message] NVARCHAR(1000) NULL,
    [RequestedBy] NVARCHAR(200) NULL,
    [VerifiedAt] DATETIMEOFFSET NULL,
    [CreatedAt] DATETIMEOFFSET NOT NULL,
    [UpdatedAt] DATETIMEOFFSET NOT NULL,
    CONSTRAINT PK_NhcxBiometricAuth PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxBiometricAuth_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE SET NULL
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxBiometricAuth_Current' AND object_id = OBJECT_ID('dbo.NhcxBiometricAuth'))
  CREATE INDEX IX_NhcxBiometricAuth_Current ON dbo.NhcxBiometricAuth (PatientId, PayerCode, Stage, CreatedAt);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxBiometricAuth_Claim' AND object_id = OBJECT_ID('dbo.NhcxBiometricAuth'))
  CREATE INDEX IX_NhcxBiometricAuth_Claim ON dbo.NhcxBiometricAuth (ClaimId, Stage, CreatedAt);
GO
