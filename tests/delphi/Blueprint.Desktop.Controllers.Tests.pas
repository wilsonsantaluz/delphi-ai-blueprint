unit Blueprint.Desktop.Controllers.Tests;

// Desktop controllers tested without HTTP or VCL: each controller receives a
// fake gateway that records calls and returns canned rows. Also covers the
// generic record mapping and the route-based navigation contract.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TCustomersControllerTests = class
  public
    [Test] procedure SaveNewInsertsTrimmedInput;
    [Test] procedure SaveExistingUpdatesWithTheEditedVersion;
    [Test] procedure ValidateRejectsMissingNameAndBadEmail;
  end;

  [TestFixture]
  TUsersControllerTests = class
  public
    [Test] procedure ListRendersRoleCodesFromLoadedRoles;
    [Test] procedure ValidateRequiresPasswordOnlyForNewUsers;
  end;

  [TestFixture]
  TRolesControllerTests = class
  public
    [Test] procedure ListJoinsPermissionsText;
    [Test] procedure ValidateRejectsUppercaseCode;
  end;

  [TestFixture]
  TOtherControllersTests = class
  public
    [Test] procedure DashboardActivityDefaultsToNewestFirst;
    [Test] procedure LoginDoesNotCallTheApiWithoutCredentials;
    [Test] procedure LoginTurnsApiErrorsIntoMessages;
  end;

  [TestFixture]
  TJsonRecordsTests = class
  public
    // RTTI for a record type and JSON number formatting are built on first
    // use and cached for the process; they must not count as test leaks.
    [SetupFixture] procedure WarmUpRtti;
    [Test] procedure RoundTripsSnakeCaseFieldsAndStringArrays;
    [Test] procedure MissingFieldsKeepDefaults;
  end;

  [TestFixture]
  TNavigationTests = class
  public
    [SetupFixture] procedure WarmUpShell;
    [Test] procedure EveryNavButtonOpensARegisteredRoute;
    [Test] procedure EveryRegisteredScreenHasANavButton;
    [Test] procedure RegistryRejectsDuplicateRoutes;
    [Test] procedure SidebarCollapsesAndExpands;
  end;

implementation

uses
  System.SysUtils, System.JSON,
  Blueprint.Desktop.Core.Errors,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Core.Records,
  Blueprint.Desktop.Core.Session,
  Blueprint.Desktop.Core.Modules,
  Blueprint.Desktop.Core.NavButton,
  Blueprint.Desktop.Modules,
  Blueprint.Desktop.Customers.Gateway,
  Blueprint.Desktop.Customers.Controller,
  Blueprint.Desktop.Customers.Frame,
  Blueprint.Desktop.Users.Gateway,
  Blueprint.Desktop.Users.Controller,
  Blueprint.Desktop.Roles.Gateway,
  Blueprint.Desktop.Roles.Controller,
  Blueprint.Desktop.Dashboard.Gateway,
  Blueprint.Desktop.Dashboard.Controller,
  Blueprint.Desktop.Shell.Session,
  Blueprint.Desktop.Shell.Login.Controller,
  Blueprint.Desktop.Shell.Main;

type
  TCustomersFake = class(TInterfacedObject, ICustomersGateway)
  public
    Calls: string;
    LastInput: TCustomerInput;
    LastId: string;
    LastVersion: Integer;
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TCustomerRow>;
    function Insert(const AInput: TCustomerInput): TCustomerRow;
    function Update(const AId: string; const AInput: TCustomerInput;
      const AVersion: Integer): TCustomerRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

  TUsersFake = class(TInterfacedObject, IUsersGateway)
  public
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TUserRow>;
    function RoleOptions: TArray<TRoleOption>;
    function Insert(const AInput: TUserInput): TUserRow;
    function Update(const AId: string; const AInput: TUserInput;
      const AVersion: Integer): TUserRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

  TRolesFake = class(TInterfacedObject, IRolesGateway)
  public
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TRoleRow>;
    function PermissionCatalog: TArray<string>;
    function Insert(const AInput: TRoleInput): TRoleRow;
    function Update(const AId: string; const AInput: TRoleInput;
      const AVersion: Integer): TRoleRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

  TDashboardFake = class(TInterfacedObject, IDashboardGateway)
  public
    LastSort: string;
    function Counts: TDashboardCounts;
    function Activity(const ARequest: TPageRequest; out ATotal: Integer): TArray<TActivityRow>;
  end;

  TSessionFake = class(TInterfacedObject, ISessionGateway)
  public
    SignInCalls: Integer;
    Fail: Boolean;
    function SignIn(const ALogin, APassword: string): TSessionInfo;
    procedure SignOut;
    function ServerUrl: string;
  end;

  TSample = record
    Id: string;
    DisplayName: string;
    Active: Boolean;
    Version: Integer;
    RoleIds: TArray<string>;
  end;

{ TCustomersFake }

function TCustomersFake.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TCustomerRow>;
begin
  Calls := Calls + 'list;';
  ATotal := 0;
  Result := nil;
end;

function TCustomersFake.Insert(const AInput: TCustomerInput): TCustomerRow;
begin
  Calls := Calls + 'insert;';
  LastInput := AInput;
  Result := Default(TCustomerRow);
end;

function TCustomersFake.Update(const AId: string; const AInput: TCustomerInput;
  const AVersion: Integer): TCustomerRow;
begin
  Calls := Calls + 'update;';
  LastId := AId;
  LastInput := AInput;
  LastVersion := AVersion;
  Result := Default(TCustomerRow);
end;

procedure TCustomersFake.Delete(const AId: string; const AVersion: Integer);
begin
  Calls := Calls + 'delete;';
end;

{ TUsersFake }

function TUsersFake.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TUserRow>;
begin
  SetLength(Result, 1);
  Result[0].Id := 'u1';
  Result[0].RoleIds := ['r2', 'r1'];
  ATotal := 1;
end;

function TUsersFake.RoleOptions: TArray<TRoleOption>;
begin
  SetLength(Result, 2);
  Result[0].Id := 'r1';
  Result[0].Code := 'admin';
  Result[1].Id := 'r2';
  Result[1].Code := 'sales';
end;

function TUsersFake.Insert(const AInput: TUserInput): TUserRow;
begin
  Result := Default(TUserRow);
end;

function TUsersFake.Update(const AId: string; const AInput: TUserInput;
  const AVersion: Integer): TUserRow;
begin
  Result := Default(TUserRow);
end;

procedure TUsersFake.Delete(const AId: string; const AVersion: Integer);
begin
end;

{ TRolesFake }

function TRolesFake.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TRoleRow>;
begin
  SetLength(Result, 1);
  Result[0].Code := 'sales';
  Result[0].Permissions := ['customers.read', 'customers.write'];
  ATotal := 1;
end;

function TRolesFake.PermissionCatalog: TArray<string>;
begin
  Result := ['customers.read'];
end;

function TRolesFake.Insert(const AInput: TRoleInput): TRoleRow;
begin
  Result := Default(TRoleRow);
end;

function TRolesFake.Update(const AId: string; const AInput: TRoleInput;
  const AVersion: Integer): TRoleRow;
begin
  Result := Default(TRoleRow);
end;

procedure TRolesFake.Delete(const AId: string; const AVersion: Integer);
begin
end;

{ TDashboardFake }

function TDashboardFake.Counts: TDashboardCounts;
begin
  Result := Default(TDashboardCounts);
end;

function TDashboardFake.Activity(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TActivityRow>;
begin
  LastSort := ARequest.Sort;
  ATotal := 0;
  Result := nil;
end;

{ TSessionFake }

function TSessionFake.SignIn(const ALogin, APassword: string): TSessionInfo;
begin
  Inc(SignInCalls);
  if Fail then
    raise EBlueprintApi.Create(401, 'invalid_credentials', 'Invalid login or password.', '');
  Result := Default(TSessionInfo);
  Result.DisplayName := ALogin;
end;

procedure TSessionFake.SignOut;
begin
end;

function TSessionFake.ServerUrl: string;
begin
  Result := 'http://fake';
end;

{ TCustomersControllerTests }

procedure TCustomersControllerTests.SaveNewInsertsTrimmedInput;
var
  Fake: TCustomersFake;
  Gateway: ICustomersGateway;
  Controller: TCustomersController;
begin
  Fake := TCustomersFake.Create;
  Gateway := Fake;
  Controller := TCustomersController.Create(Gateway);
  try
    Controller.BeginNew;
    Controller.Save('  Ada  ', ' ada@example.com ');
    Assert.AreEqual('insert;', Fake.Calls);
    Assert.AreEqual('Ada', Fake.LastInput.Name);
    Assert.AreEqual('ada@example.com', Fake.LastInput.Email);
  finally
    Controller.Free;
  end;
end;

procedure TCustomersControllerTests.SaveExistingUpdatesWithTheEditedVersion;
var
  Fake: TCustomersFake;
  Gateway: ICustomersGateway;
  Controller: TCustomersController;
  Row: TCustomerRow;
begin
  Fake := TCustomersFake.Create;
  Gateway := Fake;
  Controller := TCustomersController.Create(Gateway);
  try
    Row.Id := 'c1';
    Row.Name := 'Old';
    Row.Email := '';
    Row.Version := 7;
    Controller.BeginEdit(Row);
    Controller.Save('New', '');
    Assert.AreEqual('update;', Fake.Calls);
    Assert.AreEqual('c1', Fake.LastId);
    Assert.AreEqual(7, Fake.LastVersion);
    Controller.EndEdit;
    Assert.IsTrue(Controller.IsNew);
  finally
    Controller.Free;
  end;
end;

procedure TCustomersControllerTests.ValidateRejectsMissingNameAndBadEmail;
var
  Controller: TCustomersController;
  Error: string;
begin
  Controller := TCustomersController.Create(TCustomersFake.Create);
  try
    Assert.IsFalse(Controller.Validate(' ', '', Error));
    Assert.IsFalse(Controller.Validate('Ada', 'not-an-email', Error));
    Assert.IsTrue(Controller.Validate('Ada', '', Error));
  finally
    Controller.Free;
  end;
end;

{ TUsersControllerTests }

procedure TUsersControllerTests.ListRendersRoleCodesFromLoadedRoles;
var
  Controller: TUsersController;
  Rows: TArray<TUserRow>;
  Total: Integer;
begin
  Controller := TUsersController.Create(TUsersFake.Create);
  try
    Controller.LoadRoles;
    Rows := Controller.List(TPageRequest.Make('', '', 1, 20), Total);
    Assert.AreEqual(1, Length(Rows));
    Assert.AreEqual('sales, admin', Rows[0].RolesText);
  finally
    Controller.Free;
  end;
end;

procedure TUsersControllerTests.ValidateRequiresPasswordOnlyForNewUsers;
var
  Controller: TUsersController;
  Error: string;
begin
  Controller := TUsersController.Create(TUsersFake.Create);
  try
    Assert.IsFalse(Controller.Validate(True, 'ada', 'Ada', '', Error));
    Assert.IsTrue(Controller.Validate(False, 'ada', 'Ada', '', Error));
    Assert.IsTrue(Controller.Validate(True, 'ada', 'Ada', 'x', Error));
  finally
    Controller.Free;
  end;
end;

{ TRolesControllerTests }

procedure TRolesControllerTests.ListJoinsPermissionsText;
var
  Controller: TRolesController;
  Rows: TArray<TRoleRow>;
  Total: Integer;
begin
  Controller := TRolesController.Create(TRolesFake.Create);
  try
    Rows := Controller.List(TPageRequest.Make('', '', 1, 20), Total);
    Assert.AreEqual('customers.read, customers.write', Rows[0].PermissionsText);
  finally
    Controller.Free;
  end;
end;

procedure TRolesControllerTests.ValidateRejectsUppercaseCode;
var
  Controller: TRolesController;
  Error: string;
begin
  Controller := TRolesController.Create(TRolesFake.Create);
  try
    Assert.IsFalse(Controller.Validate('Sales', 'Sales', Error));
    Assert.IsTrue(Controller.Validate('sales.team', 'Sales', Error));
  finally
    Controller.Free;
  end;
end;

{ TOtherControllersTests }

procedure TOtherControllersTests.DashboardActivityDefaultsToNewestFirst;
var
  Fake: TDashboardFake;
  Gateway: IDashboardGateway;
  Controller: TDashboardController;
  Total: Integer;
begin
  Fake := TDashboardFake.Create;
  Gateway := Fake;
  Controller := TDashboardController.Create(Gateway);
  try
    Controller.Activity(TPageRequest.Make('', '', 1, 10), Total);
    Assert.AreEqual('-occurred_at', Fake.LastSort);
    Controller.Activity(TPageRequest.Make('', 'action', 1, 10), Total);
    Assert.AreEqual('action', Fake.LastSort);
  finally
    Controller.Free;
  end;
end;

procedure TOtherControllersTests.LoginDoesNotCallTheApiWithoutCredentials;
var
  Fake: TSessionFake;
  Gateway: ISessionGateway;
  Controller: TLoginController;
  Session: TSessionInfo;
  Error: string;
begin
  Fake := TSessionFake.Create;
  Gateway := Fake;
  Controller := TLoginController.Create(Gateway);
  try
    Assert.IsFalse(Controller.SignIn('', 'secret', Session, Error));
    Assert.IsFalse(Controller.SignIn('ada', '', Session, Error));
    Assert.AreEqual(0, Fake.SignInCalls);
    Assert.IsTrue(Controller.SignIn(' ada ', 'secret', Session, Error));
    Assert.AreEqual('ada', Session.DisplayName);
  finally
    Controller.Free;
  end;
end;

procedure TOtherControllersTests.LoginTurnsApiErrorsIntoMessages;
var
  Fake: TSessionFake;
  Gateway: ISessionGateway;
  Controller: TLoginController;
  Session: TSessionInfo;
  Error: string;
begin
  Fake := TSessionFake.Create;
  Fake.Fail := True;
  Gateway := Fake;
  Controller := TLoginController.Create(Gateway);
  try
    Assert.IsFalse(Controller.SignIn('ada', 'wrong', Session, Error));
    Assert.AreEqual('Invalid login or password.', Error);
  finally
    Controller.Free;
  end;
end;

{ TJsonRecordsTests }

procedure TJsonRecordsTests.WarmUpRtti;
begin
  RoundTripsSnakeCaseFieldsAndStringArrays;
  MissingFieldsKeepDefaults;
end;

procedure TJsonRecordsTests.RoundTripsSnakeCaseFieldsAndStringArrays;
var
  Value, Back: TSample;
  Json: TJSONObject;
begin
  Value.Id := 'x';
  Value.DisplayName := 'Ada';
  Value.Active := True;
  Value.Version := 3;
  Value.RoleIds := ['a', 'b'];
  Json := TJsonRecords.ToJson<TSample>(Value);
  try
    Assert.AreEqual('{"id":"x","display_name":"Ada","active":true,"version":3,"role_ids":["a","b"]}',
      Json.ToJSON);
    Back := TJsonRecords.FromJson<TSample>(Json);
  finally
    Json.Free;
  end;
  Assert.AreEqual('Ada', Back.DisplayName);
  Assert.IsTrue(Back.Active);
  Assert.AreEqual(3, Back.Version);
  Assert.AreEqual(2, Integer(Length(Back.RoleIds)));
  Assert.AreEqual('b', Back.RoleIds[1]);
end;

procedure TJsonRecordsTests.MissingFieldsKeepDefaults;
var
  Json: TJSONObject;
  Value: TSample;
begin
  Json := TJSONObject.ParseJSONValue('{"id":"x","extra":1}') as TJSONObject;
  try
    Value := TJsonRecords.FromJson<TSample>(Json);
  finally
    Json.Free;
  end;
  Assert.AreEqual('x', Value.Id);
  Assert.AreEqual('', Value.DisplayName);
  Assert.AreEqual(0, Value.Version);
  Assert.AreEqual(0, Integer(Length(Value.RoleIds)));
end;

{ TNavigationTests }

procedure CheckShell(const ACheck: TProc<TBlueprintMainForm, TModuleRegistry>);
var
  Modules: TModuleRegistry;
  Form: TBlueprintMainForm;
begin
  Modules := TModuleRegistry.Create;
  try
    RegisterModules(Modules);
    // Created from its DFM and never shown or configured.
    Form := TBlueprintMainForm.Create(nil);
    try
      ACheck(Form, Modules);
    finally
      Form.Free;
    end;
  finally
    Modules.Free;
  end;
end;

procedure TNavigationTests.WarmUpShell;
begin
  EveryNavButtonOpensARegisteredRoute;
  EveryRegisteredScreenHasANavButton;
  RegistryRejectsDuplicateRoutes;
end;

procedure TNavigationTests.EveryNavButtonOpensARegisteredRoute;
begin
  CheckShell(procedure(AForm: TBlueprintMainForm; AModules: TModuleRegistry)
    var
      Button: TBlueprintNavButton;
      Entry: TScreenEntry;
    begin
      Assert.IsTrue(Length(AForm.NavButtons) > 0, 'the shell DFM has no nav buttons');
      for Button in AForm.NavButtons do
        Assert.IsTrue(AModules.TryFind(Button.Route, Entry),
          Button.Name + ' has unregistered route "' + Button.Route + '"');
    end);
end;

procedure TNavigationTests.EveryRegisteredScreenHasANavButton;
begin
  CheckShell(procedure(AForm: TBlueprintMainForm; AModules: TModuleRegistry)
    var
      Entry: TScreenEntry;
      Button: TBlueprintNavButton;
      Found: Boolean;
    begin
      for Entry in AModules.Screens do
      begin
        Found := False;
        for Button in AForm.NavButtons do
          Found := Found or SameText(Button.Route, Entry.Descriptor.Route);
        Assert.IsTrue(Found, 'no nav button opens "' + Entry.Descriptor.Route + '"');
      end;
    end);
end;

procedure TNavigationTests.SidebarCollapsesAndExpands;
begin
  CheckShell(procedure(AForm: TBlueprintMainForm; AModules: TModuleRegistry)
    var
      Expanded: Integer;
    begin
      Expanded := AForm.Sidebar.Width;
      AForm.SetSidebarCollapsed(True);
      Assert.IsTrue(AForm.Sidebar.Width < Expanded);
      Assert.IsTrue(AForm.MenuDashboard.IconOnly);
      AForm.SetSidebarCollapsed(False);
      Assert.AreEqual(Expanded, AForm.Sidebar.Width);
      Assert.IsFalse(AForm.MenuDashboard.IconOnly);
    end);
end;

procedure TNavigationTests.RegistryRejectsDuplicateRoutes;
var
  Modules: TModuleRegistry;
begin
  Modules := TModuleRegistry.Create;
  try
    Modules.AddScreen(TCustomersFrame);
    Assert.WillRaise(
      procedure
      begin
        Modules.AddScreen(TCustomersFrame);
      end, EArgumentException);
  finally
    Modules.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TCustomersControllerTests);
  TDUnitX.RegisterTestFixture(TUsersControllerTests);
  TDUnitX.RegisterTestFixture(TRolesControllerTests);
  TDUnitX.RegisterTestFixture(TOtherControllersTests);
  TDUnitX.RegisterTestFixture(TJsonRecordsTests);
  TDUnitX.RegisterTestFixture(TNavigationTests);

end.
