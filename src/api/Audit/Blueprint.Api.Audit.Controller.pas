unit Blueprint.Api.Audit.Controller;

// Read-only audit trail controller.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TAuditController = class
  public
    [HttpGet('/audit-logs')]
    function List(AContext: IHttpContext): IResult;
  end;

implementation

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Application.Audit.Types,
  Blueprint.Application.Audit.ListAuditEvents,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.RequestContext,
  Blueprint.Api.Audit.Contracts,
  Blueprint.Api.Audit.Module;

function TAuditController.List(AContext: IHttpContext): IResult;
var
  Query: TPageQuery;
  UseCase: TListAuditEvents;
  Outcome: TAuditListResult;
begin
  Query := PageFrom(AContext);
  UseCase := TAuditModule.ListAuditEvents(RequestOf(AContext));
  try
    Outcome := UseCase.Execute(Query);
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TEventPage>(EventPageOf(Outcome, Query)));
end;

initialization
  TAuditController.ClassName;

end.
