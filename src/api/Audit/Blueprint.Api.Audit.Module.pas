unit Blueprint.Api.Audit.Module;

// Composition of the Audit use cases from the request context (registration
// point: may name infrastructure). The caller frees the returned use case.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Audit.ListAuditEvents;

type
  TAuditModule = class sealed
  public
    class function ListAuditEvents(const ARequest: TApiRequestContext): TListAuditEvents; static;
  end;

implementation

uses
  Blueprint.Domain.Audit.Events,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Audit.Queries;

class function TAuditModule.ListAuditEvents(
  const ARequest: TApiRequestContext): TListAuditEvents;
var
  Data: TRequestPersistence;
  Events: IAuditEventQueries;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Events := TAuditEventQueries.Create(Data);
  Result := TListAuditEvents.Create(Events, Data, ARequest.Policy);
end;

end.
