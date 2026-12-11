-- 2026-12: NHCX (National Health Claims Exchange) ledger. The in-process NHCX gateway in the EasyHMS API records every
-- message it sends to or receives from NHCX here: the protocol headers, the encrypted-then-opened FHIR payload, NHCX's
-- answer and what became of it. Only the gateway writes it, each row in a transaction of its own; the claims screens
-- read it to find a payer's reply by polling when the callback has not delivered one. Ids are 8 characters, the UTC
-- day then a counter (7UMV0001 is the first message of 2026-08-31), so they sort by time. Rows older than
-- Nhcx:Ledger:RetentionDays (default 90) are pruned hourly by the API.
-- Safe to run more than once. Run BEFORE deploying the API that carries the NHCX gateway.
-- Rollback: db/rollback/rollback_create_nhcx_ledger_2026_12.sql.
SET NOCOUNT ON;
GO

IF OBJECT_ID('dbo.NhcxLedger','U') IS NULL
BEGIN
  CREATE TABLE dbo.NhcxLedger
  (
    Id              CHAR(8)            NOT NULL,
    Direction       NVARCHAR(8)        NOT NULL,            -- out (to NHCX) | in (from NHCX)
    CreatedAt       DATETIMEOFFSET(3)  NOT NULL,
    [Day]           DATE               NOT NULL,            -- UTC date of CreatedAt, for pruning
    [Path]          NVARCHAR(200)      NOT NULL,            -- e.g. v1/preauth/submit
    Entity          NVARCHAR(40)       NULL,                -- preauth, claim, coverageeligibility, insuranceplan, task, communication, payment, status
    [Action]        NVARCHAR(40)       NULL,                -- submit, on_submit, check, on_check, request, on_request
    Kind            NVARCHAR(10)       NULL,                -- request | response
    [Format]        NVARCHAR(10)       NULL,                -- fhir | protocol | json | unknown
    Sender          NVARCHAR(100)      NULL,
    Recipient       NVARCHAR(100)      NULL,
    CorrelationId   NVARCHAR(64)       NULL,
    ApiCallId       NVARCHAR(64)       NULL,
    RequestId       NVARCHAR(64)       NULL,
    WorkflowId      NVARCHAR(64)       NULL,
    HcxStatus       NVARCHAR(40)       NULL,
    [Status]        NVARCHAR(20)       NOT NULL,            -- accepted | rejected | failed | delivered | delivery_failed
    ErrorJson       NVARCHAR(MAX)      NULL,
    Redelivery      BIT                NOT NULL CONSTRAINT DF_NhcxLedger_Redelivery DEFAULT 0,
    DurationMs      INT                NOT NULL CONSTRAINT DF_NhcxLedger_DurationMs DEFAULT 0,
    PeerJson        NVARCHAR(MAX)      NULL,
    HeadersJson     NVARCHAR(MAX)      NULL,
    FhirJson        NVARCHAR(MAX)      NULL,                -- a package master reply is about 33 MB
    FhirSummaryJson NVARCHAR(MAX)      NULL,
    CONSTRAINT PK_NhcxLedger PRIMARY KEY CLUSTERED (Id)
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxLedger_Direction_ApiCallId' AND object_id = OBJECT_ID('dbo.NhcxLedger'))
  CREATE INDEX IX_NhcxLedger_Direction_ApiCallId ON dbo.NhcxLedger (Direction, ApiCallId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxLedger_CorrelationId' AND object_id = OBJECT_ID('dbo.NhcxLedger'))
  CREATE INDEX IX_NhcxLedger_CorrelationId ON dbo.NhcxLedger (CorrelationId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxLedger_Day' AND object_id = OBJECT_ID('dbo.NhcxLedger'))
  CREATE INDEX IX_NhcxLedger_Day ON dbo.NhcxLedger ([Day]);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_NhcxLedger_Inbound' AND object_id = OBJECT_ID('dbo.NhcxLedger'))
  CREATE INDEX IX_NhcxLedger_Inbound ON dbo.NhcxLedger (Direction, Kind, Entity, Id DESC) INCLUDE (Sender, WorkflowId, CorrelationId, CreatedAt);
GO

PRINT 'create_nhcx_ledger_2026_12: ready';
GO
