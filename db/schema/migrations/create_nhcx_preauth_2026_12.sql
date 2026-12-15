-- 2026-12: NHCX pre-authorisation drafting tables (phase 6 of the NHCX integration, NHA nhcx-full skill specs D17, D25,
-- D26 and D28).
-- NhcxClaimDiagnosis: the ICD-10 diagnoses the pre-authorisation quotes (D25), with the SNOMED CT mapping when there is one.
-- NhcxClaimCareTeam: the doctors treating the patient on the pre-authorisation, each with a role (D26). DoctorId is
-- dbo.Doctors.DoctorID; no foreign key, so a doctor record can still be archived the usual 1HMS way.
-- NhcxClaimFormAnswer: answers to the insurer's forms, one per case, form and question (D17).
-- NhcxClaimDocument: files attached to a case for the insurer, at most 10 MB each, kept with the case so what the insurer
-- was sent never changes (D28). SentAt / SentKind / SentCorrelationId record which send carried a file, so each file goes once.
-- D27 (custom line items) is retired by the spec and not created.
-- Requires create_nhcx_claims_2026_12.sql. Safe to run more than once. Run BEFORE deploying the API.
-- Rollback: db/rollback/rollback_create_nhcx_preauth_2026_12.sql.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.NhcxClaimDiagnosis','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimDiagnosis
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Seq] INT NOT NULL CONSTRAINT DF_NhcxClaimDiagnosis_Seq DEFAULT 1,
    [Icd10Code] NVARCHAR(20) NOT NULL,
    [Icd10Display] NVARCHAR(500) NULL,
    [SnomedCode] NVARCHAR(30) NULL,
    [SnomedDisplay] NVARCHAR(500) NULL,
    [DxType] NVARCHAR(20) NOT NULL CONSTRAINT DF_NhcxClaimDiagnosis_DxType DEFAULT N'provisional',
    CONSTRAINT PK_NhcxClaimDiagnosis PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimDiagnosis_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimDiagnosis_ClaimSeq' AND object_id = OBJECT_ID('dbo.NhcxClaimDiagnosis'))
  CREATE INDEX IX_NhcxClaimDiagnosis_ClaimSeq ON dbo.NhcxClaimDiagnosis (ClaimId, Seq);
GO

IF OBJECT_ID('dbo.NhcxClaimCareTeam','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimCareTeam
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Seq] INT NOT NULL CONSTRAINT DF_NhcxClaimCareTeam_Seq DEFAULT 1,
    [DoctorId] UNIQUEIDENTIFIER NOT NULL,
    [Role] NVARCHAR(20) NOT NULL CONSTRAINT DF_NhcxClaimCareTeam_Role DEFAULT N'treating',
    CONSTRAINT PK_NhcxClaimCareTeam PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimCareTeam_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimCareTeam_ClaimSeq' AND object_id = OBJECT_ID('dbo.NhcxClaimCareTeam'))
  CREATE INDEX IX_NhcxClaimCareTeam_ClaimSeq ON dbo.NhcxClaimCareTeam (ClaimId, Seq);
GO

IF OBJECT_ID('dbo.NhcxClaimFormAnswer','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimFormAnswer
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [FormUrl] NVARCHAR(450) NOT NULL,
    [LinkId] NVARCHAR(100) NOT NULL,
    [Answer] NVARCHAR(MAX) NULL,
    [Stage] NVARCHAR(10) NULL,
    CONSTRAINT PK_NhcxClaimFormAnswer PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimFormAnswer_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimFormAnswer' AND object_id = OBJECT_ID('dbo.NhcxClaimFormAnswer'))
  CREATE UNIQUE INDEX UX_NhcxClaimFormAnswer ON dbo.NhcxClaimFormAnswer (ClaimId, FormUrl, LinkId);
GO

IF OBJECT_ID('dbo.NhcxClaimDocument','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimDocument
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Filename] NVARCHAR(255) NOT NULL CONSTRAINT DF_NhcxClaimDocument_Filename DEFAULT N'document',
    [ContentType] NVARCHAR(100) NOT NULL,
    [Label] NVARCHAR(500) NULL,
    [Code] NVARCHAR(50) NULL,
    [Category] NVARCHAR(20) NULL,
    [Stage] NVARCHAR(10) NOT NULL CONSTRAINT DF_NhcxClaimDocument_Stage DEFAULT N'preauth',
    [Size] INT NOT NULL CONSTRAINT DF_NhcxClaimDocument_Size DEFAULT 0,
    [Data] VARBINARY(MAX) NOT NULL,
    [UploadedAt] DATETIMEOFFSET(3) NOT NULL,
    [Source] NVARCHAR(10) NOT NULL CONSTRAINT DF_NhcxClaimDocument_Source DEFAULT N'upload',
    [RecordRef] NVARCHAR(200) NULL,
    [SentAt] DATETIMEOFFSET(3) NULL,
    [SentKind] NVARCHAR(50) NULL,
    [SentCorrelationId] NVARCHAR(100) NULL,
    CONSTRAINT PK_NhcxClaimDocument PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimDocument_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimDocument_Claim' AND object_id = OBJECT_ID('dbo.NhcxClaimDocument'))
  CREATE INDEX IX_NhcxClaimDocument_Claim ON dbo.NhcxClaimDocument (ClaimId, Id);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimDocument_SentCorrelation' AND object_id = OBJECT_ID('dbo.NhcxClaimDocument'))
  CREATE INDEX IX_NhcxClaimDocument_SentCorrelation ON dbo.NhcxClaimDocument (SentCorrelationId);
GO
