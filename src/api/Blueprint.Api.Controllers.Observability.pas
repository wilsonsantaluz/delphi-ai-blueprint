unit Blueprint.Api.Controllers.Observability;

// Read-only observability controllers: audit trail, technical logs and the
// dashboard counters. One action per application use case.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TObservabilityController = class
  public
    [HttpGet('/audit-logs')]
    function AuditLogs(AContext: IHttpContext): IResult;
    [HttpGet('/system-logs')]
    function SystemLogs(AContext: IHttpContext): IResult;
    [HttpGet('/dashboard')]
    function Dashboard(AContext: IHttpContext): IResult;
  end;

implementation

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Application.Audit.Types,
  Blueprint.Application.Logs.Types,
  Blueprint.Application.Dashboard.Types,
  Blueprint.Api.Contracts,
  Blueprint.Api.Transport,
  Blueprint.Api.Scope;

function TObservabilityController.AuditLogs(AContext: IHttpContext): IResult;
var
  Query: TPageQuery;
  Outcome: TAuditListResult;
begin
  Query := PageFrom(AContext);
  Outcome := ScopeOf(AContext).ListAuditEvents.Execute(Query);
  Result := TApiJsonResult.Create(200,
    TValue.From<TEventPage>(EventPageOf(Outcome, Query)));
end;

function TObservabilityController.SystemLogs(AContext: IHttpContext): IResult;
var
  Query: TPageQuery;
  Outcome: TLogListResult;
begin
  Query := PageFrom(AContext);
  Outcome := ScopeOf(AContext).ListSystemLogs.Execute(Query);
  Result := TApiJsonResult.Create(200,
    TValue.From<TLogPage>(LogPageOf(Outcome, Query)));
end;

function TObservabilityController.Dashboard(AContext: IHttpContext): IResult;
var
  Outcome: TDashboardResult;
begin
  Outcome := ScopeOf(AContext).GetDashboard.Execute;
  Result := TApiJsonResult.Create(200,
    TValue.From<TDashboardResponse>(DashboardOf(Outcome)));
end;

initialization
  TObservabilityController.ClassName;

end.
