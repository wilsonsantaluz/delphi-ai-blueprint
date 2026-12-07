unit Blueprint.Api.Dashboard.Controller;

// Read-only dashboard counters controller.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TDashboardController = class
  public
    [HttpGet('/dashboard')]
    function Get(AContext: IHttpContext): IResult;
  end;

implementation

uses
  Blueprint.Application.Dashboard.Types,
  Blueprint.Application.Dashboard.GetDashboard,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.RequestContext,
  Blueprint.Api.Dashboard.Contracts,
  Blueprint.Api.Dashboard.Module;

function TDashboardController.Get(AContext: IHttpContext): IResult;
var
  UseCase: TGetDashboard;
  Outcome: TDashboardResult;
begin
  UseCase := TDashboardModule.GetDashboard(RequestOf(AContext));
  try
    Outcome := UseCase.Execute;
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TDashboardResponse>(DashboardOf(Outcome)));
end;

initialization
  TDashboardController.ClassName;

end.
