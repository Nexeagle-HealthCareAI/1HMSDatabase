-- =============================================================================
-- Migration: a weekly off for each staff member (Dec 2026)
-- Description: New HrEmployeeWeeklyOffs: the one weekday HR has fixed as a person's weekly off.
--              No row means the hospital's own weekly off days (HrPayrollSettings.WeeklyOffDays).
--              Attendance, leave day counts and payroll all read it.
--              Guarded and idempotent. Deploy BEFORE the API that reads this table.
-- Rollback:    db/rollback/rollback_hr_employee_weekly_off_2026_12.sql
-- =============================================================================

IF OBJECT_ID('dbo.HrEmployeeWeeklyOffs', 'U') IS NULL AND OBJECT_ID('dbo.HrEmployees', 'U') IS NOT NULL
BEGIN
    CREATE TABLE dbo.HrEmployeeWeeklyOffs (
        HrEmployeeId    UNIQUEIDENTIFIER NOT NULL,
        HospitalId      UNIQUEIDENTIFIER NOT NULL,
        DayCode         NVARCHAR(3)      NOT NULL,
        UpdatedAt       DATETIME2(3)     NOT NULL CONSTRAINT DF_HrEmployeeWeeklyOffs_UpdatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedByUserId UNIQUEIDENTIFIER NULL,
        CONSTRAINT PK_HrEmployeeWeeklyOffs PRIMARY KEY CLUSTERED (HrEmployeeId),
        CONSTRAINT CK_HrEmployeeWeeklyOffs_DayCode CHECK (DayCode IN (N'SUN', N'MON', N'TUE', N'WED', N'THU', N'FRI', N'SAT')),
        CONSTRAINT FK_HrEmployeeWeeklyOffs_HrEmployees FOREIGN KEY (HrEmployeeId) REFERENCES dbo.HrEmployees (HrEmployeeId)
    );
END
GO

IF OBJECT_ID('dbo.HrEmployeeWeeklyOffs', 'U') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HrEmployeeWeeklyOffs_Hospital' AND object_id = OBJECT_ID('dbo.HrEmployeeWeeklyOffs'))
BEGIN
    CREATE INDEX IX_HrEmployeeWeeklyOffs_Hospital ON dbo.HrEmployeeWeeklyOffs (HospitalId) INCLUDE (DayCode);
END
GO
