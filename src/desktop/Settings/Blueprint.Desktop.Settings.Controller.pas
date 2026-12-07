unit Blueprint.Desktop.Settings.Controller;

// Appearance preferences of the signed-in user, persisted by the API through
// ISettingsGateway (testable without HTTP).

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Settings.Gateway;

type
  TSettingsController = class
  private
    FGateway: ISettingsGateway;
    FPreferences: TPreferences;
  public
    constructor Create(const AGateway: ISettingsGateway);
    function Load: TPreferences;
    function Save(const AThemeMode, APalette: string): TPreferences;
    property Preferences: TPreferences read FPreferences;
  end;

implementation

constructor TSettingsController.Create(const AGateway: ISettingsGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Settings gateway is required.');
  FGateway := AGateway;
  FPreferences.ThemeMode := 'light';
  FPreferences.Palette := 'sage-green';
end;

function TSettingsController.Load: TPreferences;
begin
  FPreferences := FGateway.Load;
  Result := FPreferences;
end;

function TSettingsController.Save(const AThemeMode, APalette: string): TPreferences;
var
  Value: TPreferences;
begin
  Value.ThemeMode := AThemeMode;
  Value.Palette := APalette;
  FPreferences := FGateway.Save(Value);
  Result := FPreferences;
end;

end.
