unit Blueprint.Desktop.Audit.Gateway;

// The Audit screen's view of the API: /v1/audit-logs (read-only).

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Paging;

type
  TAuditEventRow = record
    Id: string;
    ActorId: string;
    Action: string;
    EntityType: string;
    EntityId: string;
    CorrelationId: string;
    OccurredAt: string;
  end;

  IAuditGateway = interface
    ['{5B9E1F37-2C84-4D6A-B3F0-7A2E8C4D1B96}']
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TAuditEventRow>;
  end;

  TAuditGateway = class(TInterfacedObject, IAuditGateway)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TAuditEventRow>;
  end;

implementation

constructor TAuditGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TAuditGateway.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TAuditEventRow>;
begin
  Result := FConnection.GetPage<TAuditEventRow>('/v1/audit-logs', ARequest, ATotal);
end;

end.
