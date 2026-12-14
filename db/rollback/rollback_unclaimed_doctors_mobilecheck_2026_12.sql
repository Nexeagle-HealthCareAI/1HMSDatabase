-- Rollback for db/schema/migrations/unclaimed_doctors_mobilecheck_2026_12.sql. Deploy the previous EasyHMS API first.
IF COL_LENGTH('dbo.AppointmentRequests','MobileVerified') IS NOT NULL
BEGIN
  ALTER TABLE dbo.AppointmentRequests DROP CONSTRAINT DF_AR_MobileVerified;
  ALTER TABLE dbo.AppointmentRequests DROP COLUMN MobileVerified;
END
GO
