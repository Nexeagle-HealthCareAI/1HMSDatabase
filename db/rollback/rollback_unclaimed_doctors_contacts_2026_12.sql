-- Rollback for db/schema/migrations/unclaimed_doctors_contacts_2026_12.sql. Deploy the previous EasyHMS API first.
IF COL_LENGTH('dbo.UnclaimedDoctors','ContactPhones') IS NOT NULL ALTER TABLE dbo.UnclaimedDoctors DROP COLUMN ContactPhones;
IF COL_LENGTH('dbo.UnclaimedClinics','OtherPhones') IS NOT NULL ALTER TABLE dbo.UnclaimedClinics DROP COLUMN OtherPhones;
GO
