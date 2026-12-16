-- =============================================================================
-- Migration: Health Wiki, part 13 - a hospital doctor is VERIFIED when 1HMS has verified them, with or without a registration number on file.
-- Description: Part 1 made the database refuse a doctor (HOSPITAL_DOCTOR or INDEPENDENT_DOCTOR) as VERIFIED without both RegistrationNumber and
--              RegistrationCouncil (CK_HWContributor_DoctorReg). A 1HMS doctor's verification is decided in the CMS doctor list (Doctors.IsRegistrationVerified)
--              and the Health Wiki follows it, so a doctor verified there but with no number or council on their 1HMS profile could never become
--              VERIFIED here and the CMS Verify button answered 409. The rule now applies to an INDEPENDENT_DOCTOR only, who has no 1HMS record to
--              vouch for them. Nothing else changes and no row is touched.
--              Requires part 1. Guarded and idempotent. Run this BEFORE the API that verifies hospital doctors on the 1HMS mark alone.
-- =============================================================================
IF OBJECT_ID('dbo.HealthWikiContributor', 'U') IS NULL
    THROW 51000, 'health_wiki_01_contributor_tables.sql must run before health_wiki_13_hospital_doctor_verified_by_1hms.sql', 1;
GO

-- Replace the old rule only while it still names HOSPITAL_DOCTOR.
IF EXISTS (SELECT 1 FROM sys.check_constraints
            WHERE name = 'CK_HWContributor_DoctorReg' AND parent_object_id = OBJECT_ID('dbo.HealthWikiContributor')
              AND definition LIKE '%HOSPITAL_DOCTOR%')
    ALTER TABLE dbo.HealthWikiContributor DROP CONSTRAINT CK_HWContributor_DoctorReg;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HWContributor_DoctorReg' AND parent_object_id = OBJECT_ID('dbo.HealthWikiContributor'))
    ALTER TABLE dbo.HealthWikiContributor ADD CONSTRAINT CK_HWContributor_DoctorReg CHECK (
        [Type] <> 'INDEPENDENT_DOCTOR' OR [Status] <> 'VERIFIED'
        OR (RegistrationNumber IS NOT NULL AND RegistrationCouncil IS NOT NULL));
GO
