unit Blueprint.Api.Logs.Controller;

// Read-only technical log controller.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TLogsController = class
  public
    [HttpGet('/system-logs')]
    function List(AContext: IHttpContext): IResult;
  end;

implementation

uses
  Blueprint.Domain.Core.Paging,
  Blueprint.Application.Logs.Types,
  Blueprint.Application.Logs.ListSystemLogs,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.RequestContext,
  Blueprint.Api.Logs.Contracts,
  Blueprint.Api.Logs.Module;

function TLogsController.List(AContext: IHttpContext): IResult;
var
  Query: TPageQuery;
  UseCase: TListSystemLogs;
  Outcome: TLogListResult;
begin
  Query := PageFrom(AContext);
  UseCase := TLogsModule.ListSystemLogs(RequestOf(AContext));
  try
    Outcome := UseCase.Execute(Query);
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TLogPage>(LogPageOf(Outcome, Query)));
end;

initialization
  TLogsController.ClassName;

end.
