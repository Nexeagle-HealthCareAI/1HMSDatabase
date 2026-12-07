-- Team chat notifications (Dec 2026).
-- ChatPushSubscriptions: one row per phone or browser that has turned on notifications.
--   The endpoint is the address the browser's push service gave; EndpointHash keeps it unique.
-- ChatAlerts: one row per person for each urgent message or tag, so an unread one can be
--   followed up on WhatsApp and then by SMS. Nothing here holds message text.
-- Safe to re-run.
SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.ChatPushSubscriptions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatPushSubscriptions (
        ChatPushSubscriptionId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ChatPushSubscriptions PRIMARY KEY,
        UserId                 UNIQUEIDENTIFIER NOT NULL,
        Endpoint               NVARCHAR(1000)   NOT NULL,
        EndpointHash           CHAR(64)         NOT NULL,
        P256dh                 NVARCHAR(200)    NOT NULL,
        Auth                   NVARCHAR(100)    NOT NULL,
        DeviceLabel            NVARCHAR(120)    NULL,
        CreatedAt              DATETIME2        NOT NULL CONSTRAINT DF_ChatPushSubscriptions_CreatedAt DEFAULT (SYSUTCDATETIME()),
        LastSuccessAt          DATETIME2        NULL,
        FailureCount           INT              NOT NULL CONSTRAINT DF_ChatPushSubscriptions_FailureCount DEFAULT (0)
    );
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_ChatPushSubscriptions_EndpointHash' AND object_id = OBJECT_ID(N'dbo.ChatPushSubscriptions'))
    CREATE UNIQUE INDEX UX_ChatPushSubscriptions_EndpointHash ON dbo.ChatPushSubscriptions (EndpointHash);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ChatPushSubscriptions_User' AND object_id = OBJECT_ID(N'dbo.ChatPushSubscriptions'))
    CREATE INDEX IX_ChatPushSubscriptions_User ON dbo.ChatPushSubscriptions (UserId);

IF OBJECT_ID(N'dbo.ChatAlerts', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatAlerts (
        ChatAlertId        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ChatAlerts PRIMARY KEY,
        HospitalId         UNIQUEIDENTIFIER NOT NULL,
        ChatConversationId UNIQUEIDENTIFIER NOT NULL,
        ChatMessageId      UNIQUEIDENTIFIER NOT NULL,
        UserId             UNIQUEIDENTIFIER NOT NULL,
        Reason             NVARCHAR(20)     NOT NULL,   -- MENTION | URGENT
        CreatedAt          DATETIME2        NOT NULL CONSTRAINT DF_ChatAlerts_CreatedAt DEFAULT (SYSUTCDATETIME()),
        PushedDevices      INT              NOT NULL CONSTRAINT DF_ChatAlerts_PushedDevices DEFAULT (0),
        WhatsAppAt         DATETIME2        NULL,
        WhatsAppOk         BIT              NULL,
        SmsAt              DATETIME2        NULL,
        SmsOk              BIT              NULL,
        ClosedAt           DATETIME2        NULL,
        ClosedReason       NVARCHAR(20)     NULL        -- READ | DONE | NO_MOBILE | DELETED
    );
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_ChatAlerts_Message_User' AND object_id = OBJECT_ID(N'dbo.ChatAlerts'))
    CREATE UNIQUE INDEX UX_ChatAlerts_Message_User ON dbo.ChatAlerts (ChatMessageId, UserId);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ChatAlerts_Open' AND object_id = OBJECT_ID(N'dbo.ChatAlerts'))
    CREATE INDEX IX_ChatAlerts_Open ON dbo.ChatAlerts (CreatedAt) INCLUDE (UserId, ChatConversationId, WhatsAppAt, SmsAt) WHERE ClosedAt IS NULL;
