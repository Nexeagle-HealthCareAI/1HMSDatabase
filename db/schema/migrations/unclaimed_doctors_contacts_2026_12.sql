-- 2026-12: Contact numbers for the team on unclaimed doctors. Up to three of the doctor's own numbers, and up to three more numbers
-- for a clinic besides its published reception number, all optional. They are for staff to call and never appear on Doctor Dekho;
-- a claim's WhatsApp code never goes to them (it goes only to the clinic's published mobile, see unclaimed_doctors_claims_2026_12.sql).
-- Stored as the numbers separated by "; ". Safe to run more than once. Run after unclaimed_doctors_claims_2026_12.sql and BEFORE
-- deploying the API. Rollback: db/rollback/rollback_unclaimed_doctors_contacts_2026_12.sql.
SET NOCOUNT ON;
GO

IF COL_LENGTH('dbo.UnclaimedDoctors','ContactPhones') IS NULL
  ALTER TABLE dbo.UnclaimedDoctors ADD ContactPhones NVARCHAR(100) NULL;   -- the doctor's own numbers, team only
GO
IF COL_LENGTH('dbo.UnclaimedClinics','OtherPhones') IS NULL
  ALTER TABLE dbo.UnclaimedClinics ADD OtherPhones NVARCHAR(100) NULL;     -- more clinic numbers, team only
GO

PRINT 'unclaimed_doctors_contacts_2026_12: ready';
GO
