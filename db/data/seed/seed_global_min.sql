/* =========================================================
   easyHMS – Global Seed (Departments, Specializations, Roles, Permissions, Types, Shifts, Status, LookupTypes)
   Idempotent DML – safe to re-run.
   ========================================================= */
SET NOCOUNT ON;
SET XACT_ABORT ON;

------------------------------------------------------------
-- 1) Global Departments (HospitalID = NULL)
------------------------------------------------------------
;WITH d(Name, Description) AS (
    SELECT * FROM (VALUES
      (N'Cardiology',N'Heart and blood vessels care'),
      (N'Neurology',N'Brain, nerves, and spinal cord'),
      (N'Orthopedics',N'Bones, joints, ligaments, muscles'),
      (N'Pediatrics',N'Healthcare for infants and children'),
      (N'Gynecology',N'Women’s reproductive health'),
      (N'Obstetrics',N'Pregnancy and childbirth care'),
      (N'General Medicine',N'Broad non-surgical medical care'),
      (N'General Surgery',N'Common surgical procedures'),
      (N'Dermatology',N'Skin, hair, and nails'),
      (N'ENT',N'Ear, nose, and throat care'),
      (N'Urology',N'Urinary and male reproductive system'),
      (N'Nephrology',N'Kidney care and dialysis'),
      (N'Oncology',N'Cancer treatment and diagnosis'),
      (N'Gastroenterology',N'Digestive system health'),
      (N'Pulmonology',N'Lung and respiratory care'),
      (N'Endocrinology',N'Hormonal and metabolic disorders'),
      (N'Psychiatry',N'Mental health and behavioral conditions'),
      (N'Radiology',N'Imaging diagnostics (X-ray, CT, MRI)'),
      (N'Anesthesiology',N'Pain management and surgery support'),
      (N'Hematology',N'Blood disorders and treatment'),
      (N'Pathology',N'Lab-based diagnosis via tissue and fluid analysis'),
      (N'Emergency Medicine',N'Trauma and urgent medical care'),
      (N'Physiotherapy',N'Rehabilitation and physical therapy'),
      (N'Dentistry',N'Oral and dental care'),
      (N'Ophthalmology',N'Eye and vision care'),
      (N'Diabetology',N'Diabetes treatment and management'),
      (N'Infectious Diseases',N'Specialized infection control (e.g., HIV, TB)'),
      (N'Family Medicine',N'Primary care across age groups'),
      (N'Critical Care',N'Intensive care and ICU support')
    ) s(Name,Description)
)
MERGE dbo.Departments AS t
USING d AS s
   ON t.HospitalID IS NULL AND t.[Name] = s.Name
WHEN NOT MATCHED BY TARGET THEN
  INSERT (DepartmentID, HospitalID, [Name], [Description], IsActive, CreatedByUserID, CreatedAt)
  VALUES (NEWID(), NULL, s.Name, s.Description, 1, NULL, SYSUTCDATETIME())
WHEN MATCHED AND (ISNULL(t.[Description],N'') <> s.[Description] OR t.IsActive = 0) THEN
  UPDATE SET t.[Description] = s.[Description], t.IsActive = 1;

------------------------------------------------------------
-- 2) Global Specializations (under global Departments)
------------------------------------------------------------
;WITH s(DeptName, SpecName, SpecDesc) AS (
  SELECT * FROM (VALUES
    (N'Cardiology',N'Interventional Cardiology',N'Catheter-based heart procedures'),
    (N'Cardiology',N'Non-Invasive Cardiology',N'Heart diagnostics and monitoring'),
    (N'Neurology',N'Stroke Specialist',N'Acute stroke management and recovery'),
    (N'Neurology',N'Epileptologist',N'Epilepsy diagnosis and treatment'),
    (N'Orthopedics',N'Spine Surgery',N'Spinal disorders and surgery'),
    (N'Orthopedics',N'Sports Medicine',N'Injury prevention and rehabilitation'),
    (N'Pediatrics',N'Neonatology',N'Care of newborns and premature infants'),
    (N'Gynecology',N'Infertility Specialist',N'Treatment of reproductive challenges'),
    (N'Obstetrics',N'Maternal-Fetal Medicine',N'High-risk pregnancy care'),
    (N'Dermatology',N'Cosmetic Dermatology',N'Skin rejuvenation and aesthetics'),
    (N'ENT',N'Rhinology',N'Nasal and sinus disorders'),
    (N'Urology',N'Andrology',N'Male reproductive health'),
    (N'Nephrology',N'Dialysis Specialist',N'Renal replacement therapy'),
    (N'Oncology',N'Medical Oncology',N'Chemotherapy and cancer medications'),
    (N'Gastroenterology',N'Hepatology',N'Liver disease management'),
    (N'Pulmonology',N'Sleep Medicine',N'Sleep apnea and sleep disorders'),
    (N'Endocrinology',N'Thyroid Specialist',N'Thyroid dysfunction treatment'),
    (N'Psychiatry',N'Child Psychiatry',N'Mental health in children'),
    (N'Radiology',N'Interventional Radiology',N'Image-guided procedures'),
    (N'Anesthesiology',N'Pain Management',N'Chronic and acute pain control'),
    (N'Hematology',N'Pediatric Hematology',N'Blood disorders in children'),
    (N'Pathology',N'Cytopathology',N'Microscopic diagnosis of disease'),
    (N'Emergency Medicine',N'Trauma Specialist',N'Severe injury and shock care'),
    (N'Physiotherapy',N'Sports Rehab',N'Recovery from sports injuries'),
    (N'Dentistry',N'Orthodontics',N'Braces and teeth alignment'),
    (N'Ophthalmology',N'Retina Specialist',N'Retinal surgery and diagnostics'),
    (N'Diabetology',N'Insulin Therapy Specialist',N'Insulin management and education'),
    (N'Infectious Diseases',N'Tropical Medicine',N'Diseases common to tropical regions'),
    (N'Family Medicine',N'Primary Care Physician',N'Comprehensive family care'),
    (N'Critical Care',N'Intensivist',N'ICU and critical condition care'),
    -- One general choice per department, so every doctor finds a fitting speciality at sign-up
    (N'General Medicine',N'General Physician',N'General adult medical care'),
    (N'General Surgery',N'General Surgeon',N'General surgical care'),
    (N'Pediatrics',N'General Pediatrician',N'General care of children'),
    (N'Gynecology',N'Gynecologist',N'General gynecological care'),
    (N'Obstetrics',N'Obstetrician',N'Pregnancy and delivery care'),
    (N'Dermatology',N'Dermatologist',N'General skin care'),
    (N'Orthopedics',N'Orthopedic Surgeon',N'General bone and joint care'),
    (N'ENT',N'ENT Specialist',N'General ear, nose and throat care'),
    (N'Dentistry',N'General Dentist',N'General dental care'),
    (N'Ophthalmology',N'Ophthalmologist',N'General eye care'),
    (N'Cardiology',N'Cardiologist',N'General heart care'),
    (N'Neurology',N'Neurologist',N'General brain and nerve care'),
    (N'Gastroenterology',N'Gastroenterologist',N'General digestive care'),
    (N'Pulmonology',N'Pulmonologist',N'General lung care'),
    (N'Nephrology',N'Nephrologist',N'General kidney care'),
    (N'Urology',N'Urologist',N'General urinary care'),
    (N'Endocrinology',N'Endocrinologist',N'General hormone care'),
    (N'Diabetology',N'Diabetologist',N'General diabetes care'),
    (N'Psychiatry',N'Psychiatrist',N'General mental health care'),
    (N'Oncology',N'Oncologist',N'General cancer care'),
    (N'Radiology',N'Radiologist',N'General diagnostic imaging'),
    (N'Pathology',N'Pathologist',N'General laboratory diagnosis'),
    (N'Anesthesiology',N'Anesthesiologist',N'General anesthesia care'),
    (N'Hematology',N'Hematologist',N'General blood disorder care'),
    (N'Emergency Medicine',N'Emergency Physician',N'General emergency care'),
    (N'Physiotherapy',N'Physiotherapist',N'General physical therapy'),
    (N'Infectious Diseases',N'Infectious Disease Specialist',N'General infection care')
  ) z(DeptName, SpecName, SpecDesc)
)
-- A standard name may already be there, typed by a user on a profile or switched off. Skipping it would leave the
-- department without that choice at sign-up (which lists standard, active rows only), so it is restored instead.
MERGE dbo.Specializations AS t
USING (
  SELECT d.DepartmentID, s.SpecName, s.SpecDesc
  FROM s
  JOIN dbo.Departments d
    ON d.HospitalID IS NULL AND d.[Name] = s.DeptName
) AS src
   ON t.HospitalID IS NULL AND t.DepartmentID = src.DepartmentID AND t.[Name] = src.SpecName
WHEN NOT MATCHED BY TARGET THEN
  INSERT (SpecializationID, DepartmentID, HospitalID, [Name], [Description], IsActive, CreatedAt)
  VALUES (NEWID(), src.DepartmentID, NULL, src.SpecName, src.SpecDesc, 1, SYSUTCDATETIME())
WHEN MATCHED AND (t.IsActive = 0 OR t.CreatedByUserID IS NOT NULL) THEN
  UPDATE SET t.[Name] = src.SpecName, t.[Description] = src.SpecDesc, t.IsActive = 1, t.CreatedByUserID = NULL;


------------------------------------------------------------
-- 4) Roles (global system roles) + RolePermissions
--    Upsert by RoleName (HospitalID=NULL, IsSystemDefined=1)
------------------------------------------------------------
DECLARE @Roles TABLE(RoleName nvarchar(100), RoleID uniqueidentifier);
DECLARE @now datetime2(3) = SYSUTCDATETIME();

-- Upsert roles and capture IDs
;WITH r(RoleName, [Description]) AS (
  SELECT * FROM (VALUES
    (N'Admin',       N'Admin access to hospital configuration and billing'),
    (N'AdminDoctor', N'Full access including admin and doctor board'),
    (N'Receptionist',N'Limited access to appointment related features'),
    (N'Nurse',       N'Can view and manage scheduling'),
    (N'Doctor',      N'Access limited to doctor board only'),
    (N'Accountant',  N'Access to billing and financial features'),
    (N'Lab Technician',N'Access limited to the pathology lab board only'),
    (N'Pharmacist',  N'Access limited to the pharmacy retail board only'),
    (N'Coordinator', N'Access to OT, ICU, inventory, and IPD boards only')
  ) s(RoleName,[Description])
)
MERGE dbo.Roles AS t
USING r AS s
   ON t.HospitalID IS NULL AND t.RoleName = s.RoleName
WHEN NOT MATCHED THEN
  INSERT (RoleID, HospitalID, RoleName, [Description], IsSystemDefined, IsActive, CreatedByUserID, CreatedAt)
  VALUES (NEWID(), NULL, s.RoleName, s.[Description], 1, 1, NULL, @now)
WHEN MATCHED THEN
  UPDATE SET t.[Description] = s.[Description], t.IsSystemDefined = 1, t.IsActive = 1;

-- Capture the RoleIDs we will target -- EVERY row for these names, not just the global
-- (HospitalID IS NULL) one. HospitalRegisterHandler.cs has a bug (line ~200) that mutates
-- a user's already-assigned Role row's HospitalID in place instead of cloning it, which
-- silently "hijacks" the shared global role for whichever hospital registers first while
-- it's still global -- leaving that hospital stuck on whatever permission set existed at
-- hijack time, permanently orphaned from future grants to the (regenerated) global row.
-- Fanning this seed out to every same-named Role row, regardless of HospitalID, closes
-- that gap without needing to fix the handler first (see its own comment for the real fix).
INSERT INTO @Roles(RoleName, RoleID)
SELECT RoleName, RoleID
FROM dbo.Roles
WHERE RoleName IN (N'Admin',N'AdminDoctor',N'Receptionist',N'Nurse',N'Doctor',N'Accountant',
                   N'Lab Technician',N'Pharmacist',N'Coordinator');

-- Ensure required permissions exist (already merged above)

-- Upsert RolePermissions per role. PermissionKey is free-text nvarchar (no lookup table),
-- so extending this list is a data change, not a schema change -- see
-- EasyHMSAPI.Api/Common/PermissionAuthorizationFilter.cs for what enforces these, and
-- EasyHMSWeb/src/config/boardAccess.ts for the frontend board -> key mapping. One key per
-- board; 12 new keys added alongside the 5 pre-existing ones (admin_panel,
-- appointment_scheduler, appointment_booking, billing, doc_board).
-- Admin: everything except doc_board (the one gap vs AdminDoctor)
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'admin_panel'),(N'appointment_scheduler'),(N'appointment_booking'),(N'billing'),
                     (N'ipd'),(N'nursing_station'),(N'ot_board'),(N'icu_board'),(N'inventory'),
                     (N'pathology'),(N'pharmacy'),(N'patients'),(N'doctor_calendar'),(N'abdm'),
                     (N'leads'),(N'print_preview')) v(PermissionKey)
       WHERE r.RoleName = N'Admin') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- AdminDoctor: every permission key that exists
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'admin_panel'),(N'appointment_scheduler'),(N'appointment_booking'),(N'billing'),(N'doc_board'),
                     (N'ipd'),(N'nursing_station'),(N'ot_board'),(N'icu_board'),(N'inventory'),
                     (N'pathology'),(N'pharmacy'),(N'patients'),(N'doctor_calendar'),(N'abdm'),
                     (N'leads'),(N'print_preview'),(N'health_wiki')) v(PermissionKey)
       WHERE r.RoleName = N'AdminDoctor') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- Receptionist
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'appointment_scheduler'),(N'appointment_booking'),(N'billing'),
                     (N'doctor_calendar'),(N'abdm'),(N'print_preview')) v(PermissionKey)
       WHERE r.RoleName = N'Receptionist') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- Nurse
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'appointment_scheduler'),(N'appointment_booking'),(N'billing'),
                     (N'ipd'),(N'nursing_station'),(N'ot_board'),(N'icu_board'),(N'inventory'),
                     (N'print_preview')) v(PermissionKey)
       WHERE r.RoleName = N'Nurse') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- Doctor: doc_board plus its current (previously unenforced) frontend reach -- kept
-- deliberately broad per explicit product decision, not narrowed to doc_board+ipd alone
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'doc_board'),(N'ipd'),(N'nursing_station'),(N'ot_board'),(N'icu_board'),
                     (N'inventory'),(N'pathology'),(N'pharmacy'),(N'patients'),(N'doctor_calendar'),
                     (N'billing'),(N'health_wiki')) v(PermissionKey)
       WHERE r.RoleName = N'Doctor') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- Accountant: previously had ZERO permissions seeded at all -- pre-existing bug, fixed here
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'billing'),(N'print_preview')) v(PermissionKey)
       WHERE r.RoleName = N'Accountant') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- Lab Technician: pathology board only (plus print_preview, same as every other
-- non-admin/non-doctor operational role, for printing lab reports)
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'pathology'),(N'print_preview')) v(PermissionKey)
       WHERE r.RoleName = N'Lab Technician') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- Pharmacist: pharmacy retail board only (plus print_preview, for medication labels)
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'pharmacy'),(N'print_preview')) v(PermissionKey)
       WHERE r.RoleName = N'Pharmacist') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- Coordinator: OT, ICU, inventory, and IPD boards only (plus print_preview, e.g. OT
-- consent forms / discharge summaries)
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'ot_board'),(N'icu_board'),(N'inventory'),(N'ipd'),(N'print_preview')) v(PermissionKey)
       WHERE r.RoleName = N'Coordinator') AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET IsAllowed = 1;

-- HR suite (1HR): the API gates HrController / HrBiometricController on these keys. Payroll
-- (run, payslips, bank export, tax profile, consultant fees) needs hr.manage_payroll and leave
-- approval needs hr.manage_leaves; without them every caller got 403. Attendance and readers need
-- hr.manage_attendance, shifts and duties hr.manage_roster, and salary figures hr.view_salaries.
-- Admin + AdminDoctor only; HR managers get theirs from the "Who can do what" screen.
MERGE dbo.RolePermissions AS t
USING (SELECT r.RoleID, v.PermissionKey
       FROM @Roles r
       CROSS JOIN (VALUES (N'hr.manage_employees'),(N'hr.view_dashboard'),(N'hr.manage_payroll'),(N'hr.manage_leaves'),
                         (N'hr.manage_attendance'),(N'hr.manage_roster'),(N'hr.view_salaries')) v(PermissionKey)
       WHERE r.RoleName IN (N'Admin', N'AdminDoctor')) AS s
  ON t.RoleID = s.RoleID AND t.PermissionKey = s.PermissionKey
WHEN NOT MATCHED THEN INSERT(RoleID, PermissionKey, IsAllowed) VALUES (s.RoleID, s.PermissionKey, 1)
WHEN MATCHED AND t.IsAllowed = 0 THEN UPDATE SET t.IsAllowed = 1;

------------------------------------------------------------
-- 5) Hospital Types (global)
------------------------------------------------------------
;WITH t(TypeName, [Description]) AS (
  SELECT * FROM (VALUES
    (N'Clinic',N'Small outpatient care unit, usually run by one or more doctors'),
    (N'Polyclinic',N'Multi-specialty outpatient facility without in-patient beds'),
    (N'Nursing Home',N'Small in-patient facility with basic medical care'),
    (N'General Hospital',N'Treats a wide range of conditions with in-patient and emergency care'),    
    (N'Multispeciality Hospital',N'Offers multiple medical disciplines under one roof'),
    (N'Super Speciality Hospital',N'Focused on advanced treatment in one or two specialties')  
  ) q(TypeName,[Description])
)
MERGE dbo.HospitalTypes AS t
USING t AS s
  ON t.TypeName = s.TypeName
WHEN NOT MATCHED THEN
  INSERT (TypeID, TypeName, [Description], IsActive) VALUES (NEWID(), s.TypeName, s.[Description], 1)
WHEN MATCHED AND (ISNULL(t.[Description],N'') <> s.[Description] OR t.IsActive = 0) THEN
  UPDATE SET [Description] = s.[Description], IsActive = 1;

------------------------------------------------------------
-- 6) Doctor Shift Templates (3 defaults)
------------------------------------------------------------
;WITH s(ShiftName, StartTime, EndTime, SlotDurationInMinutes, IsActive) AS (
  SELECT * FROM (VALUES
    (N'Morning','09:00','12:00',10,1),
    (N'Afternoon','13:00','17:00',10,1),
    (N'Evening','17:30','20:30',10,1)
  ) z(ShiftName,StartTime,EndTime,SlotDurationInMinutes,IsActive)
)
MERGE dbo.DoctorShiftTemplates AS t
USING s AS src
  ON t.ShiftName = src.ShiftName
WHEN NOT MATCHED THEN
  INSERT (TemplateID, ShiftName, StartTime, EndTime, SlotDurationInMinutes, IsActive, CreatedAt)
  VALUES (NEWID(), src.ShiftName, src.StartTime, src.EndTime, src.SlotDurationInMinutes, src.IsActive, SYSUTCDATETIME())
WHEN MATCHED AND (
     t.StartTime <> src.StartTime OR t.EndTime <> src.EndTime
  OR t.SlotDurationInMinutes <> src.SlotDurationInMinutes OR t.IsActive <> src.IsActive )
THEN UPDATE SET
  StartTime = src.StartTime,
  EndTime   = src.EndTime,
  SlotDurationInMinutes = src.SlotDurationInMinutes,
  IsActive  = src.IsActive;

------------------------------------------------------------
-- 7) StatusMaster (upsert)
------------------------------------------------------------
MERGE dbo.StatusMaster AS t
USING (VALUES
  (N'FUTURE',             N'Future appointment',          10, 0),
  (N'VITALS_REQUIRED',    N'Vitals Required',             20, 0),
  (N'READY',              N'Ready for consultation',      30, 0),
  (N'UNDER_CONSULT',      N'Under Consultation',          40, 0),
  (N'LAB_REQUIRED',       N'Lab Test Required',           50, 0),
  (N'AWAITING_RECONSULT', N'Awaiting Reconsultation',     60, 0),
  (N'CANCELLED',          N'Cancelled',                   70, 1),
  (N'NO_SHOW',            N'No-show',                     80, 1),
  (N'COMPLETED',          N'Completed',                   90, 1)
) AS s (StatusCode, DisplayName, SortOrder, IsTerminal)
ON (t.StatusCode = s.StatusCode)
WHEN NOT MATCHED THEN
  INSERT (StatusCode, DisplayName, SortOrder, IsTerminal)
  VALUES (s.StatusCode, s.DisplayName, s.SortOrder, s.IsTerminal)
WHEN MATCHED AND (t.DisplayName <> s.DisplayName OR t.SortOrder <> s.SortOrder OR t.IsTerminal <> s.IsTerminal) THEN
  UPDATE SET DisplayName = s.DisplayName, SortOrder = s.SortOrder, IsTerminal = s.IsTerminal;

------------------------------------------------------------
-- 8) LookupTypes (upsert)
------------------------------------------------------------
;WITH lt(LookupTypeCode, [Description]) AS (
  SELECT * FROM (VALUES
    (N'CHIEF_COMPLAINT',N'Primary symptom or reason for visit'),
    (N'HISTORY',N'Past medical, surgical, family, or social history'),
    (N'COMORBIDITY',N'Associated or coexisting medical conditions'),
    (N'EXAMINATION',N'Physical examination findings'),
    (N'VITAL_SIGN',N'Clinical vitals like BP, pulse, temperature'),
    (N'DIAGNOSIS',N'Confirmed diagnoses made by the doctor'),
    (N'DIFFERENTIAL_DIAGNOSIS',N'Possible differential diagnoses'),
    (N'ORDER',N'General physician orders'),
    (N'INVESTIGATION',N'Laboratory or diagnostic tests'),
    (N'PROCEDURE',N'Medical or surgical procedures'),
    (N'MEDICATION',N'Prescribed medicines'),
    (N'ADVICE',N'General advice or lifestyle modifications'),
    (N'NONPHARM_ADVICE',N'Non-pharmacological interventions'),
    (N'CERTIFICATE',N'Medical certificates and fitness notes'),
    (N'NOTE',N'General doctor notes'),
    (N'IMMUNIZATION',N'Vaccinations and immunizations'),
    (N'FOLLOW_UP',N'Follow-up plans and referrals'),
    (N'ATTACHMENT',N'Uploaded documents, reports, or images'),
    (N'FOLLOW_UP_INSTRUCTIONS',N'Discharge follow-up instructions'),
    (N'DIET_INSTRUCTIONS',N'Discharge diet instructions'),
    (N'ACTIVITY_RESTRICTIONS',N'Discharge activity restrictions'),
    (N'ICD10',N'ICD-10 diagnosis codes')
  ) a(LookupTypeCode,[Description])
)
MERGE dbo.LookupTypes AS t
USING lt AS s
  ON t.LookupTypeCode = s.LookupTypeCode
WHEN NOT MATCHED THEN
  INSERT (LookupTypeCode, [Description], IsActive, CreatedAt, ModifiedAt)
  VALUES (s.LookupTypeCode, s.[Description], 1, SYSUTCDATETIME(), SYSUTCDATETIME())
WHEN MATCHED AND (ISNULL(t.[Description],N'') <> s.[Description] OR t.IsActive = 0) THEN
  UPDATE SET [Description] = s.[Description], IsActive = 1, ModifiedAt = SYSUTCDATETIME();


SET IDENTITY_INSERT dbo.UserStatus ON;

MERGE dbo.UserStatus AS t
USING (VALUES
    (1, N'Active'),
    (2, N'Inactive'),
    (3, N'Revoked')
) AS s (UserStatusId, StatusName)
ON t.UserStatusId = s.UserStatusId
WHEN NOT MATCHED BY TARGET THEN
    INSERT (UserStatusId, StatusName)
    VALUES (s.UserStatusId, s.StatusName)
WHEN MATCHED AND t.StatusName <> s.StatusName THEN
    UPDATE SET t.StatusName = s.StatusName;

SET IDENTITY_INSERT dbo.UserStatus OFF;

PRINT N'Global seed executed.';
