-- =============================================================================
-- Migration: Doctor review from a Doctor Dekho visit
-- Description: Adds DoctorReviews.ApptId and IsVisitVerified. A rating given from the visit page after the
--              doctor marked a Doctor Dekho booking complete carries its appointment, is shown on Doctor Dekho
--              as "Visited through Doctor Dekho", and one appointment can be rated once (filtered unique index).
--              Older and doctor-page ratings keep ApptId NULL and IsVisitVerified 0.
-- Named to sort after create_doctor_review_table.sql (migrations apply in filename order). Run BEFORE deploying the
--              1HMS API. Rollback: db/rollback/rollback_create_doctor_review_table__add_visit.sql.
-- =============================================================================

IF OBJECT_ID('dbo.DoctorReviews', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.DoctorReviews', 'ApptId') IS NULL
        ALTER TABLE dbo.DoctorReviews ADD ApptId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.DoctorReviews', 'IsVisitVerified') IS NULL
        ALTER TABLE dbo.DoctorReviews ADD IsVisitVerified BIT NOT NULL CONSTRAINT DF_DoctorReviews_IsVisitVerified DEFAULT (0);
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DoctorReviews_ApptId' AND object_id = OBJECT_ID('dbo.DoctorReviews'))
    CREATE UNIQUE INDEX UX_DoctorReviews_ApptId ON dbo.DoctorReviews (ApptId) WHERE ApptId IS NOT NULL;
GO
