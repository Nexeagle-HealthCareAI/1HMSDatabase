-- Rollback for db/schema/migrations/create_nhcx_plan_lines_2026_12.sql. Deploy the previous EasyHMS API first.
-- Drops every case's line items, the stored package masters' packages and forms, and the authorisation rulings' lines
-- and requirements. The masters can be fetched again from the payers; the line items cannot, so export
-- dbo.NhcxClaimLine first if any case is still being worked on.
IF OBJECT_ID('dbo.NhcxClaimLine','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimLine;
GO
IF OBJECT_ID('dbo.NhcxClaimAuthRequirement','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimAuthRequirement;
GO
IF OBJECT_ID('dbo.NhcxClaimAuthItem','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimAuthItem;
GO
IF OBJECT_ID('dbo.NhcxClaimPlanForm','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimPlanForm;
GO
IF OBJECT_ID('dbo.NhcxClaimPlanBenefit','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimPlanBenefit;
GO
IF COL_LENGTH('dbo.NhcxClaimPlan', 'DetailsJson') IS NOT NULL
  ALTER TABLE dbo.NhcxClaimPlan DROP COLUMN [DetailsJson];
GO
