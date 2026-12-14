-- Rollback for db/schema/migrations/create_nhcx_biometric_auth_2026_12.sql. Deploy the previous EasyHMS API first.
-- Drops every beneficiary verification attempt and its tokens. A case that needs proof of presence must then be
-- authenticated again, or sent with the scheme's consent form.
IF OBJECT_ID('dbo.NhcxBiometricAuth','U') IS NOT NULL
  DROP TABLE dbo.NhcxBiometricAuth;
GO
