-- =============================================================================
-- Migration: Create ClinicalPredictionFeedback
-- Description: What doctors and nurses said about a risk score shown on the
--              clinical analytics board (agree and acting / already knew /
--              disagree, with a reason). Read back on the track-record screen so
--              the model is judged by the people using it, not only by outcomes.
--              Insert-only, same shape as the other clinical score tables.
-- =============================================================================

IF OBJECT_ID('dbo.ClinicalPredictionFeedback', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClinicalPredictionFeedback (
        FeedbackId      UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_ClinPredFeedback_Id DEFAULT NEWSEQUENTIALID(),
        HospitalId      UNIQUEIDENTIFIER NOT NULL,
        AdmissionId     UNIQUEIDENTIFIER NOT NULL,
        ModelKey        NVARCHAR(40)     NOT NULL,   -- deterioration | sepsis | readmission
        Score           INT              NULL,
        Band            NVARCHAR(20)     NULL,
        Response        NVARCHAR(20)     NOT NULL,   -- AGREE | KNEW | DISAGREE
        Reason          NVARCHAR(500)    NULL,
        CreatedAt       DATETIME2(3)     NOT NULL CONSTRAINT DF_ClinPredFeedback_CreatedAt DEFAULT SYSUTCDATETIME(),
        CreatedBy       NVARCHAR(200)    NULL,

        CONSTRAINT PK_ClinicalPredictionFeedback PRIMARY KEY CLUSTERED (FeedbackId),
        CONSTRAINT FK_ClinPredFeedback_Admission FOREIGN KEY (AdmissionId) REFERENCES dbo.Admission(AdmissionId),
        CONSTRAINT CK_ClinPredFeedback_Response CHECK (Response IN (N'AGREE', N'KNEW', N'DISAGREE'))
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_ClinPredFeedback_Hospital_Model_Created' AND object_id = OBJECT_ID('dbo.ClinicalPredictionFeedback'))
    CREATE INDEX IX_ClinPredFeedback_Hospital_Model_Created ON dbo.ClinicalPredictionFeedback (HospitalId, ModelKey, CreatedAt) INCLUDE (Response, AdmissionId);
GO
