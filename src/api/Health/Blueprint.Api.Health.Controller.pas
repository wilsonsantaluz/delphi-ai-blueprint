unit Blueprint.Api.Controllers.Health;

// Health probe controller. Kept in its own unit so the composition root can
// link controllers explicitly and the RTTI scanner never loses them.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('')]
  THealthController = class
  public
    [HttpGet('/health')]
    function Health(AContext: IHttpContext): IResult;
  end;

implementation

uses
  Blueprint.Api.Contracts,
  Blueprint.Api.Transport;

function THealthController.Health(AContext: IHttpContext): IResult;
var
  Body: THealthResponse;
begin
  Body.status := 'ok';
  Result := TApiJsonResult.Create(200, TValue.From<THealthResponse>(Body));
end;

initialization
  THealthController.ClassName;

end.
