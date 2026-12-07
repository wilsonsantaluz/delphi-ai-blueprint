unit Blueprint.Desktop.Modules;

// Registration point of the desktop: the one unit (besides the .dpr) that
// names every feature. Adding a screen adds one AddScreen line here, its
// TBlueprintNavButton in the shell's DFM, and its units in the project.
// Registration is explicit and runs once, from the composition root.

interface

uses
  Blueprint.Desktop.Core.Modules;

procedure RegisterModules(const AModules: TModuleRegistry);

implementation

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Dashboard.View,
  Blueprint.Desktop.Customers.Frame,
  Blueprint.Desktop.Users.Frame,
  Blueprint.Desktop.Roles.Frame,
  Blueprint.Desktop.Audit.List,
  Blueprint.Desktop.Logs.List,
  Blueprint.Desktop.Settings.View,
  Blueprint.Desktop.Settings.Gateway;

function CreateThemeStore(const AConnection: TApiConnection): IThemeStore;
begin
  Result := TSettingsGateway.Create(AConnection);
end;

procedure RegisterModules(const AModules: TModuleRegistry);
begin
  // Order matters: after sign-in the shell opens the first screen the user may see.
  AModules.AddScreen(TDashboardView);
  AModules.AddScreen(TCustomersFrame);
  AModules.AddScreen(TUsersFrame);
  AModules.AddScreen(TRolesFrame);
  AModules.AddScreen(TAuditList);
  AModules.AddScreen(TLogsList);
  AModules.AddScreen(TSettingsView);
  AModules.ThemeStore := CreateThemeStore;
end;

end.
