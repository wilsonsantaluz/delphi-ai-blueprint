unit Blueprint.Desktop.Audit.Controller;

// Read-only audit trail: polling the API is the only command.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Api;

type
  TAuditController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    procedure Load(const ASearch, ASort: string; const APage, APageSize: Integer;
      out ARows: TArray<TEventRow>; out ATotal: Integer);
  end;

implementation

constructor TAuditController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

procedure TAuditController.Load(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ARows: TArray<TEventRow>;
  out ATotal: Integer);
begin
  ARows := FApi.ListAudit(ASearch, ASort, APage, APageSize, ATotal);
end;

end.
