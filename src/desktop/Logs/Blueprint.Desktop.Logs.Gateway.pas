unit Blueprint.Desktop.Logs.Gateway;

// The System logs screen's view of the API: /v1/system-logs (read-only).

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Paging;

type
  TSystemLogRow = record
    Id: string;
    Level: string;
    EventName: string;
    Message: string;
    CorrelationId: string;
    OccurredAt: string;
  end;

  ILogsGateway = interface
    ['{C3D82A5F-6E19-4B7C-90A4-1F5E3B8D2C67}']
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TSystemLogRow>;
  end;

  TLogsGateway = class(TInterfacedObject, ILogsGateway)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TSystemLogRow>;
  end;

implementation

constructor TLogsGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TLogsGateway.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TSystemLogRow>;
begin
  Result := FConnection.GetPage<TSystemLogRow>('/v1/system-logs', ARequest, ATotal);
end;

end.
