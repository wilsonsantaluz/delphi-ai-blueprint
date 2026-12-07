unit Blueprint.Application.Preferences.GetPreferences;

// Use case: load the authenticated user's preferences, falling back to the
// documented defaults when nothing is stored.

interface

uses
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions,
  Blueprint.Application.Preferences.Types,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Preferences.Repository;

type
  TGetPreferences = class
  private
    FPreferences: IUserPreferencesRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const APreferences: IUserPreferencesRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute: TPreferencesResult;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors;

constructor TGetPreferences.Create(
  const APreferences: IUserPreferencesRepository;
  const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
begin
  inherited Create;
  if (APreferences = nil) or (AUnitOfWork = nil) or (APolicy = nil) then
    raise EArgumentNilException.Create('Missing use-case dependency.');
  FPreferences := APreferences;
  FUnitOfWork := AUnitOfWork;
  FPolicy := APolicy;
end;

function TGetPreferences.Execute: TPreferencesResult;
var
  Value: TUserPreferences;
  UserId: string;
begin
  UserId := FPolicy.UserId;
  if UserId = '' then
    raise EAuthentication.Create('Authentication required.');
  Value.ThemeMode := 'light';
  Value.Palette := 'sage-green';
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      FPreferences.Get(UserId, Value);
    end);
  Result.ThemeMode := Value.ThemeMode;
  Result.Palette := Value.Palette;
end;

end.
