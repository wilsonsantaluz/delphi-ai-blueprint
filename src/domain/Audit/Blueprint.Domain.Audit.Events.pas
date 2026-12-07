unit Blueprint.Domain.Audit.Events;

// Read side of the business audit trail (writing is IAuditWriter in Core).

interface

uses
  Blueprint.Domain.Core.Paging;

type
  TAuditEvent = record
    Id: string;
    ActorId: string;
    Action: string;
    EntityType: string;
    EntityId: string;
    CorrelationId: string;
    OccurredAt: string;
  end;

  IAuditEventQueries = interface
    ['{F6AA52B3-88D2-4CB1-918C-017A24271004}']
    function List(const AQuery: TPageQuery; out ATotal: Integer): TArray<TAuditEvent>;
  end;

implementation

end.
