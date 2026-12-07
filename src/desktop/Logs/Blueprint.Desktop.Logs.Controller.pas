unit Blueprint.Desktop.Logs.Controller;

// State and API orchestration for the read-only System logs screen.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Logs.Gateway;

type
  TLogsController = class
  private
    FGateway: ILogsGateway;
  public
    constructor Create(const AGateway: ILogsGateway);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TSystemLogRow>;
  end;

implementation

constructor TLogsController.Create(const AGateway: ILogsGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Logs gateway is required.');
  FGateway := AGateway;
end;

function TLogsController.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TSystemLogRow>;
begin
  Result := FGateway.List(ARequest, ATotal);
end;

end.
