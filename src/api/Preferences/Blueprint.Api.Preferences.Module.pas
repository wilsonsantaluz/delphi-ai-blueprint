unit Blueprint.Api.Preferences.Module;

// Composition of the Preferences use cases from the request context
// (registration point: may name infrastructure). The caller frees the
// returned use case.

interface

uses
  Blueprint.Api.Core.RequestContext,
  Blueprint.Application.Preferences.GetPreferences,
  Blueprint.Application.Preferences.SavePreferences;

type
  TPreferencesModule = class sealed
  public
    class function GetPreferences(const ARequest: TApiRequestContext): TGetPreferences; static;
    class function SavePreferences(const ARequest: TApiRequestContext): TSavePreferences; static;
  end;

implementation

uses
  Blueprint.Domain.Preferences.Repository,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Preferences.Repository;

class function TPreferencesModule.GetPreferences(
  const ARequest: TApiRequestContext): TGetPreferences;
var
  Data: TRequestPersistence;
  Preferences: IUserPreferencesRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Preferences := TUserPreferencesRepository.Create(Data);
  Result := TGetPreferences.Create(Preferences, Data, ARequest.Policy);
end;

class function TPreferencesModule.SavePreferences(
  const ARequest: TApiRequestContext): TSavePreferences;
var
  Data: TRequestPersistence;
  Preferences: IUserPreferencesRepository;
begin
  Data := RequestPersistenceOf(ARequest.Persistence);
  Preferences := TUserPreferencesRepository.Create(Data);
  Result := TSavePreferences.Create(Preferences, Data, ARequest.Policy);
end;

end.
