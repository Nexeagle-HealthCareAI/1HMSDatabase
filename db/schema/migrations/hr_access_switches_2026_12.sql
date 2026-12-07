-- HR access switches (Dec 2026)
--
-- The Admin doctor now chooses one or two HR managers and switches on what each may do. Three of the
-- six switches are new permission keys, split out of keys that used to cover them:
--   hr.manage_attendance  fix attendance, readers and reader IDs   (was hr.manage_employees)
--   hr.manage_roster      shifts and the duty roster                (was hr.manage_employees)
--   hr.view_salaries      see salary figures                        (was anyone who could open HR)
-- So nobody loses anything, every role that holds the old key gets the new one beside it. Safe to re-run.

SET NOCOUNT ON;

INSERT INTO dbo.RolePermissions (RoleID, PermissionKey, IsAllowed)
SELECT rp.RoleID, k.PermissionKey, 1
FROM dbo.RolePermissions rp
CROSS JOIN (VALUES (N'hr.manage_attendance'), (N'hr.manage_roster')) k(PermissionKey)
WHERE rp.PermissionKey = N'hr.manage_employees' AND rp.IsAllowed = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleID = rp.RoleID AND x.PermissionKey = k.PermissionKey);

INSERT INTO dbo.RolePermissions (RoleID, PermissionKey, IsAllowed)
SELECT rp.RoleID, N'hr.view_salaries', 1
FROM dbo.RolePermissions rp
WHERE rp.PermissionKey = N'hr.manage_payroll' AND rp.IsAllowed = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleID = rp.RoleID AND x.PermissionKey = N'hr.view_salaries');
