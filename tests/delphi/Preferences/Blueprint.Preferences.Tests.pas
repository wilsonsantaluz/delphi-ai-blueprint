unit Blueprint.Preferences.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Preferences.Types,
  Blueprint.Application.Preferences.GetPreferences,
  Blueprint.Application.Preferences.SavePreferences,
  Blueprint.Domain.Core.Errors,
  Blueprint.Tests.Fakes;

type
  [TestFixture]
  TPreferencesTests = class
  private
    FWorld: TFakeWorld;
    FPreferences: TPreferencesFake;
    FWork: TWorkFake;
    FPolicy: IIdentityPolicy;
    FGetPreferences: TGetPreferences;
    FSavePreferences: TSavePreferences;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure PreferencesRequireActorAndValidate;
    [Test] procedure PreferencesRoundTrip;
  end;

implementation

function SavePreferencesInput(const AThemeMode, APalette: string): TSavePreferencesInput;
begin
  Result.ThemeMode := AThemeMode;
  Result.Palette := APalette;
end;

procedure TPreferencesTests.Setup;
begin
  FWorld := TFakeWorld.Create;
  FPreferences := FWorld.Preferences;
  FWork := FWorld.Work;
  FPolicy := AdminPolicy;
  FGetPreferences := TGetPreferences.Create(FPreferences, FWork, FPolicy);
  FSavePreferences := TSavePreferences.Create(FPreferences, FWork, FPolicy);
end;

procedure TPreferencesTests.TearDown;
begin
  FSavePreferences.Free;
  FGetPreferences.Free;
  FPolicy := nil;
  FWorld.Free;
end;

procedure TPreferencesTests.PreferencesRequireActorAndValidate;
var Anonymous: IIdentityPolicy; Load: TGetPreferences; Save: TSavePreferences;
begin
  Anonymous := Policy(AnonymousIdentity);
  Load := TGetPreferences.Create(FPreferences, FWork, Anonymous);
  Save := TSavePreferences.Create(FPreferences, FWork, Anonymous);
  try
    Assert.WillRaise(procedure begin
      Save.Execute(SavePreferencesInput('dark', 'graphite')) end, EAuthentication);
    Assert.WillRaise(procedure begin Load.Execute end, EAuthentication);
  finally Save.Free; Load.Free end;
  Assert.WillRaise(procedure begin
    FSavePreferences.Execute(SavePreferencesInput('neon', 'sage-green')) end,
    EDomainValidation);
  Assert.WillRaise(procedure begin
    FSavePreferences.Execute(SavePreferencesInput('dark', 'unknown')) end,
    EDomainValidation);
end;

procedure TPreferencesTests.PreferencesRoundTrip;
var Value, Loaded: TPreferencesResult;
begin
  Value := FGetPreferences.Execute;
  Assert.AreEqual('light', Value.ThemeMode);
  Assert.AreEqual('sage-green', Value.Palette);
  FSavePreferences.Execute(SavePreferencesInput('dark', 'burgundy'));
  Loaded := FGetPreferences.Execute;
  Assert.AreEqual('dark', Loaded.ThemeMode);
  Assert.AreEqual('burgundy', Loaded.Palette);
end;

initialization
  TDUnitX.RegisterTestFixture(TPreferencesTests);
end.
