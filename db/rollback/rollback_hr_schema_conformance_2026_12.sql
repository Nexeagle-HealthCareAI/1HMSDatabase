-- Rollback for db/schema/migrations/hr_schema_conformance_2026_12.sql
-- Drops only what that migration added. The three tables are dropped only when empty, so no staff
-- records are lost by a rollback; delete their rows first if you really mean to remove them.
IF OBJECT_ID('dbo.HrConsultantFeeConfigs', 'U') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HrConsultantFeeConfigs)
    DROP TABLE dbo.HrConsultantFeeConfigs;
IF OBJECT_ID('dbo.HrVaccinationRecords', 'U') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HrVaccinationRecords)
    DROP TABLE dbo.HrVaccinationRecords;
IF OBJECT_ID('dbo.HrNeedleStickLogs', 'U') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HrNeedleStickLogs)
    DROP TABLE dbo.HrNeedleStickLogs;
GO
DECLARE @drops TABLE (TableName SYSNAME, ConstraintName SYSNAME, ColumnName SYSNAME NULL);
INSERT INTO @drops VALUES
 (N'HrEmployeeCredentials', N'DF_HrEmployeeCredentials_Created', N'CreatedAt'),
 (N'HrEmployeeCredentials', N'DF_HrEmployeeCredentials_Updated', N'UpdatedAt'),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_GrossDisb', N'TotalGrossDisbursement'),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_PfDed', N'TotalPfDeducted'),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_EsiDed', N'TotalEsiDeducted'),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_ProcessedAt', N'ProcessedAt'),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_Legacy_RunName', NULL),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_Legacy_EmployeeCount', NULL),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_Legacy_TotalGrossPayroll', NULL),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_Legacy_TotalPfContribution', NULL),
 (N'HrPayrollRuns', N'DF_HrPayrollRuns_Legacy_TotalEsiContribution', NULL);
DECLARE @t SYSNAME, @k SYSNAME, @c SYSNAME, @sql NVARCHAR(400);
DECLARE d CURSOR LOCAL FAST_FORWARD FOR SELECT TableName, ConstraintName, ColumnName FROM @drops;
OPEN d; FETCH NEXT FROM d INTO @t, @k, @c;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF OBJECT_ID(N'dbo.' + @k, 'D') IS NOT NULL
    BEGIN SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@t) + N' DROP CONSTRAINT ' + QUOTENAME(@k) + N';'; EXEC sp_executesql @sql; END
    IF @c IS NOT NULL AND COL_LENGTH(N'dbo.' + @t, @c) IS NOT NULL
    BEGIN SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@t) + N' DROP COLUMN ' + QUOTENAME(@c) + N';'; EXEC sp_executesql @sql; END
    FETCH NEXT FROM d INTO @t, @k, @c;
END
CLOSE d; DEALLOCATE d;
IF COL_LENGTH('dbo.HrEmployeeCredentials', 'PalsExpiryDate') IS NOT NULL
    ALTER TABLE dbo.HrEmployeeCredentials DROP COLUMN PalsExpiryDate;
GO

-- Section 7 defaults on legacy columns the API does not map. The columns themselves are untouched.
DECLARE @lt SYSNAME, @lk SYSNAME, @lsql NVARCHAR(400);
DECLARE ld CURSOR LOCAL FAST_FORWARD FOR
    SELECT OBJECT_NAME(dc.parent_object_id), dc.name FROM sys.default_constraints dc
    WHERE dc.name LIKE N'DF[_]Hr%[_]Legacy' AND OBJECT_NAME(dc.parent_object_id) LIKE N'Hr%';
OPEN ld; FETCH NEXT FROM ld INTO @lt, @lk;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @lsql = N'ALTER TABLE dbo.' + QUOTENAME(@lt) + N' DROP CONSTRAINT ' + QUOTENAME(@lk) + N';';
    EXEC sp_executesql @lsql;
    FETCH NEXT FROM ld INTO @lt, @lk;
END
CLOSE ld; DEALLOCATE ld;
GO
-- Section 6 columns (missing columns of the canonical CREATE scripts, such as HrEmployees.UserId) are
-- part of the HR schema the API needs and are deliberately left in place.
