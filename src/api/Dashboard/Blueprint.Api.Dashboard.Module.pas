unit Blueprint.Api.Dashboard.Module;

// Composition of the Dashboard use case from the request context
// (registration point: may name infrastructure). The caller frees the
// returned use case.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Dashboard.GetDashboard;

type
  TDashboardModule = class sealed
  public
    class function GetDashboard(const ARequest: TApiRequestContext): TGetDashboard; static;
  end;

implementation

uses
  Blueprint.Domain.Dashboard.Counts,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Dashboard.Queries;

class function TDashboardModule.GetDashboard(
  const ARequest: TApiRequestContext): TGetDashboard;
var
  Data: TRequestPersistence;
  Counts: IDashboardQueries;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Counts := TDashboardQueries.Create(Data);
  Result := TGetDashboard.Create(Counts, Data, ARequest.Policy);
end;

end.
