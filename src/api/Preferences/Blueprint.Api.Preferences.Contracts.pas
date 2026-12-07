unit Blueprint.Api.Preferences.Contracts;

// Wire contracts of the Preferences endpoints. Field names are lowercase on purpose:
// Dext serializes public record fields with their exact identifier, so these
// records define the JSON document shape. No storage or domain behavior.

interface

uses
  Blueprint.Application.Preferences.Types;

type
  TPreferencesResponse = record
    theme_mode: string;
    palette: string;
  end;

function PreferencesOf(const AValue: TPreferencesResult): TPreferencesResponse;

implementation

function PreferencesOf(const AValue: TPreferencesResult): TPreferencesResponse;
begin
  Result.theme_mode := AValue.ThemeMode;
  Result.palette := AValue.Palette;
end;

end.
