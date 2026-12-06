unit Blueprint.Desktop.Api;

// Presentation-side HTTP client for the Horse API. The desktop never opens a
// database connection: every read and write goes through this contract.
// It depends only on the RTL (System.Net.HttpClient), not on Rhema or VCL.

interface

uses
  System.SysUtils, System.Classes, System.JSON, System.Net.HttpClient,
  System.Net.URLClient;

type
  EBlueprintApi = class(Exception)
  private
    FStatus: Integer;
    FCode: string;
    FRequestId: string;
  public
    constructor Create(const AStatus: Integer; const ACode, AMessage,
      ARequestId: string);
    property Status: Integer read FStatus;
    property Code: string read FCode;
    property RequestId: string read FRequestId;
  end;

  TCustomerRow = record
    Id: string;
    Name: string;
    Email: string;
    Version: Integer;
  end;

  TAccountRow = record
    Id: string;
    Login: string;
    DisplayName: string;
    Active: Boolean;
    Version: Integer;
    RoleIds: TArray<string>;
  end;

  TRoleRow = record
    Id: string;
    Code: string;
    DisplayName: string;
    Version: Integer;
    Permissions: TArray<string>;
  end;

  TEventRow = record
    Id: string;
    ActorId: string;
    Action: string;
    EntityType: string;
    EntityId: string;
    CorrelationId: string;
    OccurredAt: string;
  end;

  TLogRow = record
    Id: string;
    Level: string;
    EventName: string;
    MessageText: string;
    CorrelationId: string;
    OccurredAt: string;
  end;

  TDashboardStats = record
    Customers: Integer;
    Users: Integer;
    Roles: Integer;
    AuditEvents: Integer;
  end;

  TSessionInfo = record
    Token: string;
    UserId: string;
    DisplayName: string;
    ExpiresAt: string;
    Permissions: TArray<string>;
  end;

  TPreferences = record
    ThemeMode: string;
    Palette: string;
  end;

  TBlueprintApiClient = class
  private
    FBaseUrl: string;
    FToken: string;
    FResponseBody: string;
    FHttp: THTTPClient;
    function Headers(const AJson: Boolean; const AVersion: Integer): TNetHeaders;
    function Url(const APath: string): string;
    function Perform(const AMethod, APath, ABody: string; const AIfMatch: Integer;
      const AAuthenticated: Boolean): IHTTPResponse;
    function Expect(const AResponse: IHTTPResponse; const AAllowed: array of Integer): string;
    procedure RaiseApiError(const AResponse: IHTTPResponse; const ABody: string);
    function PageQuery(const APath, ASearch, ASort: string;
      const APage, APageSize: Integer): string;
    function GetItems(const APath, ASearch, ASort: string;
      const APage, APageSize: Integer; out ATotal: Integer): TJSONArray;
    function PostJson(const APath: string; const ABody: TJSONObject): TJSONObject;
    function PutJson(const APath: string; const ABody: TJSONObject;
      const AVersion: Integer): TJSONObject;
    procedure DeleteResource(const APath: string; const AVersion: Integer);
    function ListAccounts(const APath, ASearch, ASort: string;
      const APage, APageSize: Integer; out ATotal: Integer): TArray<TAccountRow>;
  public
    constructor Create(const ABaseUrl: string);
    destructor Destroy; override;
    property BaseUrl: string read FBaseUrl;
    property Token: string read FToken;
    function Login(const ALogin, APassword: string): TSessionInfo;
    procedure Logout;
    function Permissions: TArray<string>;
    function Dashboard: TDashboardStats;
    function GetPreferences: TPreferences;
    function SavePreferences(const AThemeMode, APalette: string): TPreferences;
    function GetCustomer(const AId: string): TCustomerRow;
    function ListCustomers(const ASearch, ASort: string;
      const APage, APageSize: Integer; out ATotal: Integer): TArray<TCustomerRow>;
    function CreateCustomer(const AName, AEmail: string): TCustomerRow;
    function UpdateCustomer(const AId, AName, AEmail: string;
      const AVersion: Integer): TCustomerRow;
    procedure DeleteCustomer(const AId: string; const AVersion: Integer);
    function ListUsers(const ASearch, ASort: string;
      const APage, APageSize: Integer; out ATotal: Integer): TArray<TAccountRow>;
    function CreateUser(const ALogin, ADisplayName, APassword: string;
      const AActive: Boolean; const ARoleIds: TArray<string>): TAccountRow;
    function UpdateUser(const AId, ALogin, ADisplayName, APassword: string;
      const AActive: Boolean; const ARoleIds: TArray<string>;
      const AVersion: Integer): TAccountRow;
    procedure DeleteUser(const AId: string; const AVersion: Integer);
    function ListRoles(const ASearch, ASort: string;
      const APage, APageSize: Integer; out ATotal: Integer): TArray<TRoleRow>;
    function CreateRole(const ACode, ADisplayName: string;
      const APermissions: TArray<string>): TRoleRow;
    function UpdateRole(const AId, ACode, ADisplayName: string;
      const APermissions: TArray<string>; const AVersion: Integer): TRoleRow;
    procedure DeleteRole(const AId: string; const AVersion: Integer);
    function ListAudit(const ASearch, ASort: string;
      const APage, APageSize: Integer; out ATotal: Integer): TArray<TEventRow>;
    function ListLogs(const ASearch, ASort: string;
      const APage, APageSize: Integer; out ATotal: Integer): TArray<TLogRow>;
  end;

function ResolveApiBaseUrl: string;

implementation

uses
  System.Generics.Collections, System.NetEncoding;

function JsonText(const Obj: TJSONObject; const Name: string): string;
var Value: TJSONValue;
begin
  Result := '';
  if Obj = nil then Exit;
  Value := Obj.GetValue(Name);
  if (Value = nil) or (Value is TJSONNull) then Exit;
  Result := Value.Value;
end;

function JsonInt(const Obj: TJSONObject; const Name: string;
  const Default: Integer): Integer;
var Value: TJSONValue;
begin
  Result := Default;
  if Obj = nil then Exit;
  Value := Obj.GetValue(Name);
  if Value is TJSONNumber then Result := TJSONNumber(Value).AsInt
  else if (Value <> nil) and not (Value is TJSONNull) then
    Result := StrToIntDef(Value.Value, Default);
end;

function JsonBool(const Obj: TJSONObject; const Name: string;
  const Default: Boolean): Boolean;
var Value: TJSONValue; Text: string;
begin
  Result := Default;
  if Obj = nil then Exit;
  Value := Obj.GetValue(Name);
  if Value is TJSONBool then Exit(TJSONBool(Value).AsBoolean);
  Text := LowerCase(JsonText(Obj, Name));
  if Text = '' then Exit;
  Result := (Text = 'true') or (Text = '1');
end;

function JsonArrayText(const Obj: TJSONObject; const Name: string): TArray<string>;
var Value: TJSONValue; Items: TJSONArray; List: TList<string>; I: Integer;
begin
  List := TList<string>.Create;
  try
    if Obj <> nil then
    begin
      Value := Obj.GetValue(Name);
      if Value is TJSONArray then
      begin
        Items := TJSONArray(Value);
        for I := 0 to Items.Count - 1 do List.Add(Items.Items[I].Value);
      end;
    end;
    Result := List.ToArray;
  finally
    List.Free;
  end;
end;

function ArrayJson(const Values: TArray<string>): TJSONArray;
var Value: string;
begin
  Result := TJSONArray.Create;
  for Value in Values do Result.Add(Value);
end;

function ParseObject(const Text: string): TJSONObject;
var Value: TJSONValue;
begin
  Result := nil;
  if Trim(Text) = '' then Exit;
  Value := TJSONObject.ParseJSONValue(Text);
  if Value is TJSONObject then Exit(TJSONObject(Value));
  Value.Free;
  raise EBlueprintApi.Create(0, 'invalid_response',
    'The API returned a response that is not a JSON object.', '');
end;

function ResolveApiBaseUrl: string;
begin
  Result := Trim(GetEnvironmentVariable('BLUEPRINT_API_URL'));
  if Result = '' then Result := 'http://127.0.0.1:8080';
  while (Result <> '') and (Result[Length(Result)] = '/') do
    Delete(Result, Length(Result), 1);
end;

{ EBlueprintApi }

constructor EBlueprintApi.Create(const AStatus: Integer; const ACode, AMessage,
  ARequestId: string);
begin
  inherited Create(AMessage);
  FStatus := AStatus;
  FCode := ACode;
  FRequestId := ARequestId;
end;

{ TBlueprintApiClient }

constructor TBlueprintApiClient.Create(const ABaseUrl: string);
begin
  inherited Create;
  FBaseUrl := ABaseUrl;
  while (FBaseUrl <> '') and (FBaseUrl[Length(FBaseUrl)] = '/') do
    Delete(FBaseUrl, Length(FBaseUrl), 1);
  FHttp := THTTPClient.Create;
  FHttp.ConnectionTimeout := 10000;
  FHttp.ResponseTimeout := 30000;
  FHttp.UserAgent := 'Delphi-AI-Blueprint-Desktop/1.0';
end;

destructor TBlueprintApiClient.Destroy;
begin
  FHttp.Free;
  inherited;
end;

function TBlueprintApiClient.Url(const APath: string): string;
begin
  Result := FBaseUrl + APath;
end;

function TBlueprintApiClient.Headers(const AJson: Boolean;
  const AVersion: Integer): TNetHeaders;
begin
  Result := nil;
  if AJson then
    Result := Result + [TNameValuePair.Create('Content-Type',
      'application/json; charset=utf-8')];
  Result := Result + [TNameValuePair.Create('Accept', 'application/json')];
  if FToken <> '' then
    Result := Result + [TNameValuePair.Create('Authorization', 'Bearer ' + FToken)];
  if AVersion > 0 then
    Result := Result + [TNameValuePair.Create('If-Match', '"' + IntToStr(AVersion) + '"')];
end;

function TBlueprintApiClient.Perform(const AMethod, APath, ABody: string;
  const AIfMatch: Integer; const AAuthenticated: Boolean): IHTTPResponse;
var
  Request, Reply: TStringStream;
  HeadersForCall: TNetHeaders;
begin
  Request := nil;
  Reply := TStringStream.Create('', TEncoding.UTF8);
  try
    if ABody <> '' then
      Request := TStringStream.Create(ABody, TEncoding.UTF8);
    HeadersForCall := Headers(ABody <> '', AIfMatch);
    if not AAuthenticated then
      // Login is anonymous; a bearer token is only used after a session exists.
      HeadersForCall := [TNameValuePair.Create('Content-Type',
        'application/json; charset=utf-8'),
        TNameValuePair.Create('Accept', 'application/json')];
    if SameText(AMethod, 'GET') then
      Result := FHttp.Get(Url(APath), Reply, HeadersForCall)
    else if SameText(AMethod, 'POST') then
      Result := FHttp.Post(Url(APath), Request, Reply, HeadersForCall)
    else if SameText(AMethod, 'PUT') then
      Result := FHttp.Put(Url(APath), Request, Reply, HeadersForCall)
    else if SameText(AMethod, 'DELETE') then
      Result := FHttp.Delete(Url(APath), Request, Reply, HeadersForCall)
    else
      raise EBlueprintApi.Create(0, 'unsupported_method', 'Unsupported HTTP method: ' + AMethod, '');
    // The response stream is owned here, so materialise the body now; Expect
    // reads this field after Perform has released Reply.
    FResponseBody := Result.ContentAsString(TEncoding.UTF8);
  finally
    Request.Free;
    Reply.Free;
  end;
end;

procedure TBlueprintApiClient.RaiseApiError(const AResponse: IHTTPResponse;
  const ABody: string);
var Root, Error: TJSONObject; Code, MessageText, RequestId: string;
begin
  Code := 'http_error';
  MessageText := 'The API request failed with HTTP ' + IntToStr(AResponse.StatusCode) + '.';
  RequestId := '';
  Root := ParseObject(ABody);
  try
    if Root <> nil then
    begin
      RequestId := JsonText(Root, 'request_id');
      if Root.GetValue('error') is TJSONObject then
      begin
        Error := TJSONObject(Root.GetValue('error'));
        Code := JsonText(Error, 'code');
        MessageText := JsonText(Error, 'message');
      end;
    end;
  finally
    Root.Free;
  end;
  if RequestId <> '' then
    MessageText := MessageText + sLineBreak + 'Request id: ' + RequestId;
  raise EBlueprintApi.Create(AResponse.StatusCode, Code, MessageText, RequestId);
end;

function TBlueprintApiClient.Expect(const AResponse: IHTTPResponse;
  const AAllowed: array of Integer): string;
var Allowed: Integer;
begin
  for Allowed in AAllowed do
    if AResponse.StatusCode = Allowed then
    begin
      Result := FResponseBody;
      Exit;
    end;
  RaiseApiError(AResponse, FResponseBody);
  Result := '';
end;

function TBlueprintApiClient.Login(const ALogin, APassword: string): TSessionInfo;
var Body: TJSONObject; Root: TJSONObject; User: TJSONObject; Text: string;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('login', ALogin);
    Body.AddPair('password', APassword);
    Text := Expect(Perform('POST', '/v1/auth/login', Body.ToJSON, 0, False), [200]);
  finally
    Body.Free;
  end;
  Root := ParseObject(Text);
  try
    Result.Token := JsonText(Root, 'token');
    Result.ExpiresAt := JsonText(Root, 'expires_at');
    if not (Root.GetValue('user') is TJSONObject) then
      raise EBlueprintApi.Create(0, 'invalid_response',
        'Login response has no user object.', '');
    User := TJSONObject(Root.GetValue('user'));
    Result.UserId := JsonText(User, 'id');
    Result.DisplayName := JsonText(User, 'display_name');
    Result.Permissions := JsonArrayText(User, 'permissions');
  finally
    Root.Free;
  end;
  FToken := Result.Token;
end;

procedure TBlueprintApiClient.Logout;
begin
  if FToken = '' then Exit;
  try
    Expect(Perform('POST', '/v1/auth/logout', '', 0, True), [204]);
  finally
    FToken := '';
  end;
end;

function TBlueprintApiClient.Permissions: TArray<string>;
var Root: TJSONObject; Text: string;
begin
  Text := Expect(Perform('GET', '/v1/permissions', '', 0, True), [200]);
  Root := ParseObject(Text);
  try
    Result := JsonArrayText(Root, 'permissions');
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.Dashboard: TDashboardStats;
var Root: TJSONObject; Text: string;
begin
  Text := Expect(Perform('GET', '/v1/dashboard', '', 0, True), [200]);
  Root := ParseObject(Text);
  try
    Result.Customers := JsonInt(Root, 'customers', 0);
    Result.Users := JsonInt(Root, 'users', 0);
    Result.Roles := JsonInt(Root, 'roles', 0);
    Result.AuditEvents := JsonInt(Root, 'audit_events', 0);
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.GetPreferences: TPreferences;
var Root: TJSONObject; Text: string;
begin
  Text := Expect(Perform('GET', '/v1/settings/preferences', '', 0, True), [200]);
  Root := ParseObject(Text);
  try
    Result.ThemeMode := JsonText(Root, 'theme_mode');
    Result.Palette := JsonText(Root, 'palette');
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.SavePreferences(const AThemeMode,
  APalette: string): TPreferences;
var Body, Root: TJSONObject; Text: string;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('theme_mode', AThemeMode);
    Body.AddPair('palette', APalette);
    Text := Expect(Perform('PUT', '/v1/settings/preferences', Body.ToJSON, 0, True),
      [200]);
  finally
    Body.Free;
  end;
  Root := ParseObject(Text);
  try
    Result.ThemeMode := JsonText(Root, 'theme_mode');
    Result.Palette := JsonText(Root, 'palette');
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.GetCustomer(const AId: string): TCustomerRow;
var Root: TJSONObject; Text: string;
begin
  Text := Expect(Perform('GET', '/v1/customers/' + TNetEncoding.URL.Encode(AId),
    '', 0, True), [200]);
  Root := ParseObject(Text);
  try
    Result.Id := JsonText(Root, 'id');
    Result.Name := JsonText(Root, 'name');
    Result.Email := JsonText(Root, 'email');
    Result.Version := JsonInt(Root, 'version', 1);
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.PageQuery(const APath, ASearch, ASort: string;
  const APage, APageSize: Integer): string;
var Query: string;
  procedure Add(const AName, AValue: string);
  begin
    if Trim(AValue) = '' then Exit;
    if Query <> '' then Query := Query + '&';
    Query := Query + TNetEncoding.URL.Encode(AName) + '=' +
      TNetEncoding.URL.Encode(AValue);
  end;
begin
  Query := '';
  Add('search', ASearch);
  Add('sort', ASort);
  Add('page', IntToStr(APage));
  Add('page_size', IntToStr(APageSize));
  Result := APath;
  if Query <> '' then
    Result := Result + '?' + Query;
end;

function TBlueprintApiClient.GetItems(const APath, ASearch, ASort: string;
  const APage, APageSize: Integer; out ATotal: Integer): TJSONArray;
var Root: TJSONObject; Value: TJSONValue; Text: string;
begin
  ATotal := 0;
  Text := Expect(Perform('GET', PageQuery(APath, ASearch, ASort, APage, APageSize),
    '', 0, True), [200]);
  Root := ParseObject(Text);
  try
    ATotal := JsonInt(Root, 'total', 0);
    Value := Root.GetValue('items');
    if Value is TJSONArray then
      Result := TJSONArray(Value.Clone)
    else
      Result := TJSONArray.Create;
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.ListCustomers(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ATotal: Integer): TArray<TCustomerRow>;
var Items: TJSONArray; Obj: TJSONObject; I: Integer;
begin
  Items := GetItems('/v1/customers', ASearch, ASort, APage, APageSize, ATotal);
  try
    SetLength(Result, Items.Count);
    for I := 0 to Items.Count - 1 do
    begin
      Obj := Items.Items[I] as TJSONObject;
      Result[I].Id := JsonText(Obj, 'id');
      Result[I].Name := JsonText(Obj, 'name');
      Result[I].Email := JsonText(Obj, 'email');
      Result[I].Version := JsonInt(Obj, 'version', 1);
    end;
  finally
    Items.Free;
  end;
end;

function TBlueprintApiClient.CreateCustomer(const AName,
  AEmail: string): TCustomerRow;
var Body, Root: TJSONObject; Text: string;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('name', AName);
    Body.AddPair('email', AEmail);
    Text := Expect(Perform('POST', '/v1/customers', Body.ToJSON, 0, True), [201]);
  finally
    Body.Free;
  end;
  Root := ParseObject(Text);
  try
    Result.Id := JsonText(Root, 'id');
    Result.Name := JsonText(Root, 'name');
    Result.Email := JsonText(Root, 'email');
    Result.Version := JsonInt(Root, 'version', 1);
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.UpdateCustomer(const AId, AName, AEmail: string;
  const AVersion: Integer): TCustomerRow;
var Body, Root: TJSONObject; Text: string;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('name', AName);
    Body.AddPair('email', AEmail);
    Text := Expect(Perform('PUT', '/v1/customers/' + TNetEncoding.URL.Encode(AId),
      Body.ToJSON, AVersion, True), [200]);
  finally
    Body.Free;
  end;
  Root := ParseObject(Text);
  try
    Result.Id := JsonText(Root, 'id');
    Result.Name := JsonText(Root, 'name');
    Result.Email := JsonText(Root, 'email');
    Result.Version := JsonInt(Root, 'version', 1);
  finally
    Root.Free;
  end;
end;

procedure TBlueprintApiClient.DeleteCustomer(const AId: string;
  const AVersion: Integer);
begin
  Expect(Perform('DELETE', '/v1/customers/' + TNetEncoding.URL.Encode(AId), '',
    AVersion, True), [204]);
end;

function TBlueprintApiClient.PostJson(const APath: string;
  const ABody: TJSONObject): TJSONObject;
var Text: string;
begin
  Text := Expect(Perform('POST', APath, ABody.ToJSON, 0, True), [200, 201]);
  Result := ParseObject(Text);
end;

function TBlueprintApiClient.PutJson(const APath: string;
  const ABody: TJSONObject; const AVersion: Integer): TJSONObject;
var Text: string;
begin
  Text := Expect(Perform('PUT', APath, ABody.ToJSON, AVersion, True), [200]);
  Result := ParseObject(Text);
end;

procedure TBlueprintApiClient.DeleteResource(const APath: string;
  const AVersion: Integer);
begin
  Expect(Perform('DELETE', APath, '', AVersion, True), [204]);
end;

function TBlueprintApiClient.ListAccounts(const APath, ASearch, ASort: string;
  const APage, APageSize: Integer; out ATotal: Integer): TArray<TAccountRow>;
var Items: TJSONArray; Obj: TJSONObject; I: Integer;
begin
  Items := GetItems(APath, ASearch, ASort, APage, APageSize, ATotal);
  try
    SetLength(Result, Items.Count);
    for I := 0 to Items.Count - 1 do
    begin
      Obj := Items.Items[I] as TJSONObject;
      Result[I].Id := JsonText(Obj, 'id');
      Result[I].Login := JsonText(Obj, 'login');
      Result[I].DisplayName := JsonText(Obj, 'display_name');
      Result[I].Active := JsonBool(Obj, 'active', True);
      Result[I].Version := JsonInt(Obj, 'version', 1);
      Result[I].RoleIds := JsonArrayText(Obj, 'role_ids');
    end;
  finally
    Items.Free;
  end;
end;

function TBlueprintApiClient.ListUsers(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ATotal: Integer): TArray<TAccountRow>;
begin
  Result := ListAccounts('/v1/users', ASearch, ASort, APage, APageSize, ATotal);
end;

function TBlueprintApiClient.CreateUser(const ALogin, ADisplayName,
  APassword: string; const AActive: Boolean;
  const ARoleIds: TArray<string>): TAccountRow;
var Body, Root: TJSONObject;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('login', ALogin);
    Body.AddPair('display_name', ADisplayName);
    Body.AddPair('password', APassword);
    Body.AddPair('active', TJSONBool.Create(AActive));
    Body.AddPair('role_ids', ArrayJson(ARoleIds));
    Root := PostJson('/v1/users', Body);
  finally
    Body.Free;
  end;
  try
    Result.Id := JsonText(Root, 'id');
    Result.Login := JsonText(Root, 'login');
    Result.DisplayName := JsonText(Root, 'display_name');
    Result.Active := JsonBool(Root, 'active', True);
    Result.Version := JsonInt(Root, 'version', 1);
    Result.RoleIds := JsonArrayText(Root, 'role_ids');
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.UpdateUser(const AId, ALogin, ADisplayName,
  APassword: string; const AActive: Boolean; const ARoleIds: TArray<string>;
  const AVersion: Integer): TAccountRow;
var Body, Root: TJSONObject;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('login', ALogin);
    Body.AddPair('display_name', ADisplayName);
    Body.AddPair('password', APassword);
    Body.AddPair('active', TJSONBool.Create(AActive));
    Body.AddPair('role_ids', ArrayJson(ARoleIds));
    Root := PutJson('/v1/users/' + TNetEncoding.URL.Encode(AId), Body, AVersion);
  finally
    Body.Free;
  end;
  try
    Result.Id := JsonText(Root, 'id');
    Result.Login := JsonText(Root, 'login');
    Result.DisplayName := JsonText(Root, 'display_name');
    Result.Active := JsonBool(Root, 'active', True);
    Result.Version := JsonInt(Root, 'version', 1);
    Result.RoleIds := JsonArrayText(Root, 'role_ids');
  finally
    Root.Free;
  end;
end;

procedure TBlueprintApiClient.DeleteUser(const AId: string;
  const AVersion: Integer);
begin
  DeleteResource('/v1/users/' + TNetEncoding.URL.Encode(AId), AVersion);
end;

function TBlueprintApiClient.ListRoles(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ATotal: Integer): TArray<TRoleRow>;
var Items: TJSONArray; Obj: TJSONObject; I: Integer;
begin
  Items := GetItems('/v1/roles', ASearch, ASort, APage, APageSize, ATotal);
  try
    SetLength(Result, Items.Count);
    for I := 0 to Items.Count - 1 do
    begin
      Obj := Items.Items[I] as TJSONObject;
      Result[I].Id := JsonText(Obj, 'id');
      Result[I].Code := JsonText(Obj, 'code');
      Result[I].DisplayName := JsonText(Obj, 'display_name');
      Result[I].Version := JsonInt(Obj, 'version', 1);
      Result[I].Permissions := JsonArrayText(Obj, 'permissions');
    end;
  finally
    Items.Free;
  end;
end;

function TBlueprintApiClient.CreateRole(const ACode, ADisplayName: string;
  const APermissions: TArray<string>): TRoleRow;
var Body, Root: TJSONObject;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('code', ACode);
    Body.AddPair('display_name', ADisplayName);
    Body.AddPair('permissions', ArrayJson(APermissions));
    Root := PostJson('/v1/roles', Body);
  finally
    Body.Free;
  end;
  try
    Result.Id := JsonText(Root, 'id');
    Result.Code := JsonText(Root, 'code');
    Result.DisplayName := JsonText(Root, 'display_name');
    Result.Version := JsonInt(Root, 'version', 1);
    Result.Permissions := JsonArrayText(Root, 'permissions');
  finally
    Root.Free;
  end;
end;

function TBlueprintApiClient.UpdateRole(const AId, ACode, ADisplayName: string;
  const APermissions: TArray<string>; const AVersion: Integer): TRoleRow;
var Body, Root: TJSONObject;
begin
  Body := TJSONObject.Create;
  try
    Body.AddPair('code', ACode);
    Body.AddPair('display_name', ADisplayName);
    Body.AddPair('permissions', ArrayJson(APermissions));
    Root := PutJson('/v1/roles/' + TNetEncoding.URL.Encode(AId), Body, AVersion);
  finally
    Body.Free;
  end;
  try
    Result.Id := JsonText(Root, 'id');
    Result.Code := JsonText(Root, 'code');
    Result.DisplayName := JsonText(Root, 'display_name');
    Result.Version := JsonInt(Root, 'version', 1);
    Result.Permissions := JsonArrayText(Root, 'permissions');
  finally
    Root.Free;
  end;
end;

procedure TBlueprintApiClient.DeleteRole(const AId: string;
  const AVersion: Integer);
begin
  DeleteResource('/v1/roles/' + TNetEncoding.URL.Encode(AId), AVersion);
end;

function TBlueprintApiClient.ListAudit(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ATotal: Integer): TArray<TEventRow>;
var Items: TJSONArray; Obj: TJSONObject; I: Integer;
begin
  Items := GetItems('/v1/audit-logs', ASearch, ASort, APage, APageSize, ATotal);
  try
    SetLength(Result, Items.Count);
    for I := 0 to Items.Count - 1 do
    begin
      Obj := Items.Items[I] as TJSONObject;
      Result[I].Id := JsonText(Obj, 'id');
      Result[I].ActorId := JsonText(Obj, 'actor_id');
      Result[I].Action := JsonText(Obj, 'action');
      Result[I].EntityType := JsonText(Obj, 'entity_type');
      Result[I].EntityId := JsonText(Obj, 'entity_id');
      Result[I].CorrelationId := JsonText(Obj, 'correlation_id');
      Result[I].OccurredAt := JsonText(Obj, 'occurred_at');
    end;
  finally
    Items.Free;
  end;
end;

function TBlueprintApiClient.ListLogs(const ASearch, ASort: string;
  const APage, APageSize: Integer; out ATotal: Integer): TArray<TLogRow>;
var Items: TJSONArray; Obj: TJSONObject; I: Integer;
begin
  Items := GetItems('/v1/system-logs', ASearch, ASort, APage, APageSize, ATotal);
  try
    SetLength(Result, Items.Count);
    for I := 0 to Items.Count - 1 do
    begin
      Obj := Items.Items[I] as TJSONObject;
      Result[I].Id := JsonText(Obj, 'id');
      Result[I].Level := JsonText(Obj, 'level');
      Result[I].EventName := JsonText(Obj, 'event_name');
      Result[I].MessageText := JsonText(Obj, 'message');
      Result[I].CorrelationId := JsonText(Obj, 'correlation_id');
      Result[I].OccurredAt := JsonText(Obj, 'occurred_at');
    end;
  finally
    Items.Free;
  end;
end;

end.
