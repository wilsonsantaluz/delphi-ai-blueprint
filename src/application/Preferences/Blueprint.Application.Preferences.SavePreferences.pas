unit Blueprint.Application.Preferences.SavePreferences;

// Use case: persist the authenticated user's preferences after validating the
// supported theme modes and palettes.

interface

uses
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Core.Transactions,
  Blueprint.Application.Preferences.Types,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Preferences.Repository;

type
  TSavePreferences = class
  private
    FPreferences: IUserPreferencesRepository;
    FUnitOfWork: IUnitOfWork;
    FPolicy: IIdentityPolicy;
  public
    constructor Create(const APreferences: IUserPreferencesRepository;
      const AUnitOfWork: IUnitOfWork; const APolicy: IIdentityPolicy);
    function Execute(const AInput: TSavePreferencesInput): TPreferencesResult;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors;

constructor TSavePreferences.Create(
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

function TSavePreferences.Execute(
  const AInput: TSavePreferencesInput): TPreferencesResult;
var
  Value: TUserPreferences;
  UserId: string;
begin
  UserId := FPolicy.UserId;
  if UserId = '' then
    raise EAuthentication.Create('Authentication required.');
  if (AInput.ThemeMode <> 'light') and (AInput.ThemeMode <> 'dark') then
    raise EDomainValidation.Create('Theme mode must be light or dark.');
  if (AInput.Palette <> 'sage-green') and (AInput.Palette <> 'rhema-teal') and
     (AInput.Palette <> 'ocean-blue') and (AInput.Palette <> 'graphite') and
     (AInput.Palette <> 'burgundy') then
    raise EDomainValidation.Create('Unsupported palette.');
  Value.ThemeMode := AInput.ThemeMode;
  Value.Palette := AInput.Palette;
  RunInTransaction(FUnitOfWork,
    procedure
    begin
      FPreferences.Save(UserId, Value);
    end);
  Result.ThemeMode := Value.ThemeMode;
  Result.Palette := Value.Palette;
end;

end.
