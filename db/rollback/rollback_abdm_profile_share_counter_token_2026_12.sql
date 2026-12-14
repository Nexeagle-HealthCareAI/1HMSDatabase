-- Rollback for db/schema/migrations/abdm_profile_share_counter_token_2026_12.sql. Deploy the previous EasyHMS API first.
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_AbdmProfileShare_Counter_Received' AND object_id = OBJECT_ID('dbo.AbdmProfileShare'))
  DROP INDEX IX_AbdmProfileShare_Counter_Received ON dbo.AbdmProfileShare;
GO
IF COL_LENGTH('dbo.AbdmProfileShare','TokenExpiresAt') IS NOT NULL ALTER TABLE dbo.AbdmProfileShare DROP COLUMN TokenExpiresAt;
GO
IF COL_LENGTH('dbo.AbdmProfileShare','TokenNumber') IS NOT NULL ALTER TABLE dbo.AbdmProfileShare DROP COLUMN TokenNumber;
GO
IF COL_LENGTH('dbo.AbdmProfileShare','PatientId') IS NOT NULL ALTER TABLE dbo.AbdmProfileShare DROP COLUMN PatientId;
GO
