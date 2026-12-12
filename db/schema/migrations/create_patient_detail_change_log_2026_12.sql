-- 2026-12: Appointment standardisation step 1 (patient rules). When reception or an admin corrects a patient's
-- name, age, gender or mobile number (appointment Edit, patient profile, public update), the old and new values,
-- who did it, the reason and any admin approval are kept here. A change of only address/e-mail etc. is not logged.
--   PatientDetailChangeLog : one row per saved correction of name, age, gender or mobile of a patient.
-- Used for: the age rule (the age is judged against the LAST age saved here, plus the years since), the audit trail
-- and the "who changed this patient" report.
-- Safe to run more than once. Run BEFORE deploying the API that writes it.
-- Rollback: db/rollback/rollback_create_patient_detail_change_log_2026_12.sql.
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.PatientDetailChangeLog','U') IS NULL
BEGIN
  CREATE TABLE dbo.PatientDetailChangeLog
  (
    LogId            BIGINT IDENTITY(1,1) NOT NULL,
    HospitalId       UNIQUEIDENTIFIER NOT NULL,
    PatientId        NVARCHAR(50)     NOT NULL,                      -- PatientRegistrations.PatientId
    AppointmentId    UNIQUEIDENTIFIER NULL,                          -- the visit the edit was made from, when there is one
    Source           NVARCHAR(30)     NOT NULL,                      -- 'appointment-edit', 'patient-profile' or 'public-update'
    OldName          NVARCHAR(200)    NULL,
    NewName          NVARCHAR(200)    NULL,
    OldAge           SMALLINT         NULL,
    OldAgeUnit       NVARCHAR(10)     NULL,
    NewAge           SMALLINT         NULL,
    NewAgeUnit       NVARCHAR(10)     NULL,
    OldSex           NVARCHAR(20)     NULL,
    NewSex           NVARCHAR(20)     NULL,
    OldMobile        NVARCHAR(20)     NULL,
    NewMobile        NVARCHAR(20)     NULL,
    Severity         NVARCHAR(20)     NOT NULL,                      -- 'minor', 'major' (one, with reason) or 'approved' (two or more, admin approved)
    MajorChangeCount INT              NOT NULL CONSTRAINT DF_PDCL_Major DEFAULT (0),
    Reason           NVARCHAR(500)    NULL,                          -- required for 'major' and 'approved'
    ApprovedBy       UNIQUEIDENTIFIER NULL,                          -- the admin, for 'approved'
    IdentityDocumentSeen BIT          NOT NULL CONSTRAINT DF_PDCL_IdSeen DEFAULT (0),
    ChangedBy        UNIQUEIDENTIFIER NULL,
    ChangedAt        DATETIME2(3)     NOT NULL CONSTRAINT DF_PDCL_ChangedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_PatientDetailChangeLog PRIMARY KEY CLUSTERED (LogId),
    CONSTRAINT CK_PDCL_Severity CHECK (Severity IN (N'minor', N'major', N'approved'))
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_PDCL_Patient_ChangedAt' AND object_id=OBJECT_ID('dbo.PatientDetailChangeLog'))
  CREATE INDEX IX_PDCL_Patient_ChangedAt ON dbo.PatientDetailChangeLog (HospitalId, PatientId, ChangedAt);
GO
