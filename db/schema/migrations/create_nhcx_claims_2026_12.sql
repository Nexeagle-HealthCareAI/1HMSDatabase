-- 2026-12: NHCX claim tables (phase 2 of the NHCX integration, NHA nhcx-full skill specs D1, D9, D10, D13, D18 to D21,
-- D23, D24, D29, D30). One row of NhcxClaim per claim case, from the policy pick to payment; one row per leg beside it:
-- the insurance plan (NhcxClaimPlan), the authorisation-requirements ruling (NhcxClaimAuth), the pre-authorisation
-- (NhcxClaimPreauth), predetermination answers (NhcxClaimPredetermination), the claim and its discharge step
-- (NhcxClaimSubmission), payment notices (NhcxClaimPayment), payer queries and notes (NhcxClaimQuery), sandbox
-- adjudication actions (NhcxClaimAdjudication) and enquiries (NhcxClaimEnquiry). NhcxFacility holds each hospital's
-- NHCX participant code, HFR id and claim number prefix; NhcxCounter the claim number series. Doctors gain HprId.
-- Only the API's NHCX services and callbacks write these tables. Leg rows are removed with their case (ON DELETE CASCADE).
-- Safe to run more than once. Run after create_nhcx_ledger_2026_12.sql and BEFORE deploying the API.
-- Rollback: db/rollback/rollback_create_nhcx_claims_2026_12.sql.
SET NOCOUNT ON;
GO

IF COL_LENGTH('dbo.Doctors','HprId') IS NULL AND OBJECT_ID('dbo.Doctors','U') IS NOT NULL
  ALTER TABLE dbo.Doctors ADD HprId NVARCHAR(64) NULL;
GO

IF OBJECT_ID('dbo.NhcxFacility','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxFacility
  (
    [HospitalId] UNIQUEIDENTIFIER NOT NULL,
    [ParticipantCode] NVARCHAR(100) NULL,
    [HfrId] NVARCHAR(100) NULL,
    [IdentifierTypeCode] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxFacility_IdentifierTypeCode DEFAULT N'NHRR',
    [RegistrationRequired] BIT NOT NULL CONSTRAINT DF_NhcxFacility_RegistrationRequired DEFAULT 1,
    [CaptureMemberId] BIT NOT NULL CONSTRAINT DF_NhcxFacility_CaptureMemberId DEFAULT 1,
    [ClaimPrefix] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxFacility_ClaimPrefix DEFAULT N'NM',
    [UpdatedAt] DATETIME2(3) NOT NULL,
    [UpdatedBy] NVARCHAR(100) NULL,
    CONSTRAINT PK_NhcxFacility PRIMARY KEY CLUSTERED (HospitalId)
  );
END
GO

IF OBJECT_ID('dbo.NhcxCounter','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxCounter
  (
    [Name] NVARCHAR(100) NOT NULL,
    [Value] BIGINT NOT NULL CONSTRAINT DF_NhcxCounter_Value DEFAULT 0,
    CONSTRAINT PK_NhcxCounter PRIMARY KEY CLUSTERED (Name)
  );
END
GO

IF OBJECT_ID('dbo.NhcxClaim','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaim
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ExternalId] UNIQUEIDENTIFIER NOT NULL,
    [HospitalId] UNIQUEIDENTIFIER NOT NULL,
    [ClaimNo] NVARCHAR(100) NOT NULL,
    [CreatedAt] DATETIMEOFFSET(3) NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaim_Status DEFAULT N'draft',
    [Provisional] BIT NOT NULL CONSTRAINT DF_NhcxClaim_Provisional DEFAULT 0,
    [CorrelationIdsJson] NVARCHAR(MAX) NOT NULL CONSTRAINT DF_NhcxClaim_CorrelationIdsJson DEFAULT N'[]',
    [DismissedDocumentsJson] NVARCHAR(MAX) NOT NULL CONSTRAINT DF_NhcxClaim_DismissedDocumentsJson DEFAULT N'[]',
    [MemberChosenAt] DATETIMEOFFSET(3) NULL,
    [SearchIdType] NVARCHAR(100) NULL,
    [SearchIdValue] NVARCHAR(100) NULL,
    [BenefitItemsJson] NVARCHAR(MAX) NULL,
    [MemberId] NVARCHAR(100) NOT NULL,
    [BeneficiaryMemberId] NVARCHAR(100) NULL,
    [BeneficiariesJson] NVARCHAR(MAX) NULL,
    [PolicyCode] NVARCHAR(100) NULL,
    [BeneficiaryName] NVARCHAR(400) NULL,
    [AbhaNumber] NVARCHAR(100) NULL,
    [MobileNumber] NVARCHAR(100) NULL,
    [ProcessingId] NVARCHAR(100) NULL,
    [PayerId] NVARCHAR(100) NULL,
    [PayerName] NVARCHAR(400) NULL,
    [ProductId] NVARCHAR(100) NULL,
    [ProductName] NVARCHAR(400) NULL,
    [PolicyJson] NVARCHAR(MAX) NULL,
    [Purpose] NVARCHAR(100) NULL,
    [BenefitsCodes] NVARCHAR(MAX) NULL,
    [TxnId] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [CheckedAt] DATETIMEOFFSET(3) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [Inforce] BIT NULL,
    [Outcome] NVARCHAR(100) NULL,
    [Disposition] NVARCHAR(MAX) NULL,
    [AuthRequired] BIT NULL,
    [AllowedAmount] DECIMAL(18,2) NULL,
    [UsedAmount] DECIMAL(18,2) NULL,
    [PlanName] NVARCHAR(400) NULL,
    [PlanPeriodStart] DATE NULL,
    [PlanPeriodEnd] DATE NULL,
    [Relationship] NVARCHAR(100) NULL,
    [PatientGender] NVARCHAR(100) NULL,
    [PatientDob] NVARCHAR(100) NULL,
    [PatientAddress] NVARCHAR(MAX) NULL,
    [PatientPhoto] NVARCHAR(MAX) NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    [PatientId] UNIQUEIDENTIFIER NULL,
    [AdmissionId] UNIQUEIDENTIFIER NULL,
    [AdmissionDate] DATE NULL,
    [ExpectedDischargeDate] DATE NULL,
    [CaseType] NVARCHAR(100) NULL,
    [PackageCode] NVARCHAR(100) NULL,
    [PackageName] NVARCHAR(400) NULL,
    [PreauthTotal] DECIMAL(18,2) NULL,
    [PreauthSavedAt] DATETIMEOFFSET(3) NULL,
    [Stage] NVARCHAR(100) NULL,
    [SubStage] NVARCHAR(100) NULL,
    [UpdatedAt] DATETIMEOFFSET(3) NOT NULL,
    CONSTRAINT PK_NhcxClaim PRIMARY KEY CLUSTERED (Id)
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaim_ExternalId' AND object_id = OBJECT_ID('dbo.NhcxClaim'))
  CREATE UNIQUE INDEX UX_NhcxClaim_ExternalId ON dbo.NhcxClaim (ExternalId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaim_ClaimNo' AND object_id = OBJECT_ID('dbo.NhcxClaim'))
  CREATE UNIQUE INDEX UX_NhcxClaim_ClaimNo ON dbo.NhcxClaim (ClaimNo);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaim_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaim'))
  CREATE INDEX IX_NhcxClaim_CorrelationId ON dbo.NhcxClaim (CorrelationId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaim_Hospital' AND object_id = OBJECT_ID('dbo.NhcxClaim'))
  CREATE INDEX IX_NhcxClaim_Hospital ON dbo.NhcxClaim (HospitalId, Provisional, Id DESC);
GO

IF OBJECT_ID('dbo.NhcxClaimPlan','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimPlan
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimPlan_Status DEFAULT N'fetching',
    [TxnId] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [RequestedAt] DATETIMEOFFSET(3) NULL,
    [FetchedAt] DATETIMEOFFSET(3) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [PolicyCode] NVARCHAR(100) NULL,
    [ProviderId] NVARCHAR(100) NULL,
    [PlanIdentifier] NVARCHAR(100) NULL,
    [PlanTitle] NVARCHAR(400) NULL,
    [PlanType] NVARCHAR(400) NULL,
    [SumInsured] DECIMAL(18,2) NULL,
    [PolicyDocumentsJson] NVARCHAR(MAX) NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    CONSTRAINT PK_NhcxClaimPlan PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimPlan_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimPlan_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimPlan'))
  CREATE UNIQUE INDEX UX_NhcxClaimPlan_ClaimId ON dbo.NhcxClaimPlan (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPlan_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimPlan'))
  CREATE INDEX IX_NhcxClaimPlan_CorrelationId ON dbo.NhcxClaimPlan (CorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimAuth','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimAuth
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimAuth_Status DEFAULT N'checking',
    [TxnId] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [RequestedAt] DATETIMEOFFSET(3) NULL,
    [SettledAt] DATETIMEOFFSET(3) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [Outcome] NVARCHAR(100) NULL,
    [Disposition] NVARCHAR(MAX) NULL,
    [Inforce] BIT NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    [AskedCodes] NVARCHAR(MAX) NULL,
    CONSTRAINT PK_NhcxClaimAuth PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimAuth_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimAuth_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimAuth'))
  CREATE UNIQUE INDEX UX_NhcxClaimAuth_ClaimId ON dbo.NhcxClaimAuth (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimAuth_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimAuth'))
  CREATE INDEX IX_NhcxClaimAuth_CorrelationId ON dbo.NhcxClaimAuth (CorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimPreauth','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimPreauth
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimPreauth_Status DEFAULT N'submitting',
    [TxnId] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [SubmittedAt] DATETIMEOFFSET(3) NULL,
    [SettledAt] DATETIMEOFFSET(3) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [ClaimRef] NVARCHAR(100) NULL,
    [PreauthRef] NVARCHAR(100) NULL,
    [ApiCallId] NVARCHAR(100) NULL,
    [CancelledPreauthRef] NVARCHAR(100) NULL,
    [Adjudication] NVARCHAR(100) NULL,
    [QueryNote] NVARCHAR(MAX) NULL,
    [Outcome] NVARCHAR(100) NULL,
    [Disposition] NVARCHAR(MAX) NULL,
    [ApprovedAmount] DECIMAL(18,2) NULL,
    [EligibleAmount] DECIMAL(18,2) NULL,
    [SubmittedAmount] DECIMAL(18,2) NULL,
    [RequestedAmount] DECIMAL(18,2) NULL,
    [ItemsJson] NVARCHAR(MAX) NULL,
    [SubmissionKind] NVARCHAR(100) NULL,
    [WorkflowId] NVARCHAR(100) NULL,
    [RequestJson] NVARCHAR(MAX) NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    [CancelTxnId] NVARCHAR(100) NULL,
    [CancelCorrelationId] NVARCHAR(100) NULL,
    [CancelRequestedAt] DATETIMEOFFSET(3) NULL,
    [CancelReason] NVARCHAR(100) NULL,
    [CancelNote] NVARCHAR(MAX) NULL,
    [PreCancelStatus] NVARCHAR(100) NULL,
    [EnhancementNo] INT NULL,
    [ThreadCorrelationId] NVARCHAR(100) NULL,
    [ReplyText] NVARCHAR(MAX) NULL,
    CONSTRAINT PK_NhcxClaimPreauth PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimPreauth_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimPreauth_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimPreauth'))
  CREATE UNIQUE INDEX UX_NhcxClaimPreauth_ClaimId ON dbo.NhcxClaimPreauth (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPreauth_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimPreauth'))
  CREATE INDEX IX_NhcxClaimPreauth_CorrelationId ON dbo.NhcxClaimPreauth (CorrelationId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPreauth_CancelCorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimPreauth'))
  CREATE INDEX IX_NhcxClaimPreauth_CancelCorrelationId ON dbo.NhcxClaimPreauth (CancelCorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimPredetermination','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimPredetermination
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimPredetermination_Status DEFAULT N'asking',
    [TxnId] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [RequestedAt] DATETIMEOFFSET(3) NOT NULL,
    [AnsweredAt] DATETIMEOFFSET(3) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [Outcome] NVARCHAR(100) NULL,
    [Adjudication] NVARCHAR(100) NULL,
    [Disposition] NVARCHAR(MAX) NULL,
    [AllowedAmount] DECIMAL(18,2) NULL,
    [RequestedAmount] DECIMAL(18,2) NULL,
    [RequestJson] NVARCHAR(MAX) NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    CONSTRAINT PK_NhcxClaimPredetermination PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimPredetermination_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPredetermination_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimPredetermination'))
  CREATE INDEX IX_NhcxClaimPredetermination_ClaimId ON dbo.NhcxClaimPredetermination (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPredetermination_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimPredetermination'))
  CREATE INDEX IX_NhcxClaimPredetermination_CorrelationId ON dbo.NhcxClaimPredetermination (CorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimSubmission','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimSubmission
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimSubmission_Status DEFAULT N'draft',
    [DischargeMode] NVARCHAR(100) NULL,
    [DischargeStage] NVARCHAR(100) NULL,
    [DischargeDate] DATETIME2(0) NULL,
    [SurgeryDate] DATETIME2(0) NULL,
    [DeathDate] DATETIMEOFFSET(3) NULL,
    [TxnId] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [SubmittedAt] DATETIMEOFFSET(3) NULL,
    [SettledAt] DATETIMEOFFSET(3) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [ClaimRef] NVARCHAR(100) NULL,
    [PreauthRef] NVARCHAR(100) NULL,
    [ApiCallId] NVARCHAR(100) NULL,
    [Adjudication] NVARCHAR(100) NULL,
    [QueryNote] NVARCHAR(MAX) NULL,
    [Outcome] NVARCHAR(100) NULL,
    [Disposition] NVARCHAR(MAX) NULL,
    [ApprovedAmount] DECIMAL(18,2) NULL,
    [EligibleAmount] DECIMAL(18,2) NULL,
    [SubmittedAmount] DECIMAL(18,2) NULL,
    [RequestedAmount] DECIMAL(18,2) NULL,
    [ItemsJson] NVARCHAR(MAX) NULL,
    [SubmissionKind] NVARCHAR(100) NULL,
    [WorkflowId] NVARCHAR(100) NULL,
    [RequestJson] NVARCHAR(MAX) NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    [ThreadCorrelationId] NVARCHAR(100) NULL,
    [ReplyText] NVARCHAR(MAX) NULL,
    [DischargeStatus] NVARCHAR(100) NULL,
    [DischargeCorrelationId] NVARCHAR(100) NULL,
    [DischargeSubmittedAt] DATETIMEOFFSET(3) NULL,
    [DischargeSettledAt] DATETIMEOFFSET(3) NULL,
    [DischargeDisposition] NVARCHAR(MAX) NULL,
    [DischargeApprovedAmount] DECIMAL(18,2) NULL,
    [DischargeItemsJson] NVARCHAR(MAX) NULL,
    CONSTRAINT PK_NhcxClaimSubmission PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimSubmission_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimSubmission_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimSubmission'))
  CREATE UNIQUE INDEX UX_NhcxClaimSubmission_ClaimId ON dbo.NhcxClaimSubmission (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimSubmission_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimSubmission'))
  CREATE INDEX IX_NhcxClaimSubmission_CorrelationId ON dbo.NhcxClaimSubmission (CorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimPayment','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimPayment
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [ClaimRef] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [SenderCode] NVARCHAR(100) NULL,
    [WorkflowId] NVARCHAR(100) NULL,
    [ReceivedAt] DATETIMEOFFSET(3) NOT NULL,
    [Disposition] NVARCHAR(MAX) NULL,
    [PaymentStatus] NVARCHAR(100) NULL,
    [PaymentDate] DATE NULL,
    [Amount] DECIMAL(18,2) NULL,
    [Currency] NVARCHAR(100) NULL,
    [Utr] NVARCHAR(100) NULL,
    [NoticeJson] NVARCHAR(MAX) NULL,
    [AckStatus] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimPayment_AckStatus DEFAULT N'pending',
    [AckTxnId] NVARCHAR(100) NULL,
    [AckCorrelationId] NVARCHAR(100) NULL,
    [AcknowledgedAt] DATETIMEOFFSET(3) NULL,
    [AckError] NVARCHAR(MAX) NULL,
    [NoticeId] NVARCHAR(100) NULL,
    [BillingStatus] NVARCHAR(100) NULL,
    [BillingRef] NVARCHAR(100) NULL,
    [BillingError] NVARCHAR(MAX) NULL,
    [BillingPostedAt] DATETIMEOFFSET(3) NULL,
    CONSTRAINT PK_NhcxClaimPayment PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimPayment_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPayment_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimPayment'))
  CREATE INDEX IX_NhcxClaimPayment_ClaimId ON dbo.NhcxClaimPayment (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimPayment_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimPayment'))
  CREATE UNIQUE INDEX UX_NhcxClaimPayment_CorrelationId ON dbo.NhcxClaimPayment (CorrelationId) WHERE CorrelationId IS NOT NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPayment_AckCorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimPayment'))
  CREATE INDEX IX_NhcxClaimPayment_AckCorrelationId ON dbo.NhcxClaimPayment (AckCorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimQuery','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimQuery
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Stage] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimQuery_Stage DEFAULT N'preauth',
    [CorrelationId] NVARCHAR(100) NULL,
    [RequestId] NVARCHAR(100) NULL,
    [ClaimRef] NVARCHAR(100) NULL,
    [SenderCode] NVARCHAR(100) NULL,
    [WorkflowId] NVARCHAR(100) NULL,
    [ReceivedAt] DATETIMEOFFSET(3) NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimQuery_Status DEFAULT N'open',
    [Kind] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimQuery_Kind DEFAULT N'query',
    [ReasonCode] NVARCHAR(100) NULL,
    [Remarks] NVARCHAR(MAX) NULL,
    [QuestionsJson] NVARCHAR(MAX) NULL,
    [RequestJson] NVARCHAR(MAX) NULL,
    [ReplyText] NVARCHAR(MAX) NULL,
    [ReplyDocumentsJson] NVARCHAR(MAX) NULL,
    [ReplyTxnId] NVARCHAR(100) NULL,
    [ReplyCorrelationId] NVARCHAR(100) NULL,
    [AnsweredAt] DATETIMEOFFSET(3) NULL,
    [AcknowledgedAt] DATETIMEOFFSET(3) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [ReplyJson] NVARCHAR(MAX) NULL,
    [ReplyItemsJson] NVARCHAR(MAX) NULL,
    [ReplyWorkflowId] NVARCHAR(100) NULL,
    CONSTRAINT PK_NhcxClaimQuery PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimQuery_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimQuery_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimQuery'))
  CREATE INDEX IX_NhcxClaimQuery_ClaimId ON dbo.NhcxClaimQuery (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimQuery_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimQuery'))
  CREATE UNIQUE INDEX UX_NhcxClaimQuery_CorrelationId ON dbo.NhcxClaimQuery (CorrelationId) WHERE CorrelationId IS NOT NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimQuery_ReplyCorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimQuery'))
  CREATE INDEX IX_NhcxClaimQuery_ReplyCorrelationId ON dbo.NhcxClaimQuery (ReplyCorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimAdjudication','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimAdjudication
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Stage] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimAdjudication_Stage DEFAULT N'preauth',
    [CaseNumber] NVARCHAR(100) NULL,
    [Role] NVARCHAR(100) NULL,
    [Action] NVARCHAR(100) NULL,
    [Usecase] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [Remarks] NVARCHAR(MAX) NULL,
    [Success] BIT NOT NULL CONSTRAINT DF_NhcxClaimAdjudication_Success DEFAULT 0,
    [HttpStatus] INT NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    [Desk] NVARCHAR(100) NULL,
    [CycleId] NVARCHAR(100) NULL,
    [TakenAt] DATETIMEOFFSET(3) NOT NULL,
    CONSTRAINT PK_NhcxClaimAdjudication PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimAdjudication_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimAdjudication_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimAdjudication'))
  CREATE INDEX IX_NhcxClaimAdjudication_ClaimId ON dbo.NhcxClaimAdjudication (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimAdjudication_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimAdjudication'))
  CREATE INDEX IX_NhcxClaimAdjudication_CorrelationId ON dbo.NhcxClaimAdjudication (CorrelationId);
GO

IF OBJECT_ID('dbo.NhcxClaimEnquiry','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimEnquiry
  (
    Id INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Kind] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimEnquiry_Kind DEFAULT N'status',
    [Stage] NVARCHAR(100) NULL,
    [TxnId] NVARCHAR(100) NULL,
    [CorrelationId] NVARCHAR(100) NULL,
    [RequestedAt] DATETIMEOFFSET(3) NOT NULL,
    [Status] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimEnquiry_Status DEFAULT N'asking',
    [Answer] NVARCHAR(100) NULL,
    [Detail] NVARCHAR(MAX) NULL,
    [Amount] DECIMAL(18,2) NULL,
    [Reason] NVARCHAR(MAX) NULL,
    [ReasonCode] NVARCHAR(100) NULL,
    [DocumentIdsJson] NVARCHAR(MAX) NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [RequestJson] NVARCHAR(MAX) NULL,
    [ResponseJson] NVARCHAR(MAX) NULL,
    [AnsweredAt] DATETIMEOFFSET(3) NULL,
    CONSTRAINT PK_NhcxClaimEnquiry PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimEnquiry_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimEnquiry_ClaimId' AND object_id = OBJECT_ID('dbo.NhcxClaimEnquiry'))
  CREATE INDEX IX_NhcxClaimEnquiry_ClaimId ON dbo.NhcxClaimEnquiry (ClaimId);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimEnquiry_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxClaimEnquiry'))
  CREATE INDEX IX_NhcxClaimEnquiry_CorrelationId ON dbo.NhcxClaimEnquiry (CorrelationId);
GO

PRINT 'create_nhcx_claims_2026_12: ready';
GO
