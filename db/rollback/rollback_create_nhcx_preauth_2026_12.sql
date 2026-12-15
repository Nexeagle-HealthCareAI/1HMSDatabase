-- Rollback for db/schema/migrations/create_nhcx_preauth_2026_12.sql. Deploy the previous EasyHMS API first.
-- Drops every case's pre-authorisation diagnoses, care team, form answers and attached files. The files cannot be
-- recovered from anywhere else, so export dbo.NhcxClaimDocument first if any case is still being worked on.
IF OBJECT_ID('dbo.NhcxClaimDocument','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimDocument;
GO
IF OBJECT_ID('dbo.NhcxClaimFormAnswer','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimFormAnswer;
GO
IF OBJECT_ID('dbo.NhcxClaimCareTeam','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimCareTeam;
GO
IF OBJECT_ID('dbo.NhcxClaimDiagnosis','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimDiagnosis;
GO
