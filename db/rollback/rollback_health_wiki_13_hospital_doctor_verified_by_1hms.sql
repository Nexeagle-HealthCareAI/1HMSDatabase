-- Reverses health_wiki_13_hospital_doctor_verified_by_1hms.sql. A hospital doctor needs a registration number and council to be VERIFIED again.
-- Those verified without them go back to PENDING first, so the old rule can be put back without losing any row.
UPDATE dbo.HealthWikiContributor
   SET [Status] = 'PENDING', VerifiedAt = NULL, VerifiedBy = NULL, UpdatedAt = SYSUTCDATETIME()
 WHERE [Type] = 'HOSPITAL_DOCTOR' AND [Status] = 'VERIFIED' AND (RegistrationNumber IS NULL OR RegistrationCouncil IS NULL);
GO
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HWContributor_DoctorReg' AND parent_object_id = OBJECT_ID('dbo.HealthWikiContributor')
              AND definition NOT LIKE '%HOSPITAL_DOCTOR%')
    ALTER TABLE dbo.HealthWikiContributor DROP CONSTRAINT CK_HWContributor_DoctorReg;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HWContributor_DoctorReg' AND parent_object_id = OBJECT_ID('dbo.HealthWikiContributor'))
    ALTER TABLE dbo.HealthWikiContributor ADD CONSTRAINT CK_HWContributor_DoctorReg CHECK (
        [Type] NOT IN ('HOSPITAL_DOCTOR','INDEPENDENT_DOCTOR') OR [Status] <> 'VERIFIED'
        OR (RegistrationNumber IS NOT NULL AND RegistrationCouncil IS NOT NULL));
GO
