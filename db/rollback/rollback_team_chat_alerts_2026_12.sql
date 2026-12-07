-- Rollback for team_chat_alerts_2026_12.sql. Every device has to turn notifications on again afterwards.
SET NOCOUNT ON;
IF OBJECT_ID(N'dbo.ChatAlerts', N'U') IS NOT NULL DROP TABLE dbo.ChatAlerts;
IF OBJECT_ID(N'dbo.ChatPushSubscriptions', N'U') IS NOT NULL DROP TABLE dbo.ChatPushSubscriptions;
