-- Rollback for db/schema/migrations/create_nhcx_claims_2026_12.sql. Deploy the previous EasyHMS API first.
-- Drops every NHCX claim case and its legs: export them first if the history is wanted.
IF OBJECT_ID('dbo.NhcxFacility','U') IS NOT NULL DROP TABLE dbo.NhcxFacility;
GO
IF OBJECT_ID('dbo.NhcxCounter','U') IS NOT NULL DROP TABLE dbo.NhcxCounter;
GO
IF OBJECT_ID('dbo.NhcxClaimPlan','U') IS NOT NULL DROP TABLE dbo.NhcxClaimPlan;
GO
IF OBJECT_ID('dbo.NhcxClaimAuth','U') IS NOT NULL DROP TABLE dbo.NhcxClaimAuth;
GO
IF OBJECT_ID('dbo.NhcxClaimPreauth','U') IS NOT NULL DROP TABLE dbo.NhcxClaimPreauth;
GO
IF OBJECT_ID('dbo.NhcxClaimPredetermination','U') IS NOT NULL DROP TABLE dbo.NhcxClaimPredetermination;
GO
IF OBJECT_ID('dbo.NhcxClaimSubmission','U') IS NOT NULL DROP TABLE dbo.NhcxClaimSubmission;
GO
IF OBJECT_ID('dbo.NhcxClaimPayment','U') IS NOT NULL DROP TABLE dbo.NhcxClaimPayment;
GO
IF OBJECT_ID('dbo.NhcxClaimQuery','U') IS NOT NULL DROP TABLE dbo.NhcxClaimQuery;
GO
IF OBJECT_ID('dbo.NhcxClaimAdjudication','U') IS NOT NULL DROP TABLE dbo.NhcxClaimAdjudication;
GO
IF OBJECT_ID('dbo.NhcxClaimEnquiry','U') IS NOT NULL DROP TABLE dbo.NhcxClaimEnquiry;
GO
IF OBJECT_ID('dbo.NhcxClaim','U') IS NOT NULL DROP TABLE dbo.NhcxClaim;
GO
IF COL_LENGTH('dbo.Doctors','HprId') IS NOT NULL ALTER TABLE dbo.Doctors DROP COLUMN HprId;
GO
