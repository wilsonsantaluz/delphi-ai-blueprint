unit Blueprint.Application.Logs.ListSystemLogs;

// Use case: page the system log. Requires logs.read.

interface

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Logs.SystemLog,
  Blueprint.Application.Logs.Types,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions;

type
  TListSystemLogs = class
  private
    FEvents: ISystemLogRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const AEvents: ISystemLogRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AQuery: TPageQuery): TLogListResult;
  end;

implementation

uses
  System.SysUtils;

constructor TListSystemLogs.Create(const AEvents: ISystemLogRepository;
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
  Items: TArray<TSystemLog>;
  Total: Integer;
begin
  FPolicy.Require('logs.read');
  AQuery.Validate;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      Items := FEvents.List(AQuery, Total);
    end);
  Result.Items := Items;
  Result.Total := Total;
end;

end.
