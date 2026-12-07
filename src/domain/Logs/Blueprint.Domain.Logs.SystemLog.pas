unit Blueprint.Domain.Logs.SystemLog;

// Technical log, distinct from the business audit trail: lifecycle events and
// unexpected failures, correlated with the request that produced them.

interface

uses
  Blueprint.Domain.Core.Paging;

type
  TSystemLog = record
    Id: string;
    Level: string;
    EventName: string;
    MessageText: string;
    CorrelationId: string;
    OccurredAt: string;
  end;

  ISystemLogRepository = interface
    ['{3C9A2F61-5E0B-4D8C-A7B2-9F1E6D4C0B37}']
    procedure Write(const ALevel, AEventName, AMessageText: string);
    function List(const AQuery: TPageQuery; out ATotal: Integer): TArray<TSystemLog>;
  end;

implementation

end.
