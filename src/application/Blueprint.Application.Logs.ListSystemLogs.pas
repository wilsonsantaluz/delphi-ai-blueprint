unit Blueprint.Application.Logs.ListSystemLogs;

// Use case: page the system log. Requires logs.read.

interface

uses
  Blueprint.Domain.Ports,
  Blueprint.Domain.Management,
  Blueprint.Application.Authorization,
  Blueprint.Application.Transactions,
  Blueprint.Application.Observability.Types;

type
  TListSystemLogs = class
  private
    FEvents: IObservabilityRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const AEvents: IObservabilityRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AQuery: TPageQuery): TLogListResult;
  end;

implementation

uses
  System.SysUtils;

constructor TListSystemLogs.Create(const AEvents: IObservabilityRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (AEvents = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FEvents := AEvents;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TListSystemLogs.Execute(const AQuery: TPageQuery): TLogListResult;
var
  Items: TArray<TLogDto>;
  Total: Integer;
begin
  FPolicy.Require('logs.read');
  AQuery.Validate;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      Items := FEvents.LogList(AQuery, Total);
    end);
  Result.Items := Items;
  Result.Total := Total;
end;

end.
