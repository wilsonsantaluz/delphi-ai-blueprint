unit Blueprint.Desktop.Settings.Gateway;

// The Settings screen's view of the API: /v1/settings/preferences. It also
// serves as the shell's IThemeStore, registered by Blueprint.Desktop.Modules,
// so the shell applies the persisted theme without naming this feature.

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Modules;

type
  TPreferences = record
    ThemeMode: string;
    Palette: string;
  end;

  ISettingsGateway = interface
    ['{7F2B4D68-A13E-4C9F-B5D7-0E8A6C2F4B19}']
    function Load: TPreferences;
    function Save(const AValue: TPreferences): TPreferences;
  end;

  TSettingsGateway = class(TInterfacedObject, ISettingsGateway, IThemeStore)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function Load: TPreferences; overload;
    function Save(const AValue: TPreferences): TPreferences;
    // IThemeStore
    function Load(out AThemeMode, APalette: string): Boolean; overload;
  end;

implementation

const
  Path = '/v1/settings/preferences';

constructor TSettingsGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TSettingsGateway.Load: TPreferences;
begin
  Result := FConnection.GetRecord<TPreferences>(Path);
end;

function TSettingsGateway.Save(const AValue: TPreferences): TPreferences;
begin
  Result := FConnection.PutRecord<TPreferences, TPreferences>(Path, AValue, 0);
end;

function TSettingsGateway.Load(out AThemeMode, APalette: string): Boolean;
var
  Value: TPreferences;
begin
  Value := Load;
  AThemeMode := Value.ThemeMode;
  APalette := Value.Palette;
  Result := True;
end;

end.
