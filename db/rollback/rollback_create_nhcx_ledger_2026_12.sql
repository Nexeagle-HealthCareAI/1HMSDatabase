-- Rollback for db/schema/migrations/create_nhcx_ledger_2026_12.sql. Deploy the previous EasyHMS API first.
-- Drops every recorded NHCX message: export the table first if the history is wanted.
IF OBJECT_ID('dbo.NhcxLedger','U') IS NOT NULL
  DROP TABLE dbo.NhcxLedger;
GO
