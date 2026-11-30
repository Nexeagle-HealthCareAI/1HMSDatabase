-- Rollback for db/schema/migrations/unclaimed_doctors_2026_11.sql. Deploy the previous EasyHMS API first: it maps
-- these tables. This DELETES every unclaimed doctor, clinic, request and help call. Export them first if needed.
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name='FK_AR_HelpCall')
  ALTER TABLE dbo.AppointmentRequests DROP CONSTRAINT FK_AR_HelpCall;
GO
IF OBJECT_ID('dbo.HelpCallEvents','U') IS NOT NULL DROP TABLE dbo.HelpCallEvents;
IF OBJECT_ID('dbo.HelpCalls','U') IS NOT NULL DROP TABLE dbo.HelpCalls;
IF OBJECT_ID('dbo.UnclaimedLeads','U') IS NOT NULL DROP TABLE dbo.UnclaimedLeads;
IF OBJECT_ID('dbo.ClinicRequestLinks','U') IS NOT NULL DROP TABLE dbo.ClinicRequestLinks;
IF OBJECT_ID('dbo.AppointmentRequestEvents','U') IS NOT NULL DROP TABLE dbo.AppointmentRequestEvents;
IF OBJECT_ID('dbo.AppointmentRequests','U') IS NOT NULL DROP TABLE dbo.AppointmentRequests;
IF OBJECT_ID('dbo.UnclaimedChambers','U') IS NOT NULL DROP TABLE dbo.UnclaimedChambers;
IF OBJECT_ID('dbo.UnclaimedDoctors','U') IS NOT NULL DROP TABLE dbo.UnclaimedDoctors;
IF OBJECT_ID('dbo.UnclaimedClinics','U') IS NOT NULL DROP TABLE dbo.UnclaimedClinics;
GO
IF OBJECT_ID('dbo.JobSettings','U') IS NOT NULL DELETE FROM dbo.JobSettings WHERE JobName = N'UnclaimedDoctors';
GO
