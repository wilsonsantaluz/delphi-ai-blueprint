unit Blueprint.Api.Controllers.Preferences;

// Preferences REST controller for the authenticated user.

interface

uses
  System.Rtti,
  Dext.Web.Interfaces,
  Dext.Web.Routing.Attributes;

type
  [ApiController('/v1')]
  TPreferencesController = class
  public
    [HttpGet('/settings/preferences')]
    function Get(AContext: IHttpContext): IResult;
    [HttpPut('/settings/preferences')]
    function Save(AContext: IHttpContext): IResult;
  end;

implementation

uses
  System.JSON,
  Blueprint.Application.Preferences.Types,
  Blueprint.Api.Contracts,
  Blueprint.Api.Transport,
  Blueprint.Api.Scope;

function TPreferencesController.Get(AContext: IHttpContext): IResult;
var
  Outcome: TPreferencesResult;
begin
  Outcome := ScopeOf(AContext).GetPreferences.Execute;
  Result := TApiJsonResult.Create(200,
    TValue.From<TPreferencesResponse>(PreferencesOf(Outcome)));
end;

function TPreferencesController.Save(AContext: IHttpContext): IResult;
var
  Body: TJSONObject;
  Input: TSavePreferencesInput;
  Outcome: TPreferencesResult;
begin
  Body := ParseBody(AContext);
  try
    Input.ThemeMode := FieldText(Body, 'theme_mode');
    Input.Palette := FieldText(Body, 'palette');
    Outcome := ScopeOf(AContext).SavePreferences.Execute(Input);
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TPreferencesResponse>(PreferencesOf(Outcome)));
end;

initialization
  TPreferencesController.ClassName;

end.
