-- 2026-12: ABDM M1 scan and share (SHARE_PATIENT_PROFILE_701, 702). When a patient shares their profile at a counter QR,
-- 1HMS now registers or matches them at once and sends a counter token back to the ABHA app in on-share. The share row
-- keeps the patient it was registered under, the token number and when the token stops being valid.
-- Safe to run more than once. Run BEFORE deploying the API. Rollback: db/rollback/rollback_abdm_profile_share_counter_token_2026_12.sql.
SET NOCOUNT ON;
GO

IF COL_LENGTH('dbo.AbdmProfileShare','PatientId') IS NULL
  ALTER TABLE dbo.AbdmProfileShare ADD PatientId NVARCHAR(50) NULL;       -- PTIDxxxxxxxx registered or matched from the share
GO
IF COL_LENGTH('dbo.AbdmProfileShare','TokenNumber') IS NULL
  ALTER TABLE dbo.AbdmProfileShare ADD TokenNumber NVARCHAR(20) NULL;     -- daily running number per counter
GO
IF COL_LENGTH('dbo.AbdmProfileShare','TokenExpiresAt') IS NULL
  ALTER TABLE dbo.AbdmProfileShare ADD TokenExpiresAt DATETIME2(3) NULL;   -- UTC, 60 minutes after the scan
GO

-- Next token of the day for a counter, and the same person's still-valid token at that counter.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_AbdmProfileShare_Counter_Received' AND object_id = OBJECT_ID('dbo.AbdmProfileShare'))
  CREATE INDEX IX_AbdmProfileShare_Counter_Received ON dbo.AbdmProfileShare (HospitalId, CounterId, ReceivedAt) INCLUDE (TokenNumber, TokenExpiresAt, AbhaAddress);
GO

PRINT 'abdm_profile_share_counter_token_2026_12: ready';
GO
