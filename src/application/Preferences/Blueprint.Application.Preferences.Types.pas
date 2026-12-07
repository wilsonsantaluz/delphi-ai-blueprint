unit Blueprint.Application.Preferences.Types;

// Transport-neutral input and result for the preferences use cases.

interface

type
  TPreferencesResult = record
    ThemeMode: string;
    Palette: string;
  end;

  TSavePreferencesInput = record
    ThemeMode: string;
    Palette: string;
  end;

implementation

end.
