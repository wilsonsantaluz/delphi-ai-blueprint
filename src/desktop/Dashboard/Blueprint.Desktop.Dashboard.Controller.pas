unit Blueprint.Desktop.Dashboard.Controller;

// State and API orchestration for the Dashboard: counters plus the recent
// activity, newest first unless the user sorts the grid.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Dashboard.Gateway;

type
  TDashboardController = class
  private
    FGateway: IDashboardGateway;
  public
    constructor Create(const AGateway: IDashboardGateway);
    function Counts: TDashboardCounts;
    function Activity(const ARequest: TPageRequest; out ATotal: Integer): TArray<TActivityRow>;
  end;

implementation

constructor TDashboardController.Create(const AGateway: IDashboardGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Dashboard gateway is required.');
  FGateway := AGateway;
end;

function TDashboardController.Counts: TDashboardCounts;
begin
  Result := FGateway.Counts;
end;

function TDashboardController.Activity(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TActivityRow>;
var
  Request: TPageRequest;
begin
  Request := ARequest;
  if Request.Sort = '' then
    Request.Sort := '-occurred_at';
  Result := FGateway.Activity(Request, ATotal);
end;

end.
