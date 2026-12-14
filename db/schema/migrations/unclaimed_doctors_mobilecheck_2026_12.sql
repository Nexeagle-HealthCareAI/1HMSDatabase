-- 2026-12: Appointment requests without the WhatsApp code. A patient can now ask for an unclaimed doctor by giving a name and a
-- mobile number, with no one-time code. Such a request is marked here as not verified: it never goes to the clinic straight away
-- and no WhatsApp message goes to the number until the team has called the patient. Requests made after the WhatsApp sign-in
-- stay verified (the default). Safe to run more than once. Run after unclaimed_doctors_contacts_2026_12.sql and BEFORE deploying
-- the API. Rollback: db/rollback/rollback_unclaimed_doctors_mobilecheck_2026_12.sql.
SET NOCOUNT ON;
GO

IF COL_LENGTH('dbo.AppointmentRequests','MobileVerified') IS NULL
  ALTER TABLE dbo.AppointmentRequests ADD MobileVerified BIT NOT NULL CONSTRAINT DF_AR_MobileVerified DEFAULT 1;
GO

PRINT 'unclaimed_doctors_mobilecheck_2026_12: ready';
GO
