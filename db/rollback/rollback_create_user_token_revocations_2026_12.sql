-- Rollback for db/schema/migrations/create_user_token_revocations_2026_12.sql.
-- Deploy the API without the token check first (the check fails open if the table is gone, but remove it anyway).
IF OBJECT_ID('dbo.UserTokenRevocations', 'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.UserTokenRevocations;
END
GO
