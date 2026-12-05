-- Rollback: hr_staff_photo_documents_2026_12.sql
-- Drops the staff documents table (the files stay in object storage). Date of birth is left
-- optional: making it required again would fail for staff added without one.
IF OBJECT_ID('dbo.HrEmployeeDocuments', 'U') IS NOT NULL
    DROP TABLE dbo.HrEmployeeDocuments;
GO
