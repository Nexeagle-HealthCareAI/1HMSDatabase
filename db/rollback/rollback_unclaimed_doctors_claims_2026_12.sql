-- Rollback for db/schema/migrations/unclaimed_doctors_claims_2026_12.sql. Deploy the previous EasyHMS API first.
IF COL_LENGTH('dbo.UnclaimedDoctors','OwnerClaimId') IS NOT NULL ALTER TABLE dbo.UnclaimedDoctors DROP COLUMN OwnerClaimId;
IF COL_LENGTH('dbo.UnclaimedDoctors','OwnerVerifiedAt') IS NOT NULL ALTER TABLE dbo.UnclaimedDoctors DROP COLUMN OwnerVerifiedAt;
GO
IF OBJECT_ID('dbo.DoctorClaims','U') IS NOT NULL DROP TABLE dbo.DoctorClaims;
GO
