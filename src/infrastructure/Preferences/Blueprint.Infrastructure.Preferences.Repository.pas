unit Blueprint.Infrastructure.Preferences.Repository;

interface

uses
  Blueprint.Domain.Preferences.Repository,
  Blueprint.Infrastructure.Core.Repository;

type
  TUserPreferencesRepository = class(TSqlRepository, IUserPreferencesRepository)
  public
    function Get(const UserId: string; out Value: TUserPreferences): Boolean;
    procedure Save(const UserId: string; const Value: TUserPreferences);
  end;

implementation

uses
  FireDAC.Comp.Client,
  FireDAC.Stan.Param;

function TUserPreferencesRepository.Get(const UserId: string; out Value: TUserPreferences): Boolean;
var Q: TFDQuery;
begin
  Value.ThemeMode := 'light'; Value.Palette := 'sage-green';
  Q := Query('SELECT THEME_MODE, PALETTE FROM USER_PREFERENCES WHERE USER_ID = :id');
  try
    Q.ParamByName('id').AsString := UserId; Q.Open; Result := not Q.Eof;
    if Result then begin
      Value.ThemeMode := Q.FieldByName('THEME_MODE').AsString;
      Value.Palette := Q.FieldByName('PALETTE').AsString;
    end;
  finally Q.Free end;
end;
procedure TUserPreferencesRepository.Save(const UserId: string; const Value: TUserPreferences);
var Q: TFDQuery;
begin
  Q := Query('UPDATE OR INSERT INTO USER_PREFERENCES (USER_ID, THEME_MODE, PALETTE) VALUES (:id, :theme, :palette) MATCHING (USER_ID)');
  try
    Q.ParamByName('id').AsString := UserId;
    Q.ParamByName('theme').AsString := Value.ThemeMode;
    Q.ParamByName('palette').AsString := Value.Palette;
    Q.ExecSQL;
  finally Q.Free end;
end;

end.
