unit Blueprint.Desktop.Core.Modules;

// Registry of the screens the shell can open, filled explicitly by the
// registration point (Blueprint.Desktop.Modules) at startup. The shell looks
// screens up by route and never names a concrete feature. There is no
// implicit registration (no initialization sections).

interface

uses
  System.SysUtils, System.Generics.Collections,
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Screens;

type
  // Loads the persisted theme of the signed-in user.
  IThemeStore = interface
    ['{4E0B9D61-7C2A-4F6B-9D1E-2A8C5B3F7E10}']
    function Load(out AThemeMode, APalette: string): Boolean;
  end;

  TThemeStoreFactory = reference to function(
    const AConnection: TApiConnection): IThemeStore;

  TScreenEntry = record
    Descriptor: TScreenDescriptor;
    FrameClass: TBlueprintFrameClass;
  end;

  TModuleRegistry = class
  private
    FScreens: TList<TScreenEntry>;
    FThemeStore: TThemeStoreFactory;
  public
    constructor Create;
    destructor Destroy; override;
    // Raises on an empty or duplicate route.
    procedure AddScreen(const AFrameClass: TBlueprintFrameClass);
    function TryFind(const ARoute: string; out AEntry: TScreenEntry): Boolean;
    // In registration order; the shell opens the first one the user may see.
    function Screens: TArray<TScreenEntry>;
    // Optional: the module that persists the theme provides the store.
    property ThemeStore: TThemeStoreFactory read FThemeStore write FThemeStore;
  end;

implementation

constructor TModuleRegistry.Create;
begin
  inherited Create;
  FScreens := TList<TScreenEntry>.Create;
end;

destructor TModuleRegistry.Destroy;
begin
  FScreens.Free;
  inherited;
end;

procedure TModuleRegistry.AddScreen(const AFrameClass: TBlueprintFrameClass);
var
  Entry, Existing: TScreenEntry;
begin
  if AFrameClass = nil then
    raise EArgumentNilException.Create('Screen class is required.');
  Entry.FrameClass := AFrameClass;
  Entry.Descriptor := AFrameClass.Descriptor;
  if Trim(Entry.Descriptor.Route) = '' then
    raise EArgumentException.CreateFmt('%s declares no route.', [AFrameClass.ClassName]);
  if TryFind(Entry.Descriptor.Route, Existing) then
    raise EArgumentException.CreateFmt('Route "%s" is already registered by %s.',
      [Entry.Descriptor.Route, Existing.FrameClass.ClassName]);
  FScreens.Add(Entry);
end;

function TModuleRegistry.TryFind(const ARoute: string;
  out AEntry: TScreenEntry): Boolean;
var
  Entry: TScreenEntry;
begin
  for Entry in FScreens do
    if SameText(Entry.Descriptor.Route, ARoute) then
    begin
      AEntry := Entry;
      Exit(True);
    end;
  AEntry := Default(TScreenEntry);
  Result := False;
end;

function TModuleRegistry.Screens: TArray<TScreenEntry>;
begin
  Result := FScreens.ToArray;
end;

end.
