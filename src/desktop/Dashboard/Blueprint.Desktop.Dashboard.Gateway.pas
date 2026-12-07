unit Blueprint.Desktop.Dashboard.Gateway;

// The Dashboard screen's view of the API: /v1/dashboard counters and the most
// recent entries of /v1/audit-logs, read through the dashboard's own records.

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Paging;

type
  TDashboardCounts = record
    Customers: Integer;
    Users: Integer;
    Roles: Integer;
    AuditEvents: Integer;
  end;

  TActivityRow = record
    Id: string;
    ActorId: string;
    Action: string;
    EntityType: string;
    EntityId: string;
    CorrelationId: string;
    OccurredAt: string;
  end;

  IDashboardGateway = interface
    ['{E1A7C3B9-4F26-4D85-A0C2-8B6D9E3F5A12}']
    function Counts: TDashboardCounts;
    function Activity(const ARequest: TPageRequest; out ATotal: Integer): TArray<TActivityRow>;
  end;

  TDashboardGateway = class(TInterfacedObject, IDashboardGateway)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function Counts: TDashboardCounts;
    function Activity(const ARequest: TPageRequest; out ATotal: Integer): TArray<TActivityRow>;
  end;

implementation

constructor TDashboardGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TDashboardGateway.Counts: TDashboardCounts;
begin
  Result := FConnection.GetRecord<TDashboardCounts>('/v1/dashboard');
end;

function TDashboardGateway.Activity(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TActivityRow>;
begin
  Result := FConnection.GetPage<TActivityRow>('/v1/audit-logs', ARequest, ATotal);
end;

end.
