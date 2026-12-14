-- 2026-12: NHCX insurance plan, line items and authorisation requirements (phase 5 of the NHCX integration, NHA nhcx-full
-- skill specs D10 to D16).
-- NhcxClaimPlanBenefit: one package (or cover benefit) per category of the payer's package master (D11).
-- NhcxClaimPlanForm: one payer questionnaire per form url shipped with the master (D12).
-- NhcxClaimAuthItem / NhcxClaimAuthRequirement: the payer's ruling on each quoted line, and the documents and forms it
-- names (D14, D15), under the ruling row NhcxClaimAuth created in phase 2.
-- NhcxClaimLine: the lines a pre-authorisation quotes from the plan, and custom lines where the payer allows them (D16).
-- NhcxClaimPlan gains DetailsJson: the plan's period, aliases, owner and exclusions, kept so every field the payer sends
-- is stored even on a copied master (whose ResponseJson stays empty).
-- The uniqueness rules of D11 and D16 include the package name, which is too long for an index key, so the API enforces
-- them before it writes; the indexes here serve the reads.
-- Requires create_nhcx_claims_2026_12.sql. Safe to run more than once. Run BEFORE deploying the API.
-- Rollback: db/rollback/rollback_create_nhcx_plan_lines_2026_12.sql.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH('dbo.NhcxClaimPlan', 'DetailsJson') IS NULL
  ALTER TABLE dbo.NhcxClaimPlan ADD [DetailsJson] NVARCHAR(MAX) NULL;
GO

IF OBJECT_ID('dbo.NhcxClaimPlanBenefit','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimPlanBenefit
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [PlanId] INT NOT NULL,
    [Seq] INT NOT NULL CONSTRAINT DF_NhcxClaimPlanBenefit_Seq DEFAULT 1,
    [CategoryCode] NVARCHAR(100) NULL,
    [CategoryDisplay] NVARCHAR(400) NULL,
    [Code] NVARCHAR(100) NOT NULL,
    [Display] NVARCHAR(1000) NULL,
    [Kind] NVARCHAR(20) NULL,
    [Rate] DECIMAL(18,2) NULL,
    [Currency] NVARCHAR(20) NULL,
    [CostType] NVARCHAR(100) NULL,
    [Requirement] NVARCHAR(200) NULL,
    [ConditionsJson] NVARCHAR(MAX) NULL,
    [ExtrasJson] NVARCHAR(MAX) NULL,
    [SupportingInfoJson] NVARCHAR(MAX) NULL,
    CONSTRAINT PK_NhcxClaimPlanBenefit PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimPlanBenefit_Plan FOREIGN KEY (PlanId) REFERENCES dbo.NhcxClaimPlan (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPlanBenefit_PlanSeq' AND object_id = OBJECT_ID('dbo.NhcxClaimPlanBenefit'))
  CREATE INDEX IX_NhcxClaimPlanBenefit_PlanSeq ON dbo.NhcxClaimPlanBenefit (PlanId, Seq);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPlanBenefit_PlanCode' AND object_id = OBJECT_ID('dbo.NhcxClaimPlanBenefit'))
  CREATE INDEX IX_NhcxClaimPlanBenefit_PlanCode ON dbo.NhcxClaimPlanBenefit (PlanId, Code, CategoryCode);
GO

IF OBJECT_ID('dbo.NhcxClaimPlanForm','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimPlanForm
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [PlanId] INT NOT NULL,
    [Url] NVARCHAR(450) NOT NULL,
    [FormId] NVARCHAR(200) NULL,
    [Title] NVARCHAR(1000) NULL,
    [Kind] NVARCHAR(100) NULL,
    [Stage] NVARCHAR(10) NOT NULL CONSTRAINT DF_NhcxClaimPlanForm_Stage DEFAULT N'pre',
    [ItemsJson] NVARCHAR(MAX) NOT NULL,
    CONSTRAINT PK_NhcxClaimPlanForm PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimPlanForm_Plan FOREIGN KEY (PlanId) REFERENCES dbo.NhcxClaimPlan (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_NhcxClaimPlanForm_PlanUrl' AND object_id = OBJECT_ID('dbo.NhcxClaimPlanForm'))
  CREATE UNIQUE INDEX UX_NhcxClaimPlanForm_PlanUrl ON dbo.NhcxClaimPlanForm (PlanId, Url);
GO

IF OBJECT_ID('dbo.NhcxClaimAuthItem','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimAuthItem
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [AuthId] INT NOT NULL,
    [Seq] INT NOT NULL CONSTRAINT DF_NhcxClaimAuthItem_Seq DEFAULT 1,
    [Code] NVARCHAR(100) NOT NULL CONSTRAINT DF_NhcxClaimAuthItem_Code DEFAULT N'',
    [Display] NVARCHAR(1000) NULL,
    [CategoryCode] NVARCHAR(100) NULL,
    [AuthRequired] BIT NULL,
    [Excluded] BIT NULL,
    [BenefitType] NVARCHAR(100) NULL,
    [AllowedAmount] DECIMAL(18,2) NULL,
    CONSTRAINT PK_NhcxClaimAuthItem PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimAuthItem_Auth FOREIGN KEY (AuthId) REFERENCES dbo.NhcxClaimAuth (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimAuthItem_AuthSeq' AND object_id = OBJECT_ID('dbo.NhcxClaimAuthItem'))
  CREATE INDEX IX_NhcxClaimAuthItem_AuthSeq ON dbo.NhcxClaimAuthItem (AuthId, Seq);
GO

IF OBJECT_ID('dbo.NhcxClaimAuthRequirement','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimAuthRequirement
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [AuthId] INT NOT NULL,
    [Seq] INT NOT NULL CONSTRAINT DF_NhcxClaimAuthRequirement_Seq DEFAULT 1,
    [Kind] NVARCHAR(20) NOT NULL,
    [Code] NVARCHAR(100) NULL,
    [Display] NVARCHAR(1000) NULL,
    [FormUrl] NVARCHAR(1000) NULL,
    [Stage] NVARCHAR(50) NULL,
    [ForCode] NVARCHAR(100) NULL,
    [AtPreauth] BIT NOT NULL CONSTRAINT DF_NhcxClaimAuthRequirement_AtPreauth DEFAULT 1,
    CONSTRAINT PK_NhcxClaimAuthRequirement PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimAuthRequirement_Auth FOREIGN KEY (AuthId) REFERENCES dbo.NhcxClaimAuth (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimAuthRequirement_AuthSeq' AND object_id = OBJECT_ID('dbo.NhcxClaimAuthRequirement'))
  CREATE INDEX IX_NhcxClaimAuthRequirement_AuthSeq ON dbo.NhcxClaimAuthRequirement (AuthId, Seq);
GO

IF OBJECT_ID('dbo.NhcxClaimLine','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimLine
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [ClaimId] INT NOT NULL,
    [Seq] INT NOT NULL CONSTRAINT DF_NhcxClaimLine_Seq DEFAULT 1,
    [Kind] NVARCHAR(20) NOT NULL,
    [Code] NVARCHAR(100) NOT NULL,
    [Display] NVARCHAR(1000) NULL,
    [CategoryCode] NVARCHAR(100) NULL,
    [CategoryDisplay] NVARCHAR(400) NULL,
    [UnitPrice] DECIMAL(18,2) NOT NULL CONSTRAINT DF_NhcxClaimLine_UnitPrice DEFAULT 0,
    [Quantity] DECIMAL(18,2) NOT NULL CONSTRAINT DF_NhcxClaimLine_Quantity DEFAULT 1,
    [Amount] DECIMAL(18,2) NOT NULL CONSTRAINT DF_NhcxClaimLine_Amount DEFAULT 0,
    [ParentCode] NVARCHAR(100) NULL,
    [Cycle] INT NOT NULL CONSTRAINT DF_NhcxClaimLine_Cycle DEFAULT 1,
    [Custom] BIT NOT NULL CONSTRAINT DF_NhcxClaimLine_Custom DEFAULT 0,
    CONSTRAINT PK_NhcxClaimLine PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimLine_Claim FOREIGN KEY (ClaimId) REFERENCES dbo.NhcxClaim (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimLine_ClaimSeq' AND object_id = OBJECT_ID('dbo.NhcxClaimLine'))
  CREATE INDEX IX_NhcxClaimLine_ClaimSeq ON dbo.NhcxClaimLine (ClaimId, Seq);
GO
