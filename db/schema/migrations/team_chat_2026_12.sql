-- Team chat (Dec 2026): one-to-one chats, groups and hospital announcements inside 1HMS.
-- Tags are kept per message so "mentions of me" and "patients mentioned" are quick to find.
-- Safe to re-run.
SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.ChatConversations', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatConversations (
        ChatConversationId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ChatConversations PRIMARY KEY,
        HospitalId         UNIQUEIDENTIFIER NOT NULL,
        Kind               NVARCHAR(20)     NOT NULL,
        Title              NVARCHAR(120)    NULL,
        DirectKey          NVARCHAR(80)     NULL,
        OnlyAdminsPost     BIT              NOT NULL CONSTRAINT DF_ChatConversations_OnlyAdminsPost DEFAULT (0),
        CreatedByUserId    UNIQUEIDENTIFIER NOT NULL,
        CreatedAt          DATETIME2        NOT NULL CONSTRAINT DF_ChatConversations_CreatedAt DEFAULT (SYSUTCDATETIME()),
        LastMessageAt      DATETIME2        NULL
    );
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_ChatConversations_Direct' AND object_id = OBJECT_ID(N'dbo.ChatConversations'))
    CREATE UNIQUE INDEX UX_ChatConversations_Direct ON dbo.ChatConversations (HospitalId, DirectKey) WHERE DirectKey IS NOT NULL;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ChatConversations_Hospital_Kind' AND object_id = OBJECT_ID(N'dbo.ChatConversations'))
    CREATE INDEX IX_ChatConversations_Hospital_Kind ON dbo.ChatConversations (HospitalId, Kind);

IF OBJECT_ID(N'dbo.ChatMembers', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatMembers (
        ChatMemberId       UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ChatMembers PRIMARY KEY,
        ChatConversationId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_ChatMembers_Conversation REFERENCES dbo.ChatConversations (ChatConversationId),
        UserId             UNIQUEIDENTIFIER NOT NULL,
        IsAdmin            BIT              NOT NULL CONSTRAINT DF_ChatMembers_IsAdmin DEFAULT (0),
        Muted              BIT              NOT NULL CONSTRAINT DF_ChatMembers_Muted DEFAULT (0),
        LastReadAt         DATETIME2        NULL,
        JoinedAt           DATETIME2        NOT NULL CONSTRAINT DF_ChatMembers_JoinedAt DEFAULT (SYSUTCDATETIME()),
        LeftAt             DATETIME2        NULL
    );
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_ChatMembers_Conversation_User' AND object_id = OBJECT_ID(N'dbo.ChatMembers'))
    CREATE UNIQUE INDEX UX_ChatMembers_Conversation_User ON dbo.ChatMembers (ChatConversationId, UserId);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ChatMembers_User' AND object_id = OBJECT_ID(N'dbo.ChatMembers'))
    CREATE INDEX IX_ChatMembers_User ON dbo.ChatMembers (UserId, LeftAt) INCLUDE (ChatConversationId, LastReadAt, Muted);

IF OBJECT_ID(N'dbo.ChatMessages', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatMessages (
        ChatMessageId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ChatMessages PRIMARY KEY,
        ChatConversationId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_ChatMessages_Conversation REFERENCES dbo.ChatConversations (ChatConversationId),
        HospitalId         UNIQUEIDENTIFIER NOT NULL,
        SenderUserId       UNIQUEIDENTIFIER NOT NULL,
        Body               NVARCHAR(4000)   NOT NULL CONSTRAINT DF_ChatMessages_Body DEFAULT (N''),
        IsUrgent           BIT              NOT NULL CONSTRAINT DF_ChatMessages_IsUrgent DEFAULT (0),
        CreatedAt          DATETIME2        NOT NULL CONSTRAINT DF_ChatMessages_CreatedAt DEFAULT (SYSUTCDATETIME()),
        DeletedAt          DATETIME2        NULL,
        FileName           NVARCHAR(260)    NULL,
        FileContentType    NVARCHAR(100)    NULL,
        FileSizeBytes      BIGINT           NULL,
        FileUrl            NVARCHAR(2000)   NULL
    );
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ChatMessages_Conversation_Created' AND object_id = OBJECT_ID(N'dbo.ChatMessages'))
    CREATE INDEX IX_ChatMessages_Conversation_Created ON dbo.ChatMessages (ChatConversationId, CreatedAt DESC) INCLUDE (SenderUserId, DeletedAt);

IF OBJECT_ID(N'dbo.ChatMentions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatMentions (
        ChatMentionId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_ChatMentions PRIMARY KEY,
        ChatMessageId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_ChatMentions_Message REFERENCES dbo.ChatMessages (ChatMessageId),
        ChatConversationId UNIQUEIDENTIFIER NOT NULL,
        Kind               NVARCHAR(10)     NOT NULL,
        UserId             UNIQUEIDENTIFIER NULL,
        PatientId          NVARCHAR(50)     NULL,
        CreatedAt          DATETIME2        NOT NULL CONSTRAINT DF_ChatMentions_CreatedAt DEFAULT (SYSUTCDATETIME())
    );
END;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ChatMentions_User' AND object_id = OBJECT_ID(N'dbo.ChatMentions'))
    CREATE INDEX IX_ChatMentions_User ON dbo.ChatMentions (UserId, CreatedAt DESC) INCLUDE (ChatMessageId, ChatConversationId) WHERE UserId IS NOT NULL;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ChatMentions_Patient' AND object_id = OBJECT_ID(N'dbo.ChatMentions'))
    CREATE INDEX IX_ChatMentions_Patient ON dbo.ChatMentions (PatientId, CreatedAt DESC) WHERE PatientId IS NOT NULL;
