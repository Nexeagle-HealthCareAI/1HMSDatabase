-- Rollback for db/schema/migrations/hospital_link_keys_2026_12.sql. Deploy the previous EasyHMS API first.
-- Removes every connected-app key and its call log.
IF OBJECT_ID('dbo.HospitalLinkCall', 'U') IS NOT NULL DROP TABLE dbo.HospitalLinkCall;
GO
IF OBJECT_ID('dbo.HospitalLinkKey', 'U') IS NOT NULL DROP TABLE dbo.HospitalLinkKey;
GO
