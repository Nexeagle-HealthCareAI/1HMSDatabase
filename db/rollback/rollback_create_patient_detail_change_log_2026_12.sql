-- Rollback for db/schema/migrations/create_patient_detail_change_log_2026_12.sql.
-- Deploy the API without the patient detail rules first. The history of corrected names, ages, genders and numbers is lost.
IF OBJECT_ID('dbo.PatientDetailChangeLog', 'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.PatientDetailChangeLog;
END
GO
