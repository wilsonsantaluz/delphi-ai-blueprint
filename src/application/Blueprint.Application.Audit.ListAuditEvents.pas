unit Blueprint.Application.Audit.ListAuditEvents;

// Use case: page the audit trail. Requires audit.read.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.Observability.Types;

type
  TListAuditEvents = class
  private
    FEvents: IObservabilityRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const AEvents: IObservabilityRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AQuery: TPageQuery): TAuditListResult;
  end;

implementation

uses
  System.SysUtils;

constructor TListAuditEvents.Create(const AEvents: IObservabilityRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (AEvents = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FEvents := AEvents;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TListAuditEvents.Execute(const AQuery: TPageQuery): TAuditListResult;
var
  Items: TArray<TEventDto>;
  Total: Integer;
begin
  FPolicy.Require('audit.read');
  AQuery.Validate;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      Items := FEvents.AuditList(AQuery, Total);
    end);
  Result.Items := Items;
  Result.Total := Total;
end;

end.
