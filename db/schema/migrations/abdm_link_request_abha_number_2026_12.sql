-- 2026-12: ABDM M2, user-initiated linking. The ABHA number ABDM verified in the discovery is kept with the link request, so a
-- confirmed link can save the ABHA on the patient record. Before this, the ABHA address reached only the care context, and
-- staff could not link the patient's later visits from 1HMS ("This patient has no ABHA") until they linked the ABHA again.
-- Safe to run more than once. Run BEFORE deploying the API. Rollback: db/rollback/rollback_abdm_link_request_abha_number_2026_12.sql.
SET NOCOUNT ON;
GO

IF COL_LENGTH('dbo.AbdmLinkRequest','AbhaNumber') IS NULL
  ALTER TABLE dbo.AbdmLinkRequest ADD AbhaNumber NVARCHAR(20) NULL;   -- 14 digits as ABDM sent them in discover
GO

PRINT 'abdm_link_request_abha_number_2026_12: ready';
GO
