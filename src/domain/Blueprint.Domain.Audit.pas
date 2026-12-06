unit Blueprint.Domain.Audit;

interface

uses System.SysUtils;

type
  // Independent business-audit event. Never put credentials or secrets in payload.
  TAuditEvent = record
    EventId: string;
    ActorId: string;
    Action: string;
    EntityType: string;
    EntityId: string;
    CorrelationId: string;
    OccurredUtc: TDateTime;
  end;

  TTechnicalLogLevel = (llDebug, llInfo, llWarning, llError);
  TTechnicalLog = record
    Level: TTechnicalLogLevel;
    EventName: string;
    Message: string;
    CorrelationId: string;
    OccurredUtc: TDateTime;
  end;

implementation

end.
