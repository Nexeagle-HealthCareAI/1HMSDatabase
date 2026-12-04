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
--                * Tables created before a column joined their CREATE script miss it on Dev, e.g.
--                  HrEmployees.UserId, which broke rosters, leave and attendance exceptions.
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

-- 6. Every other column the API maps. A table created before a column was added to its CREATE script
--    (HrEmployees.UserId on Dev, for example) never received that column, because the table scripts only
--    create missing tables. Each column is added only when absent, with the type its CREATE script gives
--    it; a NOT NULL column without a default gets a neutral one so existing rows stay valid. These columns
--    belong to the canonical HR schema, so the rollback leaves them in place.
IF OBJECT_ID('dbo.HrAttendanceLogs', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'AttendanceDate') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD AttendanceDate DATE NOT NULL CONSTRAINT DF_HrAttendanceLogs_AttendanceDate_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'BiometricDeviceId') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD BiometricDeviceId NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrAttendanceLogs_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'GeoLocation') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD GeoLocation NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrAttendanceLogs_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'Notes') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD Notes NVARCHAR(300) NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'OverriddenAt') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD OverriddenAt DATETIME2(3) NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'OverriddenByUserId') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD OverriddenByUserId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'OverrideReason') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD OverrideReason NVARCHAR(300) NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'OvertimeHours') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD OvertimeHours DECIMAL(5,2) NOT NULL CONSTRAINT DF_HrAttendanceLogs_OvertimeHours_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'PunchIn') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD PunchIn DATETIME2 NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'PunchOut') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD PunchOut DATETIME2 NULL;
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'PunchSource') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD PunchSource NVARCHAR(50) NOT NULL CONSTRAINT DF_HrAttendanceLogs_PunchSource_Conform DEFAULT ('BIOMETRIC');
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'Status') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD Status NVARCHAR(30) NOT NULL CONSTRAINT DF_HrAttendanceLogs_Status_Conform DEFAULT ('PRESENT');
    IF COL_LENGTH('dbo.HrAttendanceLogs', 'TotalHoursWorked') IS NULL
        ALTER TABLE dbo.HrAttendanceLogs ADD TotalHoursWorked DECIMAL(5,2) NULL;
END
GO
IF OBJECT_ID('dbo.HrBiometricDevices', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrBiometricDevices', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_HrBiometricDevices_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrBiometricDevices', 'CreatedBy') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD CreatedBy NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrBiometricDevices', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrBiometricDevices_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrBiometricDevices', 'IsActive') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD IsActive BIT NOT NULL CONSTRAINT DF_HrBiometricDevices_IsActive_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrBiometricDevices', 'LastAttlogStamp') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD LastAttlogStamp NVARCHAR(50) NULL;
    IF COL_LENGTH('dbo.HrBiometricDevices', 'LastPunchTime') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD LastPunchTime DATETIME2(0) NULL;
    IF COL_LENGTH('dbo.HrBiometricDevices', 'LastSeenAt') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD LastSeenAt DATETIME2(3) NULL;
    IF COL_LENGTH('dbo.HrBiometricDevices', 'LastSeenIp') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD LastSeenIp NVARCHAR(64) NULL;
    IF COL_LENGTH('dbo.HrBiometricDevices', 'Location') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD Location NVARCHAR(200) NULL;
    IF COL_LENGTH('dbo.HrBiometricDevices', 'Model') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD Model NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrBiometricDevices', 'Name') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD Name NVARCHAR(100) NOT NULL CONSTRAINT DF_HrBiometricDevices_Name_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrBiometricDevices', 'SerialNumber') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD SerialNumber NVARCHAR(64) NOT NULL CONSTRAINT DF_HrBiometricDevices_SerialNumber_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrBiometricDevices', 'TokenHash') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD TokenHash NVARCHAR(128) NOT NULL CONSTRAINT DF_HrBiometricDevices_TokenHash_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrBiometricDevices', 'Vendor') IS NULL
        ALTER TABLE dbo.HrBiometricDevices ADD Vendor NVARCHAR(50) NOT NULL CONSTRAINT DF_HrBiometricDevices_Vendor_Conform DEFAULT ('ZKTECO');
END
GO
IF OBJECT_ID('dbo.HrBiometricPunches', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrBiometricPunches', 'DeviceUserId') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD DeviceUserId NVARCHAR(50) NOT NULL CONSTRAINT DF_HrBiometricPunches_DeviceUserId_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrBiometricPunches', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrBiometricPunches_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrBiometricPunches', 'HrBiometricDeviceId') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD HrBiometricDeviceId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrBiometricPunches_HrBiometricDeviceId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrBiometricPunches', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD HrEmployeeId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrBiometricPunches', 'PunchTime') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD PunchTime DATETIME2(0) NOT NULL CONSTRAINT DF_HrBiometricPunches_PunchTime_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrBiometricPunches', 'RawLine') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD RawLine NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.HrBiometricPunches', 'ReceivedAt') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD ReceivedAt DATETIME2(3) NOT NULL CONSTRAINT DF_HrBiometricPunches_ReceivedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrBiometricPunches', 'StateCode') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD StateCode INT NULL;
    IF COL_LENGTH('dbo.HrBiometricPunches', 'VerifyType') IS NULL
        ALTER TABLE dbo.HrBiometricPunches ADD VerifyType INT NULL;
END
GO
IF OBJECT_ID('dbo.HrConsultantFeeConfigs', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'AdminSurcharge') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD AdminSurcharge DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_AdminSurcharge_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'EffectiveFrom') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD EffectiveFrom DATE NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_EffectiveFrom_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'IpdVisitFee') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD IpdVisitFee DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_IpdVisitFee_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'IsActive') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD IsActive BIT NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_IsActive_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'MonthlyRetainer') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD MonthlyRetainer DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_MonthlyRetainer_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'OpdSharePercent') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD OpdSharePercent DECIMAL(5,2) NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_OpdSharePercent_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'SurgeryShareConfigJson') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD SurgeryShareConfigJson NVARCHAR(MAX) NULL;
    IF COL_LENGTH('dbo.HrConsultantFeeConfigs', 'UpdatedAt') IS NULL
        ALTER TABLE dbo.HrConsultantFeeConfigs ADD UpdatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrConsultantFeeConfigs_UpdatedAt_Conform DEFAULT (SYSUTCDATETIME());
END
GO
IF OBJECT_ID('dbo.HrDutyRosters', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrDutyRosters', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrDutyRosters_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrDutyRosters', 'CreatedBy') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD CreatedBy NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrDutyRosters', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrDutyRosters_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrDutyRosters', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrDutyRosters_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrDutyRosters', 'HrHospitalShiftId') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD HrHospitalShiftId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrDutyRosters_HrHospitalShiftId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrDutyRosters', 'IsOnCall') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD IsOnCall BIT NOT NULL CONSTRAINT DF_HrDutyRosters_IsOnCall_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrDutyRosters', 'RestPeriodViolation') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD RestPeriodViolation BIT NOT NULL CONSTRAINT DF_HrDutyRosters_RestPeriodViolation_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrDutyRosters', 'RosterDate') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD RosterDate DATE NOT NULL CONSTRAINT DF_HrDutyRosters_RosterDate_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrDutyRosters', 'Status') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD Status NVARCHAR(30) NOT NULL CONSTRAINT DF_HrDutyRosters_Status_Conform DEFAULT ('SCHEDULED');
    IF COL_LENGTH('dbo.HrDutyRosters', 'SwappedWithRosterId') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD SwappedWithRosterId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrDutyRosters', 'ViolationMessage') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD ViolationMessage NVARCHAR(300) NULL;
    IF COL_LENGTH('dbo.HrDutyRosters', 'WardId') IS NULL
        ALTER TABLE dbo.HrDutyRosters ADD WardId UNIQUEIDENTIFIER NULL;
END
GO
IF OBJECT_ID('dbo.HrEmployees', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrEmployees', 'AadhaarNumberHash') IS NULL
        ALTER TABLE dbo.HrEmployees ADD AadhaarNumberHash NVARCHAR(128) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'BankAccountNumber') IS NULL
        ALTER TABLE dbo.HrEmployees ADD BankAccountNumber NVARCHAR(50) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'BankIfsc') IS NULL
        ALTER TABLE dbo.HrEmployees ADD BankIfsc NVARCHAR(20) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'BankName') IS NULL
        ALTER TABLE dbo.HrEmployees ADD BankName NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'BloodGroup') IS NULL
        ALTER TABLE dbo.HrEmployees ADD BloodGroup NVARCHAR(10) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'ContactNumber') IS NULL
        ALTER TABLE dbo.HrEmployees ADD ContactNumber NVARCHAR(20) NOT NULL CONSTRAINT DF_HrEmployees_ContactNumber_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrEmployees ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrEmployees_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrEmployees', 'CreatedBy') IS NULL
        ALTER TABLE dbo.HrEmployees ADD CreatedBy NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'DateOfBirth') IS NULL
        ALTER TABLE dbo.HrEmployees ADD DateOfBirth DATE NOT NULL CONSTRAINT DF_HrEmployees_DateOfBirth_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrEmployees', 'DateOfJoining') IS NULL
        ALTER TABLE dbo.HrEmployees ADD DateOfJoining DATE NOT NULL CONSTRAINT DF_HrEmployees_DateOfJoining_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrEmployees', 'DepartmentId') IS NULL
        ALTER TABLE dbo.HrEmployees ADD DepartmentId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrEmployees_DepartmentId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrEmployees', 'Designation') IS NULL
        ALTER TABLE dbo.HrEmployees ADD Designation NVARCHAR(100) NOT NULL CONSTRAINT DF_HrEmployees_Designation_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'Email') IS NULL
        ALTER TABLE dbo.HrEmployees ADD Email NVARCHAR(150) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'EmployeeCode') IS NULL
        ALTER TABLE dbo.HrEmployees ADD EmployeeCode NVARCHAR(50) NOT NULL CONSTRAINT DF_HrEmployees_EmployeeCode_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'EmploymentType') IS NULL
        ALTER TABLE dbo.HrEmployees ADD EmploymentType NVARCHAR(50) NOT NULL CONSTRAINT DF_HrEmployees_EmploymentType_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'EsiNumber') IS NULL
        ALTER TABLE dbo.HrEmployees ADD EsiNumber NVARCHAR(30) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'FirstName') IS NULL
        ALTER TABLE dbo.HrEmployees ADD FirstName NVARCHAR(100) NOT NULL CONSTRAINT DF_HrEmployees_FirstName_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'Gender') IS NULL
        ALTER TABLE dbo.HrEmployees ADD Gender NVARCHAR(20) NOT NULL CONSTRAINT DF_HrEmployees_Gender_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrEmployees ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrEmployees_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrEmployees', 'IsActive') IS NULL
        ALTER TABLE dbo.HrEmployees ADD IsActive BIT NOT NULL CONSTRAINT DF_HrEmployees_IsActive_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrEmployees', 'LastName') IS NULL
        ALTER TABLE dbo.HrEmployees ADD LastName NVARCHAR(100) NOT NULL CONSTRAINT DF_HrEmployees_LastName_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'PanNumber') IS NULL
        ALTER TABLE dbo.HrEmployees ADD PanNumber NVARCHAR(20) NOT NULL CONSTRAINT DF_HrEmployees_PanNumber_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployees', 'PayrollTrack') IS NULL
        ALTER TABLE dbo.HrEmployees ADD PayrollTrack NVARCHAR(30) NOT NULL CONSTRAINT DF_HrEmployees_PayrollTrack_Conform DEFAULT ('TRACK_A_SALARIED');
    IF COL_LENGTH('dbo.HrEmployees', 'PhotoObjectUrl') IS NULL
        ALTER TABLE dbo.HrEmployees ADD PhotoObjectUrl NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'ProbationEndDate') IS NULL
        ALTER TABLE dbo.HrEmployees ADD ProbationEndDate DATE NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'ReportingManagerId') IS NULL
        ALTER TABLE dbo.HrEmployees ADD ReportingManagerId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'RowVersion') IS NULL
        ALTER TABLE dbo.HrEmployees ADD RowVersion ROWVERSION NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'Status') IS NULL
        ALTER TABLE dbo.HrEmployees ADD Status NVARCHAR(20) NOT NULL CONSTRAINT DF_HrEmployees_Status_Conform DEFAULT ('ACTIVE');
    IF COL_LENGTH('dbo.HrEmployees', 'UanNumber') IS NULL
        ALTER TABLE dbo.HrEmployees ADD UanNumber NVARCHAR(30) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'UpdatedAt') IS NULL
        ALTER TABLE dbo.HrEmployees ADD UpdatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrEmployees_UpdatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrEmployees', 'UpdatedBy') IS NULL
        ALTER TABLE dbo.HrEmployees ADD UpdatedBy NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrEmployees', 'UserId') IS NULL
        ALTER TABLE dbo.HrEmployees ADD UserId UNIQUEIDENTIFIER NULL;
END
GO
IF OBJECT_ID('dbo.HrEmployeeCredentials', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'AclsExpiryDate') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD AclsExpiryDate DATE NULL;
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'BlsExpiryDate') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD BlsExpiryDate DATE NULL;
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'CouncilName') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD CouncilName NVARCHAR(150) NOT NULL CONSTRAINT DF_HrEmployeeCredentials_CouncilName_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrEmployeeCredentials_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'DegreeCompletionYear') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD DegreeCompletionYear INT NOT NULL CONSTRAINT DF_HrEmployeeCredentials_DegreeCompletionYear_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'DocumentScanUrl') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD DocumentScanUrl NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrEmployeeCredentials_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'IsVerified') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD IsVerified BIT NOT NULL CONSTRAINT DF_HrEmployeeCredentials_IsVerified_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'LicenseValidUntil') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD LicenseValidUntil DATE NOT NULL CONSTRAINT DF_HrEmployeeCredentials_LicenseValidUntil_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'PalsExpiryDate') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD PalsExpiryDate DATE NULL;
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'QualificationDegree') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD QualificationDegree NVARCHAR(100) NOT NULL CONSTRAINT DF_HrEmployeeCredentials_QualificationDegree_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'RegistrationNumber') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD RegistrationNumber NVARCHAR(100) NOT NULL CONSTRAINT DF_HrEmployeeCredentials_RegistrationNumber_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'UpdatedAt') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD UpdatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrEmployeeCredentials_UpdatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'VerifiedAt') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD VerifiedAt DATETIME2 NULL;
    IF COL_LENGTH('dbo.HrEmployeeCredentials', 'VerifiedByUserId') IS NULL
        ALTER TABLE dbo.HrEmployeeCredentials ADD VerifiedByUserId UNIQUEIDENTIFIER NULL;
END
GO
IF OBJECT_ID('dbo.HrEmployeeDeviceUsers', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrEmployeeDeviceUsers', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrEmployeeDeviceUsers ADD CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_HrEmployeeDeviceUsers_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrEmployeeDeviceUsers', 'CreatedBy') IS NULL
        ALTER TABLE dbo.HrEmployeeDeviceUsers ADD CreatedBy NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrEmployeeDeviceUsers', 'DeviceUserId') IS NULL
        ALTER TABLE dbo.HrEmployeeDeviceUsers ADD DeviceUserId NVARCHAR(50) NOT NULL CONSTRAINT DF_HrEmployeeDeviceUsers_DeviceUserId_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrEmployeeDeviceUsers', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrEmployeeDeviceUsers ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrEmployeeDeviceUsers_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrEmployeeDeviceUsers', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrEmployeeDeviceUsers ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrEmployeeDeviceUsers_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
END
GO
IF OBJECT_ID('dbo.HrHolidays', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrHolidays', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrHolidays ADD CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_HrHolidays_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrHolidays', 'CreatedByUserId') IS NULL
        ALTER TABLE dbo.HrHolidays ADD CreatedByUserId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrHolidays', 'HolidayDate') IS NULL
        ALTER TABLE dbo.HrHolidays ADD HolidayDate DATE NOT NULL CONSTRAINT DF_HrHolidays_HolidayDate_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrHolidays', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrHolidays ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrHolidays_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrHolidays', 'Name') IS NULL
        ALTER TABLE dbo.HrHolidays ADD Name NVARCHAR(120) NOT NULL CONSTRAINT DF_HrHolidays_Name_Conform DEFAULT (N'');
END
GO
IF OBJECT_ID('dbo.HrHospitalShifts', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrHospitalShifts', 'ApplicableRolesJson') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD ApplicableRolesJson NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.HrHospitalShifts', 'CalloutFeeAmount') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD CalloutFeeAmount DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrHospitalShifts_CalloutFeeAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrHospitalShifts', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrHospitalShifts_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrHospitalShifts', 'EndTime') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD EndTime TIME NOT NULL CONSTRAINT DF_HrHospitalShifts_EndTime_Conform DEFAULT ('00:00');
    IF COL_LENGTH('dbo.HrHospitalShifts', 'GracePeriodMinutes') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD GracePeriodMinutes INT NOT NULL CONSTRAINT DF_HrHospitalShifts_GracePeriodMinutes_Conform DEFAULT (15);
    IF COL_LENGTH('dbo.HrHospitalShifts', 'HandoverBufferMinutes') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD HandoverBufferMinutes INT NOT NULL CONSTRAINT DF_HrHospitalShifts_HandoverBufferMinutes_Conform DEFAULT (15);
    IF COL_LENGTH('dbo.HrHospitalShifts', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrHospitalShifts_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrHospitalShifts', 'IsActive') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD IsActive BIT NOT NULL CONSTRAINT DF_HrHospitalShifts_IsActive_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrHospitalShifts', 'NightAllowanceAmount') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD NightAllowanceAmount DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrHospitalShifts_NightAllowanceAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrHospitalShifts', 'ShiftCode') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD ShiftCode NVARCHAR(20) NOT NULL CONSTRAINT DF_HrHospitalShifts_ShiftCode_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrHospitalShifts', 'ShiftName') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD ShiftName NVARCHAR(100) NOT NULL CONSTRAINT DF_HrHospitalShifts_ShiftName_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrHospitalShifts', 'StartTime') IS NULL
        ALTER TABLE dbo.HrHospitalShifts ADD StartTime TIME NOT NULL CONSTRAINT DF_HrHospitalShifts_StartTime_Conform DEFAULT ('00:00');
END
GO
IF OBJECT_ID('dbo.HrLeaveBalances', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrLeaveBalances', 'CasualLeaveBalance') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD CasualLeaveBalance DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_CasualLeaveBalance_Conform DEFAULT (12.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'CasualLeaveUsed') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD CasualLeaveUsed DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_CasualLeaveUsed_Conform DEFAULT (0.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'CmeLeaveBalance') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD CmeLeaveBalance DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_CmeLeaveBalance_Conform DEFAULT (5.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'CompOffBalance') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD CompOffBalance DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_CompOffBalance_Conform DEFAULT (0.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'EarnedLeaveBalance') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD EarnedLeaveBalance DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_EarnedLeaveBalance_Conform DEFAULT (15.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'EarnedLeaveUsed') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD EarnedLeaveUsed DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_EarnedLeaveUsed_Conform DEFAULT (0.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrLeaveBalances_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrLeaveBalances', 'MaternityLeaveBalance') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD MaternityLeaveBalance DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_MaternityLeaveBalance_Conform DEFAULT (0.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'SickLeaveBalance') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD SickLeaveBalance DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_SickLeaveBalance_Conform DEFAULT (12.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'SickLeaveUsed') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD SickLeaveUsed DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveBalances_SickLeaveUsed_Conform DEFAULT (0.0);
    IF COL_LENGTH('dbo.HrLeaveBalances', 'UpdatedAt') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD UpdatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrLeaveBalances_UpdatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrLeaveBalances', 'Year') IS NULL
        ALTER TABLE dbo.HrLeaveBalances ADD Year INT NOT NULL CONSTRAINT DF_HrLeaveBalances_Year_Conform DEFAULT (0);
END
GO
IF OBJECT_ID('dbo.HrLeaveRequests', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrLeaveRequests', 'ApprovedAt') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD ApprovedAt DATETIME2 NULL;
    IF COL_LENGTH('dbo.HrLeaveRequests', 'ApprovedByUserId') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD ApprovedByUserId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrLeaveRequests', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrLeaveRequests_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrLeaveRequests', 'EndDate') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD EndDate DATE NOT NULL CONSTRAINT DF_HrLeaveRequests_EndDate_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrLeaveRequests', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrLeaveRequests_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrLeaveRequests', 'LeaveType') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD LeaveType NVARCHAR(30) NOT NULL CONSTRAINT DF_HrLeaveRequests_LeaveType_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrLeaveRequests', 'MedicalCertificateUrl') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD MedicalCertificateUrl NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.HrLeaveRequests', 'Reason') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD Reason NVARCHAR(500) NOT NULL CONSTRAINT DF_HrLeaveRequests_Reason_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrLeaveRequests', 'RejectionReason') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD RejectionReason NVARCHAR(300) NULL;
    IF COL_LENGTH('dbo.HrLeaveRequests', 'StartDate') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD StartDate DATE NOT NULL CONSTRAINT DF_HrLeaveRequests_StartDate_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrLeaveRequests', 'Status') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD Status NVARCHAR(30) NOT NULL CONSTRAINT DF_HrLeaveRequests_Status_Conform DEFAULT ('PENDING');
    IF COL_LENGTH('dbo.HrLeaveRequests', 'TotalDays') IS NULL
        ALTER TABLE dbo.HrLeaveRequests ADD TotalDays DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrLeaveRequests_TotalDays_Conform DEFAULT (0);
END
GO
IF OBJECT_ID('dbo.HrNeedleStickLogs', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrNeedleStickLogs_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrNeedleStickLogs_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'IncidentDateTime') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD IncidentDateTime DATETIME2 NOT NULL CONSTRAINT DF_HrNeedleStickLogs_IncidentDateTime_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'Notes') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD Notes NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'PepStartDate') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD PepStartDate DATETIME2 NULL;
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'PepStarted') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD PepStarted BIT NOT NULL CONSTRAINT DF_HrNeedleStickLogs_PepStarted_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'ReportedBy') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD ReportedBy NVARCHAR(100) NOT NULL CONSTRAINT DF_HrNeedleStickLogs_ReportedBy_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrNeedleStickLogs', 'SourcePatientStatus') IS NULL
        ALTER TABLE dbo.HrNeedleStickLogs ADD SourcePatientStatus NVARCHAR(50) NULL;
END
GO
IF OBJECT_ID('dbo.HrPayrollRuns', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrPayrollRuns', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrPayrollRuns_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrPayrollRuns', 'Month') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD Month INT NOT NULL CONSTRAINT DF_HrPayrollRuns_Month_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'ProcessedAt') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD ProcessedAt DATETIME2 NOT NULL CONSTRAINT DF_HrPayrollRuns_ProcessedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrPayrollRuns', 'ProcessedByUserId') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD ProcessedByUserId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrPayrollRuns', 'Status') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD Status NVARCHAR(30) NOT NULL CONSTRAINT DF_HrPayrollRuns_Status_Conform DEFAULT ('DRAFT');
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalEsiDeducted') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalEsiDeducted DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_TotalEsiDeducted_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalGrossDisbursement') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalGrossDisbursement DECIMAL(15,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_TotalGrossDisbursement_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalNetDisbursement') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalNetDisbursement DECIMAL(15,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_TotalNetDisbursement_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalPfDeducted') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalPfDeducted DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_TotalPfDeducted_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'TotalTdsDeducted') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD TotalTdsDeducted DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayrollRuns_TotalTdsDeducted_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayrollRuns', 'Year') IS NULL
        ALTER TABLE dbo.HrPayrollRuns ADD Year INT NOT NULL CONSTRAINT DF_HrPayrollRuns_Year_Conform DEFAULT (0);
END
GO
IF OBJECT_ID('dbo.HrPayrollSettings', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrPayrollSettings', 'HolidayPayable') IS NULL
        ALTER TABLE dbo.HrPayrollSettings ADD HolidayPayable BIT NOT NULL CONSTRAINT DF_HrPayrollSettings_HolidayPayable_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrPayrollSettings', 'HospitalId') IS NULL
        ALTER TABLE dbo.HrPayrollSettings ADD HospitalId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrPayrollSettings_HospitalId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrPayrollSettings', 'UpdatedAt') IS NULL
        ALTER TABLE dbo.HrPayrollSettings ADD UpdatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_HrPayrollSettings_UpdatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrPayrollSettings', 'UpdatedByUserId') IS NULL
        ALTER TABLE dbo.HrPayrollSettings ADD UpdatedByUserId UNIQUEIDENTIFIER NULL;
    IF COL_LENGTH('dbo.HrPayrollSettings', 'WeeklyOffDays') IS NULL
        ALTER TABLE dbo.HrPayrollSettings ADD WeeklyOffDays NVARCHAR(40) NOT NULL CONSTRAINT DF_HrPayrollSettings_WeeklyOffDays_Conform DEFAULT ('SUN');
    IF COL_LENGTH('dbo.HrPayrollSettings', 'WeeklyOffPayable') IS NULL
        ALTER TABLE dbo.HrPayrollSettings ADD WeeklyOffPayable BIT NOT NULL CONSTRAINT DF_HrPayrollSettings_WeeklyOffPayable_Conform DEFAULT (1);
END
GO
IF OBJECT_ID('dbo.HrPayslips', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrPayslips', 'AllowancesEarned') IS NULL
        ALTER TABLE dbo.HrPayslips ADD AllowancesEarned DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_AllowancesEarned_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'BasicEarned') IS NULL
        ALTER TABLE dbo.HrPayslips ADD BasicEarned DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_BasicEarned_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrPayslips ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrPayslips_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrPayslips', 'EsiEmployee') IS NULL
        ALTER TABLE dbo.HrPayslips ADD EsiEmployee DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrPayslips_EsiEmployee_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'EsiEmployer') IS NULL
        ALTER TABLE dbo.HrPayslips ADD EsiEmployer DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrPayslips_EsiEmployer_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'GrossEarnings') IS NULL
        ALTER TABLE dbo.HrPayslips ADD GrossEarnings DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_GrossEarnings_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'HraEarned') IS NULL
        ALTER TABLE dbo.HrPayslips ADD HraEarned DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_HraEarned_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrPayslips ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrPayslips_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrPayslips', 'HrPayrollRunId') IS NULL
        ALTER TABLE dbo.HrPayslips ADD HrPayrollRunId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrPayslips_HrPayrollRunId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrPayslips', 'IncentivesAmount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD IncentivesAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_IncentivesAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'IpdVisitAmount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD IpdVisitAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_IpdVisitAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'IsSentWhatsapp') IS NULL
        ALTER TABLE dbo.HrPayslips ADD IsSentWhatsapp BIT NOT NULL CONSTRAINT DF_HrPayslips_IsSentWhatsapp_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'LoanInstallment') IS NULL
        ALTER TABLE dbo.HrPayslips ADD LoanInstallment DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrPayslips_LoanInstallment_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'NetSalary') IS NULL
        ALTER TABLE dbo.HrPayslips ADD NetSalary DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_NetSalary_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'NightAllowanceAmount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD NightAllowanceAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_NightAllowanceAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'NightShiftCount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD NightShiftCount INT NOT NULL CONSTRAINT DF_HrPayslips_NightShiftCount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'OpdShareAmount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD OpdShareAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_OpdShareAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'OvertimeAmount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD OvertimeAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_OvertimeAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'OvertimeDays') IS NULL
        ALTER TABLE dbo.HrPayslips ADD OvertimeDays DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrPayslips_OvertimeDays_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'PayableDays') IS NULL
        ALTER TABLE dbo.HrPayslips ADD PayableDays DECIMAL(4,1) NOT NULL CONSTRAINT DF_HrPayslips_PayableDays_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'PayrollTrack') IS NULL
        ALTER TABLE dbo.HrPayslips ADD PayrollTrack NVARCHAR(30) NOT NULL CONSTRAINT DF_HrPayslips_PayrollTrack_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrPayslips', 'PayslipNumber') IS NULL
        ALTER TABLE dbo.HrPayslips ADD PayslipNumber NVARCHAR(50) NOT NULL CONSTRAINT DF_HrPayslips_PayslipNumber_Conform DEFAULT (N'');
    IF COL_LENGTH('dbo.HrPayslips', 'PdfUrl') IS NULL
        ALTER TABLE dbo.HrPayslips ADD PdfUrl NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.HrPayslips', 'PfEmployee') IS NULL
        ALTER TABLE dbo.HrPayslips ADD PfEmployee DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrPayslips_PfEmployee_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'PfEmployer') IS NULL
        ALTER TABLE dbo.HrPayslips ADD PfEmployer DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrPayslips_PfEmployer_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'ProfTax') IS NULL
        ALTER TABLE dbo.HrPayslips ADD ProfTax DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrPayslips_ProfTax_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'RetainerAmount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD RetainerAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_RetainerAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'SurgeryShareAmount') IS NULL
        ALTER TABLE dbo.HrPayslips ADD SurgeryShareAmount DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_SurgeryShareAmount_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'TdsDeducted') IS NULL
        ALTER TABLE dbo.HrPayslips ADD TdsDeducted DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrPayslips_TdsDeducted_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'TdsWorkingsJson') IS NULL
        ALTER TABLE dbo.HrPayslips ADD TdsWorkingsJson NVARCHAR(MAX) NULL;
    IF COL_LENGTH('dbo.HrPayslips', 'TotalDaysInMonth') IS NULL
        ALTER TABLE dbo.HrPayslips ADD TotalDaysInMonth INT NOT NULL CONSTRAINT DF_HrPayslips_TotalDaysInMonth_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'TotalDeductions') IS NULL
        ALTER TABLE dbo.HrPayslips ADD TotalDeductions DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrPayslips_TotalDeductions_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrPayslips', 'WhatsappSentAt') IS NULL
        ALTER TABLE dbo.HrPayslips ADD WhatsappSentAt DATETIME2 NULL;
END
GO
IF OBJECT_ID('dbo.HrSalaryStructures', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrSalaryStructures', 'AnnualDeclaredDeductions') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD AnnualDeclaredDeductions DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_AnnualDeclaredDeductions_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'BasicSalary') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD BasicSalary DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_BasicSalary_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrSalaryStructures_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrSalaryStructures', 'DearnessAllowance') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD DearnessAllowance DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_DearnessAllowance_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'EffectiveFrom') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD EffectiveFrom DATE NOT NULL CONSTRAINT DF_HrSalaryStructures_EffectiveFrom_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrSalaryStructures', 'Hra') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD Hra DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_Hra_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrSalaryStructures_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrSalaryStructures', 'IsActive') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD IsActive BIT NOT NULL CONSTRAINT DF_HrSalaryStructures_IsActive_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'IsEsiEligible') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD IsEsiEligible BIT NOT NULL CONSTRAINT DF_HrSalaryStructures_IsEsiEligible_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'IsPfEligible') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD IsPfEligible BIT NOT NULL CONSTRAINT DF_HrSalaryStructures_IsPfEligible_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'MedicalAllowance') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD MedicalAllowance DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_MedicalAllowance_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'MonthlyGrossCtc') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD MonthlyGrossCtc DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_MonthlyGrossCtc_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'NightShiftAllowanceRate') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD NightShiftAllowanceRate DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_NightShiftAllowanceRate_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'ProfessionalTax') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD ProfessionalTax DECIMAL(10,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_ProfessionalTax_Conform DEFAULT (200);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'SpecialAllowance') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD SpecialAllowance DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_SpecialAllowance_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'TaxRegime') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD TaxRegime NVARCHAR(10) NOT NULL CONSTRAINT DF_HrSalaryStructures_TaxRegime_Conform DEFAULT ('NEW');
    IF COL_LENGTH('dbo.HrSalaryStructures', 'UniformAllowance') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD UniformAllowance DECIMAL(12,2) NOT NULL CONSTRAINT DF_HrSalaryStructures_UniformAllowance_Conform DEFAULT (0);
    IF COL_LENGTH('dbo.HrSalaryStructures', 'UpdatedAt') IS NULL
        ALTER TABLE dbo.HrSalaryStructures ADD UpdatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrSalaryStructures_UpdatedAt_Conform DEFAULT (SYSUTCDATETIME());
END
GO
IF OBJECT_ID('dbo.HrVaccinationRecords', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'AdministeredBy') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD AdministeredBy NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'AdministeredOn') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD AdministeredOn DATE NOT NULL CONSTRAINT DF_HrVaccinationRecords_AdministeredOn_Conform DEFAULT (CONVERT(DATE, SYSUTCDATETIME()));
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'AntibodyTiterResult') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD AntibodyTiterResult NVARCHAR(50) NULL;
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'BatchNumber') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD BatchNumber NVARCHAR(100) NULL;
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'CreatedAt') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_HrVaccinationRecords_CreatedAt_Conform DEFAULT (SYSUTCDATETIME());
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'DoseNumber') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD DoseNumber INT NOT NULL CONSTRAINT DF_HrVaccinationRecords_DoseNumber_Conform DEFAULT (1);
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'HrEmployeeId') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD HrEmployeeId UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HrVaccinationRecords_HrEmployeeId_Conform DEFAULT ('00000000-0000-0000-0000-000000000000');
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'NextDueDate') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD NextDueDate DATE NULL;
    IF COL_LENGTH('dbo.HrVaccinationRecords', 'VaccineName') IS NULL
        ALTER TABLE dbo.HrVaccinationRecords ADD VaccineName NVARCHAR(100) NOT NULL CONSTRAINT DF_HrVaccinationRecords_VaccineName_Conform DEFAULT (N'');
END
GO

-- 7. Legacy columns the API does not map. A NOT NULL column without a default that EF never writes
--    makes every insert from the API fail (HrPayrollRuns.RunName was one). Any such column on an HR
--    table gets a neutral default; columns the API maps are left alone.
DECLARE @mapped TABLE (TableName SYSNAME, ColumnName SYSNAME);
INSERT INTO @mapped (TableName, ColumnName) VALUES
    (N'HrAttendanceLogs', N'AttendanceDate'),
    (N'HrAttendanceLogs', N'BiometricDeviceId'),
    (N'HrAttendanceLogs', N'CreatedAt'),
    (N'HrAttendanceLogs', N'GeoLocation'),
    (N'HrAttendanceLogs', N'HrAttendanceLogId'),
    (N'HrAttendanceLogs', N'HrEmployeeId'),
    (N'HrAttendanceLogs', N'Notes'),
    (N'HrAttendanceLogs', N'OverriddenAt'),
    (N'HrAttendanceLogs', N'OverriddenByUserId'),
    (N'HrAttendanceLogs', N'OverrideReason'),
    (N'HrAttendanceLogs', N'OvertimeHours'),
    (N'HrAttendanceLogs', N'PunchIn'),
    (N'HrAttendanceLogs', N'PunchOut'),
    (N'HrAttendanceLogs', N'PunchSource'),
    (N'HrAttendanceLogs', N'Status'),
    (N'HrAttendanceLogs', N'TotalHoursWorked'),
    (N'HrBiometricDevices', N'CreatedAt'),
    (N'HrBiometricDevices', N'CreatedBy'),
    (N'HrBiometricDevices', N'HospitalId'),
    (N'HrBiometricDevices', N'HrBiometricDeviceId'),
    (N'HrBiometricDevices', N'IsActive'),
    (N'HrBiometricDevices', N'LastAttlogStamp'),
    (N'HrBiometricDevices', N'LastPunchTime'),
    (N'HrBiometricDevices', N'LastSeenAt'),
    (N'HrBiometricDevices', N'LastSeenIp'),
    (N'HrBiometricDevices', N'Location'),
    (N'HrBiometricDevices', N'Model'),
    (N'HrBiometricDevices', N'Name'),
    (N'HrBiometricDevices', N'SerialNumber'),
    (N'HrBiometricDevices', N'TokenHash'),
    (N'HrBiometricDevices', N'Vendor'),
    (N'HrBiometricPunches', N'DeviceUserId'),
    (N'HrBiometricPunches', N'HospitalId'),
    (N'HrBiometricPunches', N'HrBiometricDeviceId'),
    (N'HrBiometricPunches', N'HrBiometricPunchId'),
    (N'HrBiometricPunches', N'HrEmployeeId'),
    (N'HrBiometricPunches', N'PunchTime'),
    (N'HrBiometricPunches', N'RawLine'),
    (N'HrBiometricPunches', N'ReceivedAt'),
    (N'HrBiometricPunches', N'StateCode'),
    (N'HrBiometricPunches', N'VerifyType'),
    (N'HrConsultantFeeConfigs', N'AdminSurcharge'),
    (N'HrConsultantFeeConfigs', N'CreatedAt'),
    (N'HrConsultantFeeConfigs', N'EffectiveFrom'),
    (N'HrConsultantFeeConfigs', N'HrConsultantFeeConfigId'),
    (N'HrConsultantFeeConfigs', N'HrEmployeeId'),
    (N'HrConsultantFeeConfigs', N'IpdVisitFee'),
    (N'HrConsultantFeeConfigs', N'IsActive'),
    (N'HrConsultantFeeConfigs', N'MonthlyRetainer'),
    (N'HrConsultantFeeConfigs', N'OpdSharePercent'),
    (N'HrConsultantFeeConfigs', N'SurgeryShareConfigJson'),
    (N'HrConsultantFeeConfigs', N'UpdatedAt'),
    (N'HrDutyRosters', N'CreatedAt'),
    (N'HrDutyRosters', N'CreatedBy'),
    (N'HrDutyRosters', N'HospitalId'),
    (N'HrDutyRosters', N'HrDutyRosterId'),
    (N'HrDutyRosters', N'HrEmployeeId'),
    (N'HrDutyRosters', N'HrHospitalShiftId'),
    (N'HrDutyRosters', N'IsOnCall'),
    (N'HrDutyRosters', N'RestPeriodViolation'),
    (N'HrDutyRosters', N'RosterDate'),
    (N'HrDutyRosters', N'Status'),
    (N'HrDutyRosters', N'SwappedWithRosterId'),
    (N'HrDutyRosters', N'ViolationMessage'),
    (N'HrDutyRosters', N'WardId'),
    (N'HrEmployees', N'AadhaarNumberHash'),
    (N'HrEmployees', N'BankAccountNumber'),
    (N'HrEmployees', N'BankIfsc'),
    (N'HrEmployees', N'BankName'),
    (N'HrEmployees', N'BloodGroup'),
    (N'HrEmployees', N'ContactNumber'),
    (N'HrEmployees', N'CreatedAt'),
    (N'HrEmployees', N'CreatedBy'),
    (N'HrEmployees', N'DateOfBirth'),
    (N'HrEmployees', N'DateOfJoining'),
    (N'HrEmployees', N'DepartmentId'),
    (N'HrEmployees', N'Designation'),
    (N'HrEmployees', N'Email'),
    (N'HrEmployees', N'EmployeeCode'),
    (N'HrEmployees', N'EmploymentType'),
    (N'HrEmployees', N'EsiNumber'),
    (N'HrEmployees', N'FirstName'),
    (N'HrEmployees', N'Gender'),
    (N'HrEmployees', N'HospitalId'),
    (N'HrEmployees', N'HrEmployeeId'),
    (N'HrEmployees', N'IsActive'),
    (N'HrEmployees', N'LastName'),
    (N'HrEmployees', N'PanNumber'),
    (N'HrEmployees', N'PayrollTrack'),
    (N'HrEmployees', N'PhotoObjectUrl'),
    (N'HrEmployees', N'ProbationEndDate'),
    (N'HrEmployees', N'ReportingManagerId'),
    (N'HrEmployees', N'RowVersion'),
    (N'HrEmployees', N'Status'),
    (N'HrEmployees', N'UanNumber'),
    (N'HrEmployees', N'UpdatedAt'),
    (N'HrEmployees', N'UpdatedBy'),
    (N'HrEmployees', N'UserId'),
    (N'HrEmployeeCredentials', N'AclsExpiryDate'),
    (N'HrEmployeeCredentials', N'BlsExpiryDate'),
    (N'HrEmployeeCredentials', N'CouncilName'),
    (N'HrEmployeeCredentials', N'CreatedAt'),
    (N'HrEmployeeCredentials', N'DegreeCompletionYear'),
    (N'HrEmployeeCredentials', N'DocumentScanUrl'),
    (N'HrEmployeeCredentials', N'HrEmployeeCredentialId'),
    (N'HrEmployeeCredentials', N'HrEmployeeId'),
    (N'HrEmployeeCredentials', N'IsVerified'),
    (N'HrEmployeeCredentials', N'LicenseValidUntil'),
    (N'HrEmployeeCredentials', N'PalsExpiryDate'),
    (N'HrEmployeeCredentials', N'QualificationDegree'),
    (N'HrEmployeeCredentials', N'RegistrationNumber'),
    (N'HrEmployeeCredentials', N'UpdatedAt'),
    (N'HrEmployeeCredentials', N'VerifiedAt'),
    (N'HrEmployeeCredentials', N'VerifiedByUserId'),
    (N'HrEmployeeDeviceUsers', N'CreatedAt'),
    (N'HrEmployeeDeviceUsers', N'CreatedBy'),
    (N'HrEmployeeDeviceUsers', N'DeviceUserId'),
    (N'HrEmployeeDeviceUsers', N'HospitalId'),
    (N'HrEmployeeDeviceUsers', N'HrEmployeeDeviceUserId'),
    (N'HrEmployeeDeviceUsers', N'HrEmployeeId'),
    (N'HrHolidays', N'CreatedAt'),
    (N'HrHolidays', N'CreatedByUserId'),
    (N'HrHolidays', N'HolidayDate'),
    (N'HrHolidays', N'HospitalId'),
    (N'HrHolidays', N'HrHolidayId'),
    (N'HrHolidays', N'Name'),
    (N'HrHospitalShifts', N'ApplicableRolesJson'),
    (N'HrHospitalShifts', N'CalloutFeeAmount'),
    (N'HrHospitalShifts', N'CreatedAt'),
    (N'HrHospitalShifts', N'EndTime'),
    (N'HrHospitalShifts', N'GracePeriodMinutes'),
    (N'HrHospitalShifts', N'HandoverBufferMinutes'),
    (N'HrHospitalShifts', N'HospitalId'),
    (N'HrHospitalShifts', N'HrHospitalShiftId'),
    (N'HrHospitalShifts', N'IsActive'),
    (N'HrHospitalShifts', N'NightAllowanceAmount'),
    (N'HrHospitalShifts', N'ShiftCode'),
    (N'HrHospitalShifts', N'ShiftName'),
    (N'HrHospitalShifts', N'StartTime'),
    (N'HrLeaveBalances', N'CasualLeaveBalance'),
    (N'HrLeaveBalances', N'CasualLeaveUsed'),
    (N'HrLeaveBalances', N'CmeLeaveBalance'),
    (N'HrLeaveBalances', N'CompOffBalance'),
    (N'HrLeaveBalances', N'EarnedLeaveBalance'),
    (N'HrLeaveBalances', N'EarnedLeaveUsed'),
    (N'HrLeaveBalances', N'HrEmployeeId'),
    (N'HrLeaveBalances', N'HrLeaveBalanceId'),
    (N'HrLeaveBalances', N'MaternityLeaveBalance'),
    (N'HrLeaveBalances', N'SickLeaveBalance'),
    (N'HrLeaveBalances', N'SickLeaveUsed'),
    (N'HrLeaveBalances', N'UpdatedAt'),
    (N'HrLeaveBalances', N'Year'),
    (N'HrLeaveRequests', N'ApprovedAt'),
    (N'HrLeaveRequests', N'ApprovedByUserId'),
    (N'HrLeaveRequests', N'CreatedAt'),
    (N'HrLeaveRequests', N'EndDate'),
    (N'HrLeaveRequests', N'HrEmployeeId'),
    (N'HrLeaveRequests', N'HrLeaveRequestId'),
    (N'HrLeaveRequests', N'LeaveType'),
    (N'HrLeaveRequests', N'MedicalCertificateUrl'),
    (N'HrLeaveRequests', N'Reason'),
    (N'HrLeaveRequests', N'RejectionReason'),
    (N'HrLeaveRequests', N'StartDate'),
    (N'HrLeaveRequests', N'Status'),
    (N'HrLeaveRequests', N'TotalDays'),
    (N'HrNeedleStickLogs', N'CreatedAt'),
    (N'HrNeedleStickLogs', N'HrEmployeeId'),
    (N'HrNeedleStickLogs', N'HrNeedleStickLogId'),
    (N'HrNeedleStickLogs', N'IncidentDateTime'),
    (N'HrNeedleStickLogs', N'Notes'),
    (N'HrNeedleStickLogs', N'PepStartDate'),
    (N'HrNeedleStickLogs', N'PepStarted'),
    (N'HrNeedleStickLogs', N'ReportedBy'),
    (N'HrNeedleStickLogs', N'SourcePatientStatus'),
    (N'HrPayrollRuns', N'HospitalId'),
    (N'HrPayrollRuns', N'HrPayrollRunId'),
    (N'HrPayrollRuns', N'Month'),
    (N'HrPayrollRuns', N'ProcessedAt'),
    (N'HrPayrollRuns', N'ProcessedByUserId'),
    (N'HrPayrollRuns', N'Status'),
    (N'HrPayrollRuns', N'TotalEsiDeducted'),
    (N'HrPayrollRuns', N'TotalGrossDisbursement'),
    (N'HrPayrollRuns', N'TotalNetDisbursement'),
    (N'HrPayrollRuns', N'TotalPfDeducted'),
    (N'HrPayrollRuns', N'TotalTdsDeducted'),
    (N'HrPayrollRuns', N'Year'),
    (N'HrPayrollSettings', N'HolidayPayable'),
    (N'HrPayrollSettings', N'HospitalId'),
    (N'HrPayrollSettings', N'UpdatedAt'),
    (N'HrPayrollSettings', N'UpdatedByUserId'),
    (N'HrPayrollSettings', N'WeeklyOffDays'),
    (N'HrPayrollSettings', N'WeeklyOffPayable'),
    (N'HrPayslips', N'AllowancesEarned'),
    (N'HrPayslips', N'BasicEarned'),
    (N'HrPayslips', N'CreatedAt'),
    (N'HrPayslips', N'EsiEmployee'),
    (N'HrPayslips', N'EsiEmployer'),
    (N'HrPayslips', N'GrossEarnings'),
    (N'HrPayslips', N'HraEarned'),
    (N'HrPayslips', N'HrEmployeeId'),
    (N'HrPayslips', N'HrPayrollRunId'),
    (N'HrPayslips', N'HrPayslipId'),
    (N'HrPayslips', N'IncentivesAmount'),
    (N'HrPayslips', N'IpdVisitAmount'),
    (N'HrPayslips', N'IsSentWhatsapp'),
    (N'HrPayslips', N'LoanInstallment'),
    (N'HrPayslips', N'NetSalary'),
    (N'HrPayslips', N'NightAllowanceAmount'),
    (N'HrPayslips', N'NightShiftCount'),
    (N'HrPayslips', N'OpdShareAmount'),
    (N'HrPayslips', N'OvertimeAmount'),
    (N'HrPayslips', N'OvertimeDays'),
    (N'HrPayslips', N'PayableDays'),
    (N'HrPayslips', N'PayrollTrack'),
    (N'HrPayslips', N'PayslipNumber'),
    (N'HrPayslips', N'PdfUrl'),
    (N'HrPayslips', N'PfEmployee'),
    (N'HrPayslips', N'PfEmployer'),
    (N'HrPayslips', N'ProfTax'),
    (N'HrPayslips', N'RetainerAmount'),
    (N'HrPayslips', N'SurgeryShareAmount'),
    (N'HrPayslips', N'TdsDeducted'),
    (N'HrPayslips', N'TdsWorkingsJson'),
    (N'HrPayslips', N'TotalDaysInMonth'),
    (N'HrPayslips', N'TotalDeductions'),
    (N'HrPayslips', N'WhatsappSentAt'),
    (N'HrSalaryStructures', N'AnnualDeclaredDeductions'),
    (N'HrSalaryStructures', N'BasicSalary'),
    (N'HrSalaryStructures', N'CreatedAt'),
    (N'HrSalaryStructures', N'DearnessAllowance'),
    (N'HrSalaryStructures', N'EffectiveFrom'),
    (N'HrSalaryStructures', N'Hra'),
    (N'HrSalaryStructures', N'HrEmployeeId'),
    (N'HrSalaryStructures', N'HrSalaryStructureId'),
    (N'HrSalaryStructures', N'IsActive'),
    (N'HrSalaryStructures', N'IsEsiEligible'),
    (N'HrSalaryStructures', N'IsPfEligible'),
    (N'HrSalaryStructures', N'MedicalAllowance'),
    (N'HrSalaryStructures', N'MonthlyGrossCtc'),
    (N'HrSalaryStructures', N'NightShiftAllowanceRate'),
    (N'HrSalaryStructures', N'ProfessionalTax'),
    (N'HrSalaryStructures', N'SpecialAllowance'),
    (N'HrSalaryStructures', N'TaxRegime'),
    (N'HrSalaryStructures', N'UniformAllowance'),
    (N'HrSalaryStructures', N'UpdatedAt'),
    (N'HrVaccinationRecords', N'AdministeredBy'),
    (N'HrVaccinationRecords', N'AdministeredOn'),
    (N'HrVaccinationRecords', N'AntibodyTiterResult'),
    (N'HrVaccinationRecords', N'BatchNumber'),
    (N'HrVaccinationRecords', N'CreatedAt'),
    (N'HrVaccinationRecords', N'DoseNumber'),
    (N'HrVaccinationRecords', N'HrEmployeeId'),
    (N'HrVaccinationRecords', N'HrVaccinationRecordId'),
    (N'HrVaccinationRecords', N'NextDueDate'),
    (N'HrVaccinationRecords', N'VaccineName');

DECLARE @t SYSNAME, @c SYSNAME, @type SYSNAME, @d NVARCHAR(80), @stmt NVARCHAR(600);
DECLARE legacy CURSOR LOCAL FAST_FORWARD FOR
    SELECT tb.name, cl.name, ty.name
    FROM sys.tables tb
    JOIN sys.columns cl ON cl.object_id = tb.object_id
    JOIN sys.types ty ON ty.user_type_id = cl.user_type_id
    WHERE tb.name IN (SELECT DISTINCT TableName FROM @mapped)
      AND cl.is_nullable = 0 AND cl.is_identity = 0 AND cl.is_computed = 0
      AND cl.default_object_id = 0
      AND ty.name NOT IN (N'timestamp', N'rowversion')
      AND NOT EXISTS (SELECT 1 FROM @mapped m WHERE m.TableName = tb.name AND m.ColumnName = cl.name);
OPEN legacy; FETCH NEXT FROM legacy INTO @t, @c, @type;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = CASE
        WHEN @type IN (N'nvarchar', N'varchar', N'nchar', N'char') THEN N'(N'''')'
        WHEN @type IN (N'int', N'bigint', N'smallint', N'tinyint', N'decimal', N'numeric', N'bit', N'float', N'money') THEN N'(0)'
        WHEN @type IN (N'datetime2', N'datetime', N'datetimeoffset', N'smalldatetime') THEN N'(SYSUTCDATETIME())'
        WHEN @type = N'date' THEN N'(CONVERT(DATE, SYSUTCDATETIME()))'
        WHEN @type = N'time' THEN N'(''00:00'')'
        WHEN @type = N'uniqueidentifier' THEN N'(NEWID())'
        ELSE NULL END;
    IF @d IS NOT NULL
    BEGIN
        SET @stmt = N'ALTER TABLE dbo.' + QUOTENAME(@t) + N' ADD CONSTRAINT ' + QUOTENAME(LEFT(N'DF_' + @t + N'_' + @c + N'_Legacy', 128))
                  + N' DEFAULT ' + @d + N' FOR ' + QUOTENAME(@c) + N';';
        EXEC sp_executesql @stmt;
        PRINT N'Default added for unmapped ' + @t + N'.' + @c;
    END
    FETCH NEXT FROM legacy INTO @t, @c, @type;
END
CLOSE legacy; DEALLOCATE legacy;
GO
