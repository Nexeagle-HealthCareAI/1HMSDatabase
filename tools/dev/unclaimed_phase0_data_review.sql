-- Phase 0 for unclaimed doctors (claude/unclaimed-doctors-plan.md): data fixes before anything is published.
-- NOT part of deploy_all. Run part 1 on production read-only, agree the fixes, then fill in part 2 and run it by
-- hand inside the transaction, checking the row counts before COMMIT.
-- The "Best ..." page title change is in DoctorDekhoWeb, not here.
SET NOCOUNT ON;

-- =====================================================================
-- Part 1: look (read-only)
-- =====================================================================

-- 1a. Specialty labels that patients see, with how many listed doctors use each. Duplicates such as
--     "Gynecology", "Obstetrics", "Gynaecologist / Obstetrician" should end up in one PatientFacingCategory.
SELECT s.SpecialityId, s.[Name], s.PatientFacingName, s.PatientFacingCategory, s.IsActive,
       (SELECT COUNT(*) FROM dbo.Doctors d WHERE d.PrimaryMedicalSpecialityId = s.SpecialityId AND d.IsPubliclyListed = 1) AS ListedDoctors
FROM dbo.MedicalSpecialities s
ORDER BY s.PatientFacingCategory, s.[Name];

-- 1b. Publicly listed hospitals whose name looks like test data.
SELECT HospitalID, [Name], City, IsPubliclyListed, IsActive
FROM dbo.Hospitals
WHERE IsPubliclyListed = 1 AND ([Name] LIKE '%test%' OR [Name] LIKE '%demo%' OR [Name] LIKE '%dummy%');

-- 1c. Every spelling of every city used by listed hospitals (Purnea / Purnia, Kishanganj / Kishangunj ...).
SELECT City, [State], COUNT(*) AS Hospitals
FROM dbo.Hospitals
WHERE IsPubliclyListed = 1 AND IsActive = 1
GROUP BY City, [State]
ORDER BY City;

-- =====================================================================
-- Part 2: fix (fill in from part 1, then run by hand)
-- =====================================================================
/*
BEGIN TRAN;

-- 2a. One patient-facing category per kind of doctor. Repeat per group agreed from 1a.
UPDATE dbo.MedicalSpecialities
SET PatientFacingCategory = N'Gynaecologist / Obstetrician'
WHERE [Name] IN (N'Gynecology', N'Obstetrics', N'Obstetrics and Gynaecology');

-- 2b. Unlist the test hospital found in 1b (by its HospitalID, not by name).
UPDATE dbo.Hospitals SET IsPubliclyListed = 0 WHERE HospitalID = 'paste-the-id-from-1b';

-- 2c. One spelling per town. Repeat per town agreed from 1c.
UPDATE dbo.Hospitals SET City = N'Purnea' WHERE City IN (N'Purnia', N'purnea', N'Purnea ');

-- Check the row counts above, then:
-- COMMIT;   -- or ROLLBACK;
*/
