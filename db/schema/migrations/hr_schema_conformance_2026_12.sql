-- =============================================================================
-- Migration: HR suite schema matches the API (Dec 2026)
-- Description: Several HR tables were never created by any script, or were created with columns
--              the API does not map, so the HR screens failed with HTTP 500 and payroll could not
--              save a run:
--                * HrConsultantFeeConfigs, HrVaccinationRecords, HrNeedleStickLogs: no CREATE anywhere.
--                * HrEmployeeCredentials: no PalsExpiryDate, CreatedAt, UpdatedAt (licence alerts, KPIs).
--                * HrPayrollRuns: the API maps TotalGrossDisbursement, TotalPfDeducted, TotalEsiDeducted
--                  and ProcessedAt; the table had TotalGrossPayroll, TotalPfContribution,
--                  TotalEsiContribution and two NOT NULL columns without defaults (RunName,
--                  EmployeeCount), so every insert from the API failed.
--              Guarded and idempotent. Existing data is kept; legacy columns stay and get defaults.
--              Deploy BEFORE the API that writes these tables.
-- Rollback:    db/rollback/rollback_hr_schema_conformance_2026_12.sql
-- =============================================================================

-- 1. Consultant fee configuration (Track B payroll)
IF OBJECT_ID('dbo.HrConsultantFeeConfigs', 'U') IS NULL AND OBJECT_ID('dbo.HrEmployees', 'U') IS NOT NULL
BEGIN
    CREATE TABLE dbo.HrConsultantFeeConfigs (
        HrConsultantFeeConfigId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Id DEFAULT NEWID(),
        HrEmployeeId            UNIQUEIDENTIFIER NOT NULL,
        EffectiveFrom           DATE             NOT NULL,
        MonthlyRetainer         DECIMAL(12,2)    NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Retainer DEFAULT (0),
        OpdSharePercent         DECIMAL(5,2)     NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Opd DEFAULT (0),
        IpdVisitFee             DECIMAL(10,2)    NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Ipd DEFAULT (0),
        SurgeryShareConfigJson  NVARCHAR(MAX)    NULL,
        AdminSurcharge          DECIMAL(10,2)    NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Surcharge DEFAULT (0),
        IsActive                BIT              NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Active DEFAULT (1),
        CreatedAt               DATETIME2        NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Created DEFAULT SYSUTCDATETIME(),
        UpdatedAt               DATETIME2        NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_Updated DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_HrConsultantFeeConfigs PRIMARY KEY CLUSTERED (HrConsultantFeeConfigId),
        CONSTRAINT FK_HrConsultantFeeConfigs_Employee FOREIGN KEY (HrEmployeeId) REFERENCES dbo.HrEmployees (HrEmployeeId)
    );
    CREATE INDEX IX_HrConsultantFeeConfigs_Employee ON dbo.HrConsultantFeeConfigs (HrEmployeeId, IsActive, EffectiveFrom DESC);
END
GO

-- 2. Staff vaccination records
IF OBJECT_ID('dbo.HrVaccinationRecords', 'U') IS NULL AND OBJECT_ID('dbo.HrEmployees', 'U') IS NOT NULL
BEGIN
    CREATE TABLE dbo.HrVaccinationRecords (
        HrVaccinationRecordId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrVaccinationRecords_Id DEFAULT NEWID(),
        HrEmployeeId          UNIQUEIDENTIFIER NOT NULL,
        VaccineName           NVARCHAR(100)    NOT NULL,
        DoseNumber            INT              NOT NULL CONSTRAINT DF_HrVaccinationRecords_Dose DEFAULT (1),
        AdministeredOn        DATE             NOT NULL,
        NextDueDate           DATE             NULL,
        BatchNumber           NVARCHAR(100)    NULL,
        AdministeredBy        NVARCHAR(100)    NULL,
        AntibodyTiterResult   NVARCHAR(50)     NULL,
        CreatedAt             DATETIME2        NOT NULL CONSTRAINT DF_HrVaccinationRecords_Created DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_HrVaccinationRecords PRIMARY KEY CLUSTERED (HrVaccinationRecordId),
        CONSTRAINT FK_HrVaccinationRecords_Employee FOREIGN KEY (HrEmployeeId) REFERENCES dbo.HrEmployees (HrEmployeeId)
    );
    CREATE INDEX IX_HrVaccinationRecords_Employee ON dbo.HrVaccinationRecords (HrEmployeeId, NextDueDate);
END
GO

-- 3. Needle-stick / PEP incidents
IF OBJECT_ID('dbo.HrNeedleStickLogs', 'U') IS NULL AND OBJECT_ID('dbo.HrEmployees', 'U') IS NOT NULL
BEGIN
    CREATE TABLE dbo.HrNeedleStickLogs (
        HrNeedleStickLogId  UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrNeedleStickLogs_Id DEFAULT NEWID(),
        HrEmployeeId        UNIQUEIDENTIFIER NOT NULL,
        IncidentDateTime    DATETIME2        NOT NULL,
        SourcePatientStatus NVARCHAR(50)     NULL,
        PepStarted          BIT              NOT NULL CONSTRAINT DF_HrNeedleStickLogs_Pep DEFAULT (0),
        PepStartDate        DATETIME2        NULL,
        ReportedBy          NVARCHAR(100)    NOT NULL,
        Notes               NVARCHAR(500)    NULL,
        CreatedAt           DATETIME2        NOT NULL CONSTRAINT DF_HrNeedleStickLogs_Created DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_HrNeedleStickLogs PRIMARY KEY CLUSTERED (HrNeedleStickLogId),
        CONSTRAINT FK_HrNeedleStickLogs_Employee FOREIGN KEY (HrEmployeeId) REFERENCES dbo.HrEmployees (HrEmployeeId)
    );
    CREATE INDEX IX_HrNeedleStickLogs_Employee ON dbo.HrNeedleStickLogs (HrEmployeeId, IncidentDateTime DESC);
END
GO

-- 4. Credentials: PALS expiry and audit times
IF OBJECT_ID('dbo.HrEmployeeCredentials', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'PalsExpiryDate') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD PalsExpiryDate DATE NULL;
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrEmployeeCredentials_Created DEFAULT SYSUTCDATETIME();
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'UpdatedAt') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD UpdatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrEmployeeCredentials_Updated DEFAULT SYSUTCDATETIME();
END
GO

-- 5. Payroll runs: the columns the API writes, and defaults on the legacy NOT NULL columns it does not
IF OBJECT_ID('dbo.HrPayrollRuns', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalGrossDisbursement') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalGrossDisbursement DECIMAL(15,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_GrossDisb DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalPfDeducted') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalPfDeducted DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_PfDed DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalEsiDeducted') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalEsiDeducted DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_EsiDed DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'ProcessedAt') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD ProcessedAt DATETIME2 NOT NULL CONSTRAINT DF_HrPayrollRuns_ProcessedAt DEFAULT SYSUTCDATETIME();
END
GO

DECLARE @legacy TABLE (ColumnName SYSNAME, DefaultSql NVARCHAR(50));
INSERT INTO @legacy VALUES (N'RunName', N'(N'''')'), (N'EmployeeCount', N'(0)'), (N'TotalGrossPayroll', N'(0)'),
                           (N'TotalPfContribution', N'(0)'), (N'TotalEsiContribution', N'(0)');
DECLARE @col SYSNAME, @def NVARCHAR(50), @sql NVARCHAR(400);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT ColumnName, DefaultSql FROM @legacy;
OPEN c; FETCH NEXT FROM c INTO @col, @def;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF COL_LENGTH('dbo.HrPayrollRuns', @col) IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM sys.default_constraints d
                       JOIN sys.columns cl ON cl.object_id = d.parent_object_id AND cl.column_id = d.parent_column_id
                       WHERE d.parent_object_id = OBJECT_ID('dbo.HrPayrollRuns') AND cl.name = @col)
    BEGIN
        SET @sql = N'ALTER TABLE dbo.HrPayrollRuns ADD CONSTRAINT ' + QUOTENAME(N'DF_HrPayrollRuns_Legacy_' + @col) + N' DEFAULT ' + @def + N' FOR ' + QUOTENAME(@col) + N';';
        EXEC sp_executesql @sql;
    END
    FETCH NEXT FROM c INTO @col, @def;
END
CLOSE c; DEALLOCATE c;
GO
