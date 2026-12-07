unit Blueprint.Domain.Preferences.Repository;

// Per-user interface preferences (theme mode and palette code).

interface

type
  TUserPreferences = record
    ThemeMode: string;
    Palette: string;
  end;

  IUserPreferencesRepository = interface
    ['{0E4EF0A4-2D1B-4C77-9A55-4D0C5F0B6A21}']
    function Get(const AUserId: string; out AValue: TUserPreferences): Boolean;
    procedure Save(const AUserId: string; const AValue: TUserPreferences);
  end;

implementation

end.
