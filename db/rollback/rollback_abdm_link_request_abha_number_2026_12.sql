-- Rollback for db/schema/migrations/abdm_link_request_abha_number_2026_12.sql. Deploy the previous EasyHMS API first.
IF COL_LENGTH('dbo.AbdmLinkRequest','AbhaNumber') IS NOT NULL ALTER TABLE dbo.AbdmLinkRequest DROP COLUMN AbhaNumber;
GO
