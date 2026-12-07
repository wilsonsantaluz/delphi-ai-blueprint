unit Blueprint.Application.Dashboard.GetDashboard;

// Use case: read the dashboard counters. Requires dashboard.read.

interface

uses
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Dashboard.Counts,
  Blueprint.Application.Dashboard.Types,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions;

type
  TGetDashboard = class
  private
    FEvents: IDashboardQueries;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const AEvents: IDashboardQueries;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute: TDashboardResult;
  end;

implementation

uses
  System.SysUtils;

constructor TGetDashboard.Create(const AEvents: IDashboardQueries;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (AEvents = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FEvents := AEvents;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TGetDashboard.Execute: TDashboardResult;
var
  Value: TDashboardCounts;
begin
  FPolicy.Require('dashboard.read');
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      Value := FEvents.Counts;
    end);
  Result.Customers := Value.Customers;
  Result.Users := Value.Users;
  Result.Roles := Value.Roles;
  Result.AuditEvents := Value.AuditEvents;
end;

end.
