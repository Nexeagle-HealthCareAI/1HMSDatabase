-- Rollback for db/schema/migrations/create_doctor_review_table__add_visit.sql
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DoctorReviews_ApptId' AND object_id = OBJECT_ID('dbo.DoctorReviews'))
    DROP INDEX UX_DoctorReviews_ApptId ON dbo.DoctorReviews;
GO
IF COL_LENGTH('dbo.DoctorReviews', 'IsVisitVerified') IS NOT NULL
BEGIN
    ALTER TABLE dbo.DoctorReviews DROP CONSTRAINT DF_DoctorReviews_IsVisitVerified;
    ALTER TABLE dbo.DoctorReviews DROP COLUMN IsVisitVerified;
END
GO
IF COL_LENGTH('dbo.DoctorReviews', 'ApptId') IS NOT NULL
    ALTER TABLE dbo.DoctorReviews DROP COLUMN ApptId;
GO
