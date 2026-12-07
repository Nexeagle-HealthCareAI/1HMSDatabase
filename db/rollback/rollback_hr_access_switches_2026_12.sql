-- Rollback for hr_access_switches_2026_12.sql: takes the three split-out HR keys off the shared roles.
-- Roles the "Who can do what" screen made for one person (Description 'hr-access:<user id>') are left
-- alone; remove them from that screen.
SET NOCOUNT ON;

DELETE rp
FROM dbo.RolePermissions rp
JOIN dbo.Roles r ON r.RoleID = rp.RoleID
WHERE rp.PermissionKey IN (N'hr.manage_attendance', N'hr.manage_roster', N'hr.view_salaries')
  AND (r.[Description] IS NULL OR r.[Description] NOT LIKE N'hr-access:%');
