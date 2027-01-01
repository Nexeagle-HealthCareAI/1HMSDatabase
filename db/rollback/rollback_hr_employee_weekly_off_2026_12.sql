-- Rollback of hr_employee_weekly_off_2026_12.sql. Roll the API back first: it reads this table.
-- Everyone returns to the hospital's own weekly off days.
IF OBJECT_ID('dbo.HrEmployeeWeeklyOffs', 'U') IS NOT NULL
    DROP TABLE dbo.HrEmployeeWeeklyOffs;
GO
DELETE FROM dbo.__MigrationHistory WHERE ScriptName LIKE N'%hr_employee_weekly_off_2026_12.sql';
GO
