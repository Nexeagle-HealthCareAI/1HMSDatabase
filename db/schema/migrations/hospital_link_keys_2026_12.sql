-- 2026-12: Connected apps (NexMarket). A hospital's admin makes a key in 1HMS › Settings › Connected apps and ticks what the app
-- may do (book OPD, request admissions, prescriptions, discharge letters, OPD and IPD records with chosen fields). The key is tied
-- to that one hospital; only its SHA-256 hash is stored. HospitalLinkCall keeps every call the app makes, shown to the admin as
-- Activity. Safe to run more than once. Run BEFORE deploying the API. Rollback: db/rollback/rollback_hospital_link_keys_2026_12.sql.
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.HospitalLinkKey', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HospitalLinkKey (
        KeyId        UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HospitalLinkKey_Id DEFAULT NEWSEQUENTIALID(),
        HospitalId   UNIQUEIDENTIFIER NOT NULL,
        AppName      NVARCHAR(60)     NOT NULL CONSTRAINT DF_HospitalLinkKey_AppName DEFAULT (N'NexMarket'),
        KeyHash      NVARCHAR(200)    NOT NULL,
        KeyHint      NVARCHAR(8)      NOT NULL CONSTRAINT DF_HospitalLinkKey_KeyHint DEFAULT (N''),
        ScopesJson   NVARCHAR(MAX)    NOT NULL CONSTRAINT DF_HospitalLinkKey_Scopes DEFAULT (N'{}'),
        CreatedAt    DATETIME2(3)     NOT NULL CONSTRAINT DF_HospitalLinkKey_CreatedAt DEFAULT (SYSUTCDATETIME()),
        CreatedBy    NVARCHAR(200)    NULL,
        UpdatedAt    DATETIME2(3)     NOT NULL CONSTRAINT DF_HospitalLinkKey_UpdatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedBy    NVARCHAR(200)    NULL,
        PausedAt     DATETIME2(3)     NULL,
        RevokedAt    DATETIME2(3)     NULL,
        LastUsedAt   DATETIME2(3)     NULL,
        CONSTRAINT PK_HospitalLinkKey PRIMARY KEY CLUSTERED (KeyId)
    );
    PRINT 'Created table HospitalLinkKey';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HospitalLinkKey_KeyHash' AND object_id = OBJECT_ID('dbo.HospitalLinkKey'))
    CREATE UNIQUE INDEX IX_HospitalLinkKey_KeyHash ON dbo.HospitalLinkKey (KeyHash);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HospitalLinkKey_Hospital' AND object_id = OBJECT_ID('dbo.HospitalLinkKey'))
    CREATE INDEX IX_HospitalLinkKey_Hospital ON dbo.HospitalLinkKey (HospitalId);
GO

IF OBJECT_ID('dbo.HospitalLinkCall', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HospitalLinkCall (
        CallId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HospitalLinkCall_Id DEFAULT NEWSEQUENTIALID(),
        KeyId        UNIQUEIDENTIFIER NOT NULL,
        HospitalId   UNIQUEIDENTIFIER NOT NULL,
        At           DATETIME2(3)     NOT NULL CONSTRAINT DF_HospitalLinkCall_At DEFAULT (SYSUTCDATETIME()),
        Action       NVARCHAR(60)     NOT NULL,
        PatientId    NVARCHAR(100)    NULL,
        Detail       NVARCHAR(400)    NULL,
        Records      INT              NULL,
        Result       NVARCHAR(20)     NOT NULL CONSTRAINT DF_HospitalLinkCall_Result DEFAULT (N'done'),
        CONSTRAINT PK_HospitalLinkCall PRIMARY KEY CLUSTERED (CallId)
    );
    PRINT 'Created table HospitalLinkCall';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HospitalLinkCall_Key_At' AND object_id = OBJECT_ID('dbo.HospitalLinkCall'))
    CREATE INDEX IX_HospitalLinkCall_Key_At ON dbo.HospitalLinkCall (KeyId, At DESC);
GO

PRINT 'hospital_link_keys_2026_12: ready';
GO
