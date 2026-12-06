unit Blueprint.Desktop.Settings.Controller;

// Per-user appearance preferences. Also used by the shell at sign-in time.

interface

uses
  System.SysUtils,
  Blueprint.Desktop.Api;

type
  TSettingsController = class
  private
    FApi: TBlueprintApiClient;
    FPreferences: TPreferences;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function Load: TPreferences;
    function Save(const AThemeMode, APalette: string): TPreferences;
    property Preferences: TPreferences read FPreferences;
  end;

implementation

constructor TSettingsController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
  FPreferences.ThemeMode := 'light';
  FPreferences.Palette := 'sage-green';
end;

function TSettingsController.Load: TPreferences;
begin
  FPreferences := FApi.GetPreferences;
  Result := FPreferences;
end;

function TSettingsController.Save(const AThemeMode,
  APalette: string): TPreferences;
begin
  FPreferences := FApi.SavePreferences(AThemeMode, APalette);
  Result := FPreferences;
end;

end.
