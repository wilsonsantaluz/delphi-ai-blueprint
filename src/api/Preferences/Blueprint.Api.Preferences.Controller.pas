unit Blueprint.Api.Preferences.Controller;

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
  Blueprint.Application.Preferences.GetPreferences,
  Blueprint.Application.Preferences.SavePreferences,
  Blueprint.Api.Core.Transport,
  Blueprint.Api.Core.RequestContext,
  Blueprint.Api.Preferences.Contracts,
  Blueprint.Api.Preferences.Module;

function TPreferencesController.Get(AContext: IHttpContext): IResult;
var
  UseCase: TGetPreferences;
  Outcome: TPreferencesResult;
begin
  UseCase := TPreferencesModule.GetPreferences(RequestOf(AContext));
  try
    Outcome := UseCase.Execute;
  finally
    UseCase.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TPreferencesResponse>(PreferencesOf(Outcome)));
end;

function TPreferencesController.Save(AContext: IHttpContext): IResult;
var
  UseCase: TSavePreferences;
  Body: TJSONObject;
  Input: TSavePreferencesInput;
  Outcome: TPreferencesResult;
begin
  Body := ParseBody(AContext);
  try
    Input.ThemeMode := FieldText(Body, 'theme_mode');
    Input.Palette := FieldText(Body, 'palette');
    UseCase := TPreferencesModule.SavePreferences(RequestOf(AContext));
    try
      Outcome := UseCase.Execute(Input);
    finally
      UseCase.Free;
    end;
  finally
    Body.Free;
  end;
  Result := TApiJsonResult.Create(200,
    TValue.From<TPreferencesResponse>(PreferencesOf(Outcome)));
end;

initialization
  TPreferencesController.ClassName;

end.
