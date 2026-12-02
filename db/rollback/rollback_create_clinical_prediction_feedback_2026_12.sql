-- Reverses create_clinical_prediction_feedback_2026_12.sql.
DROP INDEX IF EXISTS IX_ClinPredFeedback_Hospital_Model_Created ON dbo.ClinicalPredictionFeedback;
GO
DROP TABLE IF EXISTS dbo.ClinicalPredictionFeedback;
GO
