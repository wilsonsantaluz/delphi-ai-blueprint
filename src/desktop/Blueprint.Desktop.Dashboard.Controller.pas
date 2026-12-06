unit Blueprint.Desktop.Dashboard.Controller;

// Counters and recent activity for the dashboard screen.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Api;

type
  TDashboardController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function Load: TDashboardStats;
    procedure LoadActivity(const APage, APageSize: Integer;
      out ARows: TArray<TEventRow>; out ATotal: Integer);
  end;

implementation

constructor TDashboardController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

function TDashboardController.Load: TDashboardStats;
begin
  Result := FApi.Dashboard;
end;

procedure TDashboardController.LoadActivity(const APage, APageSize: Integer;
  out ARows: TArray<TEventRow>; out ATotal: Integer);
begin
  ARows := FApi.ListAudit('', '-occurred_at', APage, APageSize, ATotal);
end;

end.
