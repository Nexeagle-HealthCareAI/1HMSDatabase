-- 2026-11: Unclaimed doctors on Doctor Dekho (claude/unclaimed-doctors-design.md).
-- Doctors whose hospital is not on 1HMS, listed by the NexEagle team, with appointment requests that staff (or the
-- clinic, through a WhatsApp link) confirm, help calls, visit-guide leads, and the follow-up after a visit.
-- New tables only; nothing existing changes. /public/doctors and partner booking never read these tables.
-- Safe to run more than once. Run BEFORE deploying the API. Rollback: db/rollback/rollback_unclaimed_doctors_2026_11.sql.
SET NOCOUNT ON;
GO

-- ---------------------------------------------------------------------------------------------------------------
-- UnclaimedClinics: a hospital or clinic that is not on 1HMS.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.UnclaimedClinics','U') IS NULL
BEGIN
  CREATE TABLE dbo.UnclaimedClinics
  (
    ClinicId              UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_UC_Id DEFAULT NEWSEQUENTIALID(),
    [Name]                NVARCHAR(200)    NOT NULL,
    Kind                  NVARCHAR(20)     NOT NULL CONSTRAINT DF_UC_Kind DEFAULT 'clinic',
    [Address]             NVARCHAR(400)    NULL,
    Landmark              NVARCHAR(200)    NULL,
    City                  NVARCHAR(100)    NOT NULL,
    [State]               NVARCHAR(100)    NULL,
    Pincode               NVARCHAR(10)     NULL,
    Latitude              DECIMAL(9,6)     NULL,
    Longitude             DECIMAL(9,6)     NULL,
    ReceptionPhone        NVARCHAR(20)     NULL,   -- the published reception number only
    Website               NVARCHAR(300)    NULL,

    Has24x7Emergency      BIT              NOT NULL CONSTRAINT DF_UC_Emerg DEFAULT (0),
    HasAmbulance          BIT              NOT NULL CONSTRAINT DF_UC_Amb DEFAULT (0),
    HasLab                BIT              NOT NULL CONSTRAINT DF_UC_Lab DEFAULT (0),
    HasXray               BIT              NOT NULL CONSTRAINT DF_UC_Xray DEFAULT (0),
    HasPharmacy           BIT              NOT NULL CONSTRAINT DF_UC_Pharm DEFAULT (0),
    PmjayEmpanelled       BIT              NOT NULL CONSTRAINT DF_UC_Pmjay DEFAULT (0),
    NabhStatus            NVARCHAR(20)     NULL,
    PaymentModes          NVARCHAR(200)    NULL,

    AcceptsRequests       BIT              NOT NULL CONSTRAINT DF_UC_Accepts DEFAULT (0),
    RequestPhone          NVARCHAR(20)     NULL,   -- for staff calls; never shown publicly

    WhatsAppOptIn         BIT              NOT NULL CONSTRAINT DF_UC_WaOptIn DEFAULT (0),
    WhatsAppNumber        NVARCHAR(20)     NULL,
    WhatsAppOptInAt       DATETIME2(3)     NULL,
    WhatsAppOptInBy       NVARCHAR(100)    NULL,   -- CMS user who recorded it
    WhatsAppOptedOutAt    DATETIME2(3)     NULL,   -- set by "Stop these messages"; links never go out after this
    MonthlySummarySentAt  DATETIME2(3)     NULL,

    [Source]              NVARCHAR(30)     NOT NULL CONSTRAINT DF_UC_Source DEFAULT 'field_visit',
    SourceNote            NVARCHAR(500)    NULL,
    EvidencePhotoUrl      NVARCHAR(500)    NULL,
    ConsentStatus         NVARCHAR(20)     NOT NULL CONSTRAINT DF_UC_Consent DEFAULT 'none',
    ConsentAt             DATETIME2(3)     NULL,
    ConsentBy             NVARCHAR(100)    NULL,

    LinkedHospitalId      UNIQUEIDENTIFIER NULL,   -- the 1HMS hospital after it joins
    [Status]              NVARCHAR(20)     NOT NULL CONSTRAINT DF_UC_Status DEFAULT 'active',

    CreatedBy             NVARCHAR(100)    NULL,
    CreatedAt             DATETIME2(3)     NOT NULL CONSTRAINT DF_UC_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedBy             NVARCHAR(100)    NULL,
    UpdatedAt             DATETIME2(3)     NOT NULL CONSTRAINT DF_UC_UpdatedAt DEFAULT SYSUTCDATETIME(),
    LastVerifiedAt        DATETIME2(3)     NULL,
    LastVerifiedBy        NVARCHAR(100)    NULL,

    CONSTRAINT PK_UnclaimedClinics PRIMARY KEY CLUSTERED (ClinicId),
    CONSTRAINT FK_UC_Hospital FOREIGN KEY (LinkedHospitalId) REFERENCES dbo.Hospitals (HospitalID),
    CONSTRAINT CK_UC_Kind     CHECK (Kind IN ('hospital','clinic','nursing_home','diagnostic_centre')),
    CONSTRAINT CK_UC_Source   CHECK ([Source] IN ('field_visit','clinic_website','signboard','visiting_list','other')),
    CONSTRAINT CK_UC_Consent  CHECK (ConsentStatus IN ('none','verbal_on_visit','written')),
    CONSTRAINT CK_UC_Status   CHECK ([Status] IN ('active','closed'))
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_UC_City' AND object_id=OBJECT_ID('dbo.UnclaimedClinics'))
  CREATE INDEX IX_UC_City ON dbo.UnclaimedClinics (City) INCLUDE ([Name], [Status]);
GO

-- ---------------------------------------------------------------------------------------------------------------
-- UnclaimedDoctors: one doctor's public profile.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.UnclaimedDoctors','U') IS NULL
BEGIN
  CREATE TABLE dbo.UnclaimedDoctors
  (
    DoctorId                UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_UD_Id DEFAULT NEWSEQUENTIALID(),
    FullName                NVARCHAR(150)    NOT NULL,
    Slug                    NVARCHAR(200)    NOT NULL,
    Gender                  NVARCHAR(10)     NULL,   -- only if the doctor states it
    PhotoUrl                NVARCHAR(500)    NULL,   -- only with permission
    SpecialityId            UNIQUEIDENTIFIER NOT NULL,
    FocusAreas              NVARCHAR(500)    NULL,
    Qualifications          NVARCHAR(300)    NULL,
    ExperienceYears         INT              NULL,
    Languages               NVARCHAR(200)    NULL,

    RegistrationNumber      NVARCHAR(50)     NULL,
    RegistrationCouncil     NVARCHAR(100)    NULL,
    RegistrationYear        INT              NULL,
    RegistrationVerifiedAt  DATETIME2(3)     NULL,
    RegistrationVerifiedBy  NVARCHAR(100)    NULL,

    [Status]                NVARCHAR(20)     NOT NULL CONSTRAINT DF_UD_Status DEFAULT 'draft',
    DelistReason            NVARCHAR(30)     NULL,
    ReviewFlaggedAt         DATETIME2(3)     NULL,   -- 3 no-shows or 3 "not good" in 30 days
    ReviewFlagReason        NVARCHAR(200)    NULL,

    [Source]                NVARCHAR(30)     NOT NULL CONSTRAINT DF_UD_Source DEFAULT 'field_visit',
    SourceNote              NVARCHAR(500)    NULL,
    EvidencePhotoUrl        NVARCHAR(500)    NULL,
    ConsentStatus           NVARCHAR(20)     NOT NULL CONSTRAINT DF_UD_Consent DEFAULT 'none',
    ConsentAt               DATETIME2(3)     NULL,
    ConsentBy               NVARCHAR(100)    NULL,

    ClaimedDoctorId         UNIQUEIDENTIFIER NULL,   -- the 1HMS Doctors row after claiming; drives the redirect
    ClaimedAt               DATETIME2(3)     NULL,

    CreatedBy               NVARCHAR(100)    NULL,
    CreatedAt               DATETIME2(3)     NOT NULL CONSTRAINT DF_UD_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedBy               NVARCHAR(100)    NULL,
    UpdatedAt               DATETIME2(3)     NOT NULL CONSTRAINT DF_UD_UpdatedAt DEFAULT SYSUTCDATETIME(),
    LastVerifiedAt          DATETIME2(3)     NULL,
    LastVerifiedBy          NVARCHAR(100)    NULL,
    PublishedAt             DATETIME2(3)     NULL,

    CONSTRAINT PK_UnclaimedDoctors PRIMARY KEY CLUSTERED (DoctorId),
    CONSTRAINT UQ_UD_Slug UNIQUE (Slug),
    CONSTRAINT FK_UD_Speciality FOREIGN KEY (SpecialityId) REFERENCES dbo.MedicalSpecialities (SpecialityId),
    CONSTRAINT FK_UD_Claimed FOREIGN KEY (ClaimedDoctorId) REFERENCES dbo.Doctors (DoctorID),
    CONSTRAINT CK_UD_Status  CHECK ([Status] IN ('draft','published','delisted','claimed')),
    CONSTRAINT CK_UD_Delist  CHECK (DelistReason IS NULL OR DelistReason IN ('doctor_asked','wrong_data','repeated_failures','not_rechecked','other')),
    CONSTRAINT CK_UD_Source  CHECK ([Source] IN ('field_visit','clinic_website','signboard','visiting_list','other')),
    CONSTRAINT CK_UD_Consent CHECK (ConsentStatus IN ('none','verbal_on_visit','written')),
    CONSTRAINT CK_UD_Gender  CHECK (Gender IS NULL OR Gender IN ('male','female','other'))
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_UD_Status_Speciality' AND object_id=OBJECT_ID('dbo.UnclaimedDoctors'))
  CREATE INDEX IX_UD_Status_Speciality ON dbo.UnclaimedDoctors ([Status], SpecialityId) INCLUDE (FullName, Slug, LastVerifiedAt);
GO

-- ---------------------------------------------------------------------------------------------------------------
-- UnclaimedChambers: where and when the doctor sees patients. One doctor can have several.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.UnclaimedChambers','U') IS NULL
BEGIN
  CREATE TABLE dbo.UnclaimedChambers
  (
    ChamberId         UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_UCh_Id DEFAULT NEWSEQUENTIALID(),
    DoctorId          UNIQUEIDENTIFIER NOT NULL,
    ClinicId          UNIQUEIDENTIFIER NOT NULL,
    IsPrimary         BIT              NOT NULL CONSTRAINT DF_UCh_Primary DEFAULT (0),
    ScheduleJson      NVARCHAR(2000)   NOT NULL CONSTRAINT DF_UCh_Schedule DEFAULT '[]',  -- [{"day":"Mon","from":"10:00","to":"14:00"}]
    TokenStartTime    NVARCHAR(10)     NULL,
    WalkInMode        NVARCHAR(20)     NOT NULL CONSTRAINT DF_UCh_WalkIn DEFAULT 'both',
    Fee               DECIMAL(10,2)    NULL,
    FreeFollowUpDays  INT              NULL,
    Notes             NVARCHAR(500)    NULL,
    CreatedAt         DATETIME2(3)     NOT NULL CONSTRAINT DF_UCh_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt         DATETIME2(3)     NOT NULL CONSTRAINT DF_UCh_UpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_UnclaimedChambers PRIMARY KEY CLUSTERED (ChamberId),
    CONSTRAINT UQ_UCh_DoctorClinic UNIQUE (DoctorId, ClinicId),
    CONSTRAINT FK_UCh_Doctor FOREIGN KEY (DoctorId) REFERENCES dbo.UnclaimedDoctors (DoctorId) ON DELETE CASCADE,
    CONSTRAINT FK_UCh_Clinic FOREIGN KEY (ClinicId) REFERENCES dbo.UnclaimedClinics (ClinicId),
    CONSTRAINT CK_UCh_WalkIn CHECK (WalkInMode IN ('walk_in','call_first','both')),
    CONSTRAINT CK_UCh_Schedule CHECK (ISJSON(ScheduleJson) = 1),
    CONSTRAINT CK_UCh_FollowUp CHECK (FreeFollowUpDays IS NULL OR FreeFollowUpDays BETWEEN 1 AND 60)
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_UCh_Clinic' AND object_id=OBJECT_ID('dbo.UnclaimedChambers'))
  CREATE INDEX IX_UCh_Clinic ON dbo.UnclaimedChambers (ClinicId);
GO

-- ---------------------------------------------------------------------------------------------------------------
-- AppointmentRequests: a patient's request to see an unclaimed doctor, and its follow-up.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.AppointmentRequests','U') IS NULL
BEGIN
  CREATE TABLE dbo.AppointmentRequests
  (
    RequestId               UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_AR_Id DEFAULT NEWSEQUENTIALID(),
    Reference               NVARCHAR(12)     NOT NULL,   -- e.g. DD-7K3Q
    DoctorId                UNIQUEIDENTIFIER NOT NULL,
    ChamberId               UNIQUEIDENTIFIER NOT NULL,

    PatientName             NVARCHAR(150)    NULL,   -- cleared after 12 months
    PatientMobile           NVARCHAR(16)     NULL,   -- from the patient's OTP sign-in only; cleared after 12 months
    PatientAge              INT              NULL,
    PatientGender           NVARCHAR(10)     NULL,
    Reason                  NVARCHAR(300)    NULL,   -- optional, short; cleared after 12 months

    PreferredDate           DATE             NOT NULL,
    PreferredSlot           NVARCHAR(10)     NOT NULL,
    [Language]              NVARCHAR(10)     NOT NULL CONSTRAINT DF_AR_Lang DEFAULT 'hi',
    ConsentText             NVARCHAR(1000)   NOT NULL,
    ConsentAt               DATETIME2(3)     NOT NULL,

    [Status]                NVARCHAR(20)     NOT NULL CONSTRAINT DF_AR_Status DEFAULT 'new',
    ConfirmedDate           DATE             NULL,
    ConfirmedTime           NVARCHAR(10)     NULL,
    TokenNote               NVARCHAR(200)    NULL,
    ClinicResponseNote      NVARCHAR(500)    NULL,
    SuggestedDate           DATE             NULL,
    SuggestedTime           NVARCHAR(10)     NULL,

    [Route]                 NVARCHAR(10)     NULL,
    LinkSentAt              DATETIME2(3)     NULL,
    LinkAnsweredAt          DATETIME2(3)     NULL,
    MovedToCallAt           DATETIME2(3)     NULL,
    DelayNoticeSentAt       DATETIME2(3)     NULL,

    -- Follow-up
    ReminderSentAt          DATETIME2(3)     NULL,
    VisitCheckSentAt        DATETIME2(3)     NULL,
    VisitCheckRetriedAt     DATETIME2(3)     NULL,
    VisitOutcome            NVARCHAR(12)     NULL,
    VisitAnsweredAt         DATETIME2(3)     NULL,
    FeedbackOverall         NVARCHAR(10)     NULL,
    FeedbackOnTime          NVARCHAR(12)     NULL,
    FeedbackAt              DATETIME2(3)     NULL,
    FollowUpDueOn           DATE             NULL,
    FollowUpReminderSentAt  DATETIME2(3)     NULL,
    RebookOfRequestId       UNIQUEIDENTIFIER NULL,
    FollowUpHandledAt       DATETIME2(3)     NULL,   -- staff closed it in the Follow-ups tab
    FollowUpHandledBy       NVARCHAR(100)    NULL,

    AssignedTo              NVARCHAR(100)    NULL,
    DueAt                   DATETIME2(3)     NOT NULL,
    [Source]                NVARCHAR(12)     NOT NULL CONSTRAINT DF_AR_Source DEFAULT 'web',
    HelpCallId              UNIQUEIDENTIFIER NULL,
    CreatedAt               DATETIME2(3)     NOT NULL CONSTRAINT DF_AR_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt               DATETIME2(3)     NOT NULL CONSTRAINT DF_AR_UpdatedAt DEFAULT SYSUTCDATETIME(),
    ClosedAt                DATETIME2(3)     NULL,
    AnonymisedAt            DATETIME2(3)     NULL,

    CONSTRAINT PK_AppointmentRequests PRIMARY KEY CLUSTERED (RequestId),
    CONSTRAINT UQ_AR_Reference UNIQUE (Reference),
    CONSTRAINT FK_AR_Doctor  FOREIGN KEY (DoctorId)  REFERENCES dbo.UnclaimedDoctors (DoctorId),
    CONSTRAINT FK_AR_Chamber FOREIGN KEY (ChamberId) REFERENCES dbo.UnclaimedChambers (ChamberId),
    CONSTRAINT FK_AR_Rebook  FOREIGN KEY (RebookOfRequestId) REFERENCES dbo.AppointmentRequests (RequestId),
    CONSTRAINT CK_AR_Slot    CHECK (PreferredSlot IN ('morning','afternoon','evening')),
    CONSTRAINT CK_AR_Status  CHECK ([Status] IN ('new','calling','sent','confirmed','suggested','declined','expired','cancelled','visited','no_show')),
    CONSTRAINT CK_AR_Route   CHECK ([Route] IS NULL OR [Route] IN ('link','call')),
    CONSTRAINT CK_AR_Source  CHECK ([Source] IN ('web','app','help_call','whatsapp','followup','rebook')),
    CONSTRAINT CK_AR_Visit   CHECK (VisitOutcome IS NULL OR VisitOutcome IN ('went','did_not_go')),
    CONSTRAINT CK_AR_FbAll   CHECK (FeedbackOverall IS NULL OR FeedbackOverall IN ('good','ok','not_good')),
    CONSTRAINT CK_AR_FbTime  CHECK (FeedbackOnTime IS NULL OR FeedbackOnTime IN ('on_time','waited_long'))
  );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_AR_Status_DueAt' AND object_id=OBJECT_ID('dbo.AppointmentRequests'))
  CREATE INDEX IX_AR_Status_DueAt ON dbo.AppointmentRequests ([Status], DueAt) INCLUDE (DoctorId, AssignedTo);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_AR_Mobile_CreatedAt' AND object_id=OBJECT_ID('dbo.AppointmentRequests'))
  CREATE INDEX IX_AR_Mobile_CreatedAt ON dbo.AppointmentRequests (PatientMobile, CreatedAt) WHERE PatientMobile IS NOT NULL;
GO
-- The follow-up service looks for confirmed visits by date.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_AR_Status_ConfirmedDate' AND object_id=OBJECT_ID('dbo.AppointmentRequests'))
  CREATE INDEX IX_AR_Status_ConfirmedDate ON dbo.AppointmentRequests ([Status], ConfirmedDate)
  INCLUDE (ReminderSentAt, VisitCheckSentAt, VisitCheckRetriedAt, VisitOutcome);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_AR_FollowUpDueOn' AND object_id=OBJECT_ID('dbo.AppointmentRequests'))
  CREATE INDEX IX_AR_FollowUpDueOn ON dbo.AppointmentRequests (FollowUpDueOn) INCLUDE (FollowUpReminderSentAt)
  WHERE FollowUpDueOn IS NOT NULL;
GO

-- ---------------------------------------------------------------------------------------------------------------
-- AppointmentRequestEvents: who did what to a request, and when.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.AppointmentRequestEvents','U') IS NULL
BEGIN
  CREATE TABLE dbo.AppointmentRequestEvents
  (
    EventId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_ARE_Id DEFAULT NEWSEQUENTIALID(),
    RequestId    UNIQUEIDENTIFIER NOT NULL,
    [At]         DATETIME2(3)     NOT NULL CONSTRAINT DF_ARE_At DEFAULT SYSUTCDATETIME(),
    ActorType    NVARCHAR(10)     NOT NULL,
    ActorId      NVARCHAR(100)    NULL,
    [Status]     NVARCHAR(20)     NULL,   -- the status after this event, if it changed
    Note         NVARCHAR(500)    NULL,
    MessageSent  NVARCHAR(50)     NULL,   -- WhatsApp template name, if one went out

    CONSTRAINT PK_AppointmentRequestEvents PRIMARY KEY CLUSTERED (EventId),
    CONSTRAINT FK_ARE_Request FOREIGN KEY (RequestId) REFERENCES dbo.AppointmentRequests (RequestId) ON DELETE CASCADE,
    CONSTRAINT CK_ARE_Actor CHECK (ActorType IN ('patient','staff','clinic','system'))
  );
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_ARE_Request' AND object_id=OBJECT_ID('dbo.AppointmentRequestEvents'))
  CREATE INDEX IX_ARE_Request ON dbo.AppointmentRequestEvents (RequestId, [At]);
GO

-- ---------------------------------------------------------------------------------------------------------------
-- ClinicRequestLinks (phase 2): single-use links for an opted-in clinic to answer without logging in.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.ClinicRequestLinks','U') IS NULL
BEGIN
  CREATE TABLE dbo.ClinicRequestLinks
  (
    LinkId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CRL_Id DEFAULT NEWSEQUENTIALID(),
    RequestId   UNIQUEIDENTIFIER NOT NULL,
    TokenHash   CHAR(64)         NOT NULL,   -- SHA-256 hex; the token itself is only in the WhatsApp message
    ExpiresAt   DATETIME2(3)     NOT NULL,
    CreatedAt   DATETIME2(3)     NOT NULL CONSTRAINT DF_CRL_CreatedAt DEFAULT SYSUTCDATETIME(),
    OpenedAt    DATETIME2(3)     NULL,
    UsedAt      DATETIME2(3)     NULL,
    UsedAction  NVARCHAR(12)     NULL,

    CONSTRAINT PK_ClinicRequestLinks PRIMARY KEY CLUSTERED (LinkId),
    CONSTRAINT UQ_CRL_TokenHash UNIQUE (TokenHash),
    CONSTRAINT FK_CRL_Request FOREIGN KEY (RequestId) REFERENCES dbo.AppointmentRequests (RequestId) ON DELETE CASCADE,
    CONSTRAINT CK_CRL_Action CHECK (UsedAction IS NULL OR UsedAction IN ('confirm','suggest','decline','stop'))
  );
END
GO

-- ---------------------------------------------------------------------------------------------------------------
-- UnclaimedLeads (option 1): Call and Directions taps on an unclaimed page. Nothing about the person.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.UnclaimedLeads','U') IS NULL
BEGIN
  CREATE TABLE dbo.UnclaimedLeads
  (
    LeadId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_UL_Id DEFAULT NEWSEQUENTIALID(),
    DoctorId   UNIQUEIDENTIFIER NOT NULL,
    ClinicId   UNIQUEIDENTIFIER NULL,
    [Action]   NVARCHAR(16)     NOT NULL,
    SessionId  NVARCHAR(64)     NULL,   -- the site's anonymous session id, for de-duplication
    [At]       DATETIME2(3)     NOT NULL CONSTRAINT DF_UL_At DEFAULT SYSUTCDATETIME(),
    [Source]   NVARCHAR(8)      NOT NULL CONSTRAINT DF_UL_Source DEFAULT 'web',

    CONSTRAINT PK_UnclaimedLeads PRIMARY KEY CLUSTERED (LeadId),
    CONSTRAINT FK_UL_Doctor FOREIGN KEY (DoctorId) REFERENCES dbo.UnclaimedDoctors (DoctorId),
    CONSTRAINT FK_UL_Clinic FOREIGN KEY (ClinicId) REFERENCES dbo.UnclaimedClinics (ClinicId),
    CONSTRAINT CK_UL_Action CHECK ([Action] IN ('call','directions','profile_view')),
    CONSTRAINT CK_UL_Source CHECK ([Source] IN ('web','app'))
  );
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_UL_Clinic_At' AND object_id=OBJECT_ID('dbo.UnclaimedLeads'))
  CREATE INDEX IX_UL_Clinic_At ON dbo.UnclaimedLeads (ClinicId, [At]) INCLUDE ([Action]);
GO

-- ---------------------------------------------------------------------------------------------------------------
-- HelpCalls (option 5): a patient's "Call me back" request, and its history.
-- ---------------------------------------------------------------------------------------------------------------
IF OBJECT_ID('dbo.HelpCalls','U') IS NULL
BEGIN
  CREATE TABLE dbo.HelpCalls
  (
    CallId          UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HC_Id DEFAULT NEWSEQUENTIALID(),
    Reference       NVARCHAR(12)     NOT NULL,   -- e.g. HC-31
    PatientMobile   NVARCHAR(16)     NULL,       -- OTP-verified; cleared after 12 months
    PatientName     NVARCHAR(150)    NULL,
    Town            NVARCHAR(100)    NULL,
    Topic           NVARCHAR(60)     NULL,
    Words           NVARCHAR(300)    NULL,       -- cleared after 12 months
    [Language]      NVARCHAR(10)     NOT NULL CONSTRAINT DF_HC_Lang DEFAULT 'hi',
    CallBy          NVARCHAR(12)     NOT NULL CONSTRAINT DF_HC_CallBy DEFAULT 'within_hour',
    FromPage        NVARCHAR(20)     NULL,
    ConsentText     NVARCHAR(1000)   NOT NULL,
    ConsentAt       DATETIME2(3)     NOT NULL,
    [Status]        NVARCHAR(20)     NOT NULL CONSTRAINT DF_HC_Status DEFAULT 'new',
    AppointmentId   UNIQUEIDENTIFIER NULL,       -- a partner booking made for the patient
    RequestId       UNIQUEIDENTIFIER NULL,       -- an unclaimed request made for the patient
    AssignedTo      NVARCHAR(100)    NULL,
    DueAt           DATETIME2(3)     NOT NULL,
    Attempts        INT              NOT NULL CONSTRAINT DF_HC_Attempts DEFAULT (0),
    CreatedAt       DATETIME2(3)     NOT NULL CONSTRAINT DF_HC_CreatedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt       DATETIME2(3)     NOT NULL CONSTRAINT DF_HC_UpdatedAt DEFAULT SYSUTCDATETIME(),
    ClosedAt        DATETIME2(3)     NULL,
    AnonymisedAt    DATETIME2(3)     NULL,

    CONSTRAINT PK_HelpCalls PRIMARY KEY CLUSTERED (CallId),
    CONSTRAINT UQ_HC_Reference UNIQUE (Reference),
    CONSTRAINT FK_HC_Request FOREIGN KEY (RequestId) REFERENCES dbo.AppointmentRequests (RequestId),
    CONSTRAINT CK_HC_CallBy  CHECK (CallBy IN ('within_hour','evening','tomorrow')),
    CONSTRAINT CK_HC_From    CHECK (FromPage IS NULL OR FromPage IN ('doctor_page','empty_search','list','vita')),
    CONSTRAINT CK_HC_Status  CHECK ([Status] IN ('new','calling','no_answer','booked','requested','visit_details_sent','emergency_advised','closed'))
  );
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_HC_Status_DueAt' AND object_id=OBJECT_ID('dbo.HelpCalls'))
  CREATE INDEX IX_HC_Status_DueAt ON dbo.HelpCalls ([Status], DueAt) INCLUDE (AssignedTo);
GO

IF OBJECT_ID('dbo.HelpCallEvents','U') IS NULL
BEGIN
  CREATE TABLE dbo.HelpCallEvents
  (
    EventId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HCE_Id DEFAULT NEWSEQUENTIALID(),
    CallId       UNIQUEIDENTIFIER NOT NULL,
    [At]         DATETIME2(3)     NOT NULL CONSTRAINT DF_HCE_At DEFAULT SYSUTCDATETIME(),
    ActorType    NVARCHAR(10)     NOT NULL,
    ActorId      NVARCHAR(100)    NULL,
    [Status]     NVARCHAR(20)     NULL,
    Note         NVARCHAR(500)    NULL,
    MessageSent  NVARCHAR(50)     NULL,

    CONSTRAINT PK_HelpCallEvents PRIMARY KEY CLUSTERED (EventId),
    CONSTRAINT FK_HCE_Call FOREIGN KEY (CallId) REFERENCES dbo.HelpCalls (CallId) ON DELETE CASCADE,
    CONSTRAINT CK_HCE_Actor CHECK (ActorType IN ('patient','staff','system'))
  );
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_HCE_Call' AND object_id=OBJECT_ID('dbo.HelpCallEvents'))
  CREATE INDEX IX_HCE_Call ON dbo.HelpCallEvents (CallId, [At]);
GO

-- HelpCalls -> AppointmentRequests is above; the reverse link (a request made from a help call) is added here,
-- once both tables exist.
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name='FK_AR_HelpCall')
  ALTER TABLE dbo.AppointmentRequests ADD CONSTRAINT FK_AR_HelpCall FOREIGN KEY (HelpCallId) REFERENCES dbo.HelpCalls (CallId);
GO

-- The background job (1HMSAPI UnclaimedDoctorsBackgroundService) starts OFF; switch it on in the CMS Night Jobs panel once the
-- request_* WhatsApp templates are approved in Meta.
IF OBJECT_ID('dbo.JobSettings','U') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.JobSettings WHERE JobName = N'UnclaimedDoctors')
    INSERT INTO dbo.JobSettings (JobName, LastExecutionDateUTC, IsActive) VALUES (N'UnclaimedDoctors', NULL, 0);
GO

PRINT 'unclaimed_doctors_2026_11: tables ready';
GO
