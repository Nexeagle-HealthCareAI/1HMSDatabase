-- 2026-12: NHCX settings tables (phase 3 of the NHCX integration, NHA nhcx-full skill specs D32 and D33).
-- NhcxParticipant is the participant master: every payer and TPA the NHCX participant registry lists, government and
-- private, shared by all hospitals and refreshed daily by the API. A code the registry stops listing is retired
-- (Active = 0), never deleted, because claim cases still name it.
-- NhcxPayerConfig is how each hospital's claims desk behaves towards a payer: per hospital, a GOV and a PVT default row
-- (Kind = 'default', created by the API on first use with every behaviour set) and payer rows (Kind = 'payer') that store
-- only what differs from their default (a NULL behaviour reads as the default's).
-- Safe to run more than once. No dependency on the other NHCX scripts. Run BEFORE deploying the API.
-- Rollback: db/rollback/rollback_create_nhcx_settings_2026_12.sql.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.NhcxParticipant','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxParticipant
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [Code] NVARCHAR(100) NOT NULL,
    [Name] NVARCHAR(400) NOT NULL CONSTRAINT DF_NhcxParticipant_Name DEFAULT N'',
    [Role] NVARCHAR(20) NOT NULL,
    [EntityType] NVARCHAR(10) NOT NULL,
    [Address] NVARCHAR(1000) NOT NULL CONSTRAINT DF_NhcxParticipant_Address DEFAULT N'',
    [State] NVARCHAR(200) NOT NULL CONSTRAINT DF_NhcxParticipant_State DEFAULT N'',
    [RawJson] NVARCHAR(MAX) NULL,
    [FirstSeenAt] DATETIMEOFFSET(3) NOT NULL,
    [FetchedAt] DATETIMEOFFSET(3) NOT NULL,
    [Active] BIT NOT NULL CONSTRAINT DF_NhcxParticipant_Active DEFAULT 1,
    [PlanFetchedAt] DATETIMEOFFSET(3) NULL,
    CONSTRAINT PK_NhcxParticipant PRIMARY KEY CLUSTERED (Id)
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxParticipant_Code' AND object_id = OBJECT_ID('dbo.NhcxParticipant'))
  CREATE UNIQUE INDEX UX_NhcxParticipant_Code ON dbo.NhcxParticipant (Code);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxParticipant_Role_EntityType' AND object_id = OBJECT_ID('dbo.NhcxParticipant'))
  CREATE INDEX IX_NhcxParticipant_Role_EntityType ON dbo.NhcxParticipant (Role, EntityType);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxParticipant_Role_Name' AND object_id = OBJECT_ID('dbo.NhcxParticipant'))
  CREATE INDEX IX_NhcxParticipant_Role_Name ON dbo.NhcxParticipant (Role, Name);
GO

IF OBJECT_ID('dbo.NhcxPayerConfig','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxPayerConfig
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [HospitalId] UNIQUEIDENTIFIER NOT NULL,
    [Kind] NVARCHAR(10) NOT NULL CONSTRAINT DF_NhcxPayerConfig_Kind DEFAULT N'payer',
    [PayerCode] NVARCHAR(100) NULL,
    [Base] NVARCHAR(10) NOT NULL,
    [Active] BIT NOT NULL CONSTRAINT DF_NhcxPayerConfig_Active DEFAULT 1,
    [Note] NVARCHAR(2000) NULL,
    [PayerSystem] NVARCHAR(400) NULL,
    [ProgrammeCode] NVARCHAR(100) NULL,
    [ProgrammeDisplay] NVARCHAR(400) NULL,
    [AuthRequirements] NVARCHAR(10) NULL,
    [CoverageBenefits] NVARCHAR(10) NULL,
    [CheckPollSeconds] INT NULL,
    [ProofOfPresence] NVARCHAR(10) NULL,
    [PreauthDocumentStages] NVARCHAR(200) NULL,
    [RecordsAsFhir] BIT NULL,
    [PackageMaster] BIT NULL,
    [ProcedureFactors] NVARCHAR(200) NULL,
    [QueryMode] NVARCHAR(20) NULL,
    [TaskCaseInput] NVARCHAR(100) NULL,
    [StatusEnquiry] BIT NULL,
    [ClaimSearch] BIT NULL,
    [DischargeStep] BIT NULL,
    [LamaDamaProcedure] NVARCHAR(50) NULL,
    [CommunicationReply] NVARCHAR(20) NULL,
    [CustomLines] BIT NULL,
    [ReprocessReasons] NVARCHAR(400) NULL,
    [ReprocessMemberType] NVARCHAR(50) NULL,
    [AdjudicationDesk] NVARCHAR(50) NULL,
    [WorkflowIdsJson] NVARCHAR(2000) NULL,
    [UpdatedAt] DATETIME2(3) NULL,
    [UpdatedBy] NVARCHAR(200) NULL,
    CONSTRAINT PK_NhcxPayerConfig PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT CK_NhcxPayerConfig_Kind CHECK (Kind IN (N'default', N'payer')),
    CONSTRAINT CK_NhcxPayerConfig_Base CHECK (Base IN (N'gov', N'pvt'))
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxPayerConfig_Hospital_Payer' AND object_id = OBJECT_ID('dbo.NhcxPayerConfig'))
  CREATE UNIQUE INDEX UX_NhcxPayerConfig_Hospital_Payer ON dbo.NhcxPayerConfig (HospitalId, PayerCode) WHERE PayerCode IS NOT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxPayerConfig_Hospital_Default' AND object_id = OBJECT_ID('dbo.NhcxPayerConfig'))
  CREATE UNIQUE INDEX UX_NhcxPayerConfig_Hospital_Default ON dbo.NhcxPayerConfig (HospitalId, Base) WHERE Kind = N'default';
GO
