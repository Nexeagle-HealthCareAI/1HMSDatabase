-- Rollback for db/schema/migrations/create_nhcx_settings_2026_12.sql. Deploy the previous EasyHMS API first.
-- Drops the participant master (the API pulls it again from the registry) and every hospital's payer configuration
-- (export dbo.NhcxPayerConfig first if the payer rows are wanted).
IF OBJECT_ID('dbo.NhcxPayerConfig','U') IS NOT NULL
  DROP TABLE dbo.NhcxPayerConfig;
GO
IF OBJECT_ID('dbo.NhcxParticipant','U') IS NOT NULL
  DROP TABLE dbo.NhcxParticipant;
GO
