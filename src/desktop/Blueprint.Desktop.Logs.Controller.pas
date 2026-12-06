unit Blueprint.Desktop.Logs.Controller;

// Read-only technical logs: polling the API is the only command.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Api;

type
  TLogsController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TLogRow>; out ATotal: Integer);
  end;

implementation

constructor TLogsController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

procedure TLogsController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TLogRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListLogs(ASearch, ASort, APage, APageSize, ATotal);
end;

end.
