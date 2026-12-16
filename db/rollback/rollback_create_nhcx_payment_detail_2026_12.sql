-- Rollback for db/schema/migrations/create_nhcx_payment_detail_2026_12.sql. Deploy the previous EasyHMS API first.
-- Drops every payment notice's breakdown lines; the notices themselves (NhcxClaimPayment) stay.
IF OBJECT_ID('dbo.NhcxClaimPaymentDetail','U') IS NOT NULL
  DROP TABLE dbo.NhcxClaimPaymentDetail;
GO
