unit Blueprint.Desktop.Audit.Controller;

// State and API orchestration for the read-only Audit screen. Today that is a
// single list query; filters or exports added later belong here, not in the view.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Audit.Gateway;

type
  TAuditController = class
  private
    FGateway: IAuditGateway;
  public
    constructor Create(const AGateway: IAuditGateway);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TAuditEventRow>;
  end;

implementation

constructor TAuditController.Create(const AGateway: IAuditGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Audit gateway is required.');
  FGateway := AGateway;
end;

function TAuditController.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TAuditEventRow>;
begin
  Result := FGateway.List(ARequest, ATotal);
end;

end.
