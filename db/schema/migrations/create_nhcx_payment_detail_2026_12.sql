-- 2026-12: NHCX payment notice breakdown (phase 9 of the NHCX integration, NHA nhcx-full skill spec D22).
-- NhcxClaimPaymentDetail: one row per line of a payment notice's reconciliation (PaymentReconciliation.detail[]), the payment,
-- the TDS and every other deduction. Written with its notice (C10); replaced when a later notice about the same payment updates
-- the row; never edited. Read for the Payments tab's breakdown and its shortfall.
-- Requires create_nhcx_claims_2026_12.sql (NhcxClaimPayment). Safe to run more than once. Run BEFORE deploying the API.
-- Rollback: db/rollback/rollback_create_nhcx_payment_detail_2026_12.sql.
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.NhcxClaimPaymentDetail','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxClaimPaymentDetail
  (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [PaymentId] INT NOT NULL,
    [Seq] INT NOT NULL CONSTRAINT DF_NhcxClaimPaymentDetail_Seq DEFAULT 1,
    [Reference] NVARCHAR(200) NULL,
    [TypeCode] NVARCHAR(100) NULL,
    [TypeDisplay] NVARCHAR(300) NULL,
    [Date] NVARCHAR(40) NULL,
    [Amount] DECIMAL(18,2) NULL,
    CONSTRAINT PK_NhcxClaimPaymentDetail PRIMARY KEY CLUSTERED (Id),
    CONSTRAINT FK_NhcxClaimPaymentDetail_Payment FOREIGN KEY (PaymentId) REFERENCES dbo.NhcxClaimPayment (Id) ON DELETE CASCADE
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxClaimPaymentDetail_Payment' AND object_id = OBJECT_ID('dbo.NhcxClaimPaymentDetail'))
  CREATE INDEX IX_NhcxClaimPaymentDetail_Payment ON dbo.NhcxClaimPaymentDetail (PaymentId, Seq);
GO
