-- =============================================================================
-- Migration: optional date of birth, and documents on staff records (Dec 2026)
-- Description: * HrEmployees.DateOfBirth becomes optional: many support staff do not give it at
--                joining. (PAN was already allowed empty in the table; the API now accepts it blank.)
--              * New HrEmployeeDocuments: files kept on a staff record (ID proof, PAN card,
--                appointment letter, degree, registration, experience). The file is in object
--                storage; a row points at it. Removing one marks it deleted.
--              The staff photo uses the existing HrEmployees.PhotoObjectUrl column.
--              Guarded and idempotent. Deploy BEFORE the API that writes these columns.
-- Rollback:    db/rollback/rollback_hr_staff_photo_documents_2026_12.sql
-- =============================================================================

-- 1. Date of birth optional
IF OBJECT_ID('dbo.HrEmployees', 'U') IS NOT NULL
   AND EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.HrEmployees') AND name = 'DateOfBirth' AND is_nullable = 0)
BEGIN
    ALTER TABLE dbo.HrEmployees ALTER COLUMN DateOfBirth DATE NULL;
END
GO

-- 2. Staff documents
IF OBJECT_ID('dbo.HrEmployeeDocuments', 'U') IS NULL AND OBJECT_ID('dbo.HrEmployees', 'U') IS NOT NULL
BEGIN
    CREATE TABLE dbo.HrEmployeeDocuments (
        HrEmployeeDocumentId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrEmployeeDocuments_Id DEFAULT NEWID(),
        HospitalId           UNIQUEIDENTIFIER NOT NULL,
        HrEmployeeId         UNIQUEIDENTIFIER NOT NULL,
        DocumentType         NVARCHAR(40)     NOT NULL,
        Title                NVARCHAR(200)    NULL,
        FileName             NVARCHAR(260)    NOT NULL,
        ContentType          NVARCHAR(100)    NULL,
        SizeBytes            BIGINT           NOT NULL CONSTRAINT DF_HrEmployeeDocuments_Size DEFAULT (0),
        StorageUrl           NVARCHAR(2000)   NULL,
        UploadedByUserId     UNIQUEIDENTIFIER NOT NULL,
        UploadedAt           DATETIME2        NOT NULL CONSTRAINT DF_HrEmployeeDocuments_UploadedAt DEFAULT (SYSUTCDATETIME()),
        IsDeleted            BIT              NOT NULL CONSTRAINT DF_HrEmployeeDocuments_IsDeleted DEFAULT (0),
        DeletedAt            DATETIME2        NULL,
        DeletedByUserId      UNIQUEIDENTIFIER NULL,
        CONSTRAINT PK_HrEmployeeDocuments PRIMARY KEY (HrEmployeeDocumentId),
        CONSTRAINT FK_HrEmployeeDocuments_HrEmployees FOREIGN KEY (HrEmployeeId) REFERENCES dbo.HrEmployees (HrEmployeeId)
    );
END
GO

IF OBJECT_ID('dbo.HrEmployeeDocuments', 'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HrEmployeeDocuments_Employee' AND object_id = OBJECT_ID('dbo.HrEmployeeDocuments'))
BEGIN
    CREATE INDEX IX_HrEmployeeDocuments_Employee ON dbo.HrEmployeeDocuments (HrEmployeeId, IsDeleted) INCLUDE (UploadedAt);
END
GO
