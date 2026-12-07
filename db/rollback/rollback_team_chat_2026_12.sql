-- Rollback for team_chat_2026_12.sql. Deletes every chat message; take a backup first.
SET NOCOUNT ON;
IF OBJECT_ID(N'dbo.ChatMentions', N'U') IS NOT NULL DROP TABLE dbo.ChatMentions;
IF OBJECT_ID(N'dbo.ChatMessages', N'U') IS NOT NULL DROP TABLE dbo.ChatMessages;
IF OBJECT_ID(N'dbo.ChatMembers', N'U') IS NOT NULL DROP TABLE dbo.ChatMembers;
IF OBJECT_ID(N'dbo.ChatConversations', N'U') IS NOT NULL DROP TABLE dbo.ChatConversations;
