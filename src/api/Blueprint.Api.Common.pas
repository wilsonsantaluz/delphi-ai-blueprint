unit Blueprint.Api.Common;

// HTTP adaptation helpers shared by the API controllers. No business rules,
// no SQL and no storage types live here: only request/response translation.

interface

uses
  System.SysUtils, System.Classes, System.JSON, System.Generics.Collections,
  Horse, Horse.Request, Horse.Response,
  Blueprint.Domain.Errors, Blueprint.Domain.Management,
  Blueprint.Application.Customers;

type
  EMalformedJson = class(Exception);
  EPreconditionRequired = class(Exception);
  ETooManyRequests = class(Exception);

  // Correlation and bearer token for the current HTTP request.
  TRequestInfo = class
  public
    RequestId: string;
    Token: string;
  end;

function NewCorrelationId: string;
function CorrelationIdOf(const Req: THorseRequest): string;
function BearerTokenOf(const Req: THorseRequest): string;
function ParseBody(const Req: THorseRequest): TJSONObject;
function FieldText(const Obj: TJSONObject; const Name: string): string;
function FieldInt(const Obj: TJSONObject; const Name: string; const Default: Integer): Integer;
function FieldBool(const Obj: TJSONObject; const Name: string; const Default: Boolean): Boolean;
function FieldStrings(const Obj: TJSONObject; const Name: string): TArray<string>;
function PageFrom(const Req: THorseRequest): TPageQuery;
function PageJson(const Items: TJSONArray; const Total: Integer; const Q: TPageQuery): TJSONObject;

function CustomerJson(const Value: TCustomerResult): TJSONObject;
function CustomerDtoJson(const Value: TCustomerDto): TJSONObject;
function AccountJson(const Value: TAccountDto): TJSONObject;
function RoleJson(const Value: TRoleDto): TJSONObject;
function EventJson(const Value: TEventDto): TJSONObject;
function LogJson(const Value: TLogDto): TJSONObject;
function DashboardJson(const Value: TDashboardDto): TJSONObject;
function PreferencesJson(const Value: TPreferencesDto): TJSONObject;
function SessionJson(const Value: TSessionDto): TJSONObject;
function IdentityJson(const Value: TIdentity): TJSONObject;
function PermissionJson: TJSONArray;

function ETagOf(const Version: Integer): string;
function IfMatchVersion(const Req: THorseRequest): Integer;

procedure SendJson(const Res: THorseResponse; const Status: Integer;
  const Value: TJSONObject; const ETag: string = '');
procedure SendNoContent(const Res: THorseResponse);
procedure InstallApiErrorHandler;

implementation

uses
  System.DateUtils, Blueprint.Api.Scope;

function NewCorrelationId: string;
var G: TGUID;
begin
  CreateGUID(G);
  Result := LowerCase(Copy(GUIDToString(G), 2, 36));
end;

function CorrelationIdOf(const Req: THorseRequest): string;
var Value: string; I: Integer;
begin
  Value := Trim(Req.Headers['X-Request-Id']);
  if (Value = '') or (Length(Value) > 64) then Exit(NewCorrelationId);
  for I := 1 to Length(Value) do
    if not (CharInSet(Value[I], ['a'..'z', 'A'..'Z', '0'..'9', '-', '_'])) then
      Exit(NewCorrelationId);
  Result := Value;
end;

function BearerTokenOf(const Req: THorseRequest): string;
var Value: string;
begin
  Value := Trim(Req.Headers['Authorization']);
  if Value = '' then Exit('');
  if not SameText(Copy(Value, 1, 7), 'Bearer ') then
    raise EAuthentication.Create('Unsupported authorization scheme.');
  Result := Trim(Copy(Value, 8, MaxInt));
  if Result = '' then raise EAuthentication.Create('Authentication required.');
end;

function ParseBody(const Req: THorseRequest): TJSONObject;
var Text: string; Value: TJSONValue;
begin
  Text := Trim(Req.Body);
  if Text = '' then raise EMalformedJson.Create('A JSON object body is required.');
  Value := TJSONObject.ParseJSONValue(Text);
  if not (Value is TJSONObject) then
  begin
    Value.Free;
    raise EMalformedJson.Create('Malformed JSON body.');
  end;
  Result := TJSONObject(Value);
end;

function FieldText(const Obj: TJSONObject; const Name: string): string;
var Value: TJSONValue;
begin
  if Obj = nil then Exit('');
  Value := Obj.GetValue(Name);
  if (Value = nil) or (Value is TJSONNull) then Result := '' else Result := Value.Value;
end;

function FieldInt(const Obj: TJSONObject; const Name: string; const Default: Integer): Integer;
var Value: TJSONValue; Text: string;
begin
  Result := Default;
  if Obj = nil then Exit;
  Value := Obj.GetValue(Name);
  if Value = nil then Exit;
  if Value is TJSONNumber then Exit(TJSONNumber(Value).AsInt);
  Text := Value.Value;
  if not TryStrToInt(Text, Result) then Result := Default;
end;

function FieldBool(const Obj: TJSONObject; const Name: string; const Default: Boolean): Boolean;
var Value: TJSONValue; Text: string;
begin
  Result := Default;
  if Obj = nil then Exit;
  Value := Obj.GetValue(Name);
  if Value = nil then Exit;
  if Value is TJSONBool then Exit(TJSONBool(Value).AsBoolean);
  Text := LowerCase(Trim(Value.Value));
  if Text = '' then Exit;
  Result := (Text = 'true') or (Text = '1');
end;

function FieldStrings(const Obj: TJSONObject; const Name: string): TArray<string>;
var Value: TJSONValue; ArrayValue: TJSONArray; Items: TList<string>; I: Integer;
begin
  Items := TList<string>.Create;
  try
    if Obj <> nil then
    begin
      Value := Obj.GetValue(Name);
      if Value is TJSONArray then
      begin
        ArrayValue := TJSONArray(Value);
        for I := 0 to ArrayValue.Count - 1 do
          Items.Add(ArrayValue.Items[I].Value);
      end;
    end;
    Result := Items.ToArray;
  finally
    Items.Free;
  end;
end;

function PageFrom(const Req: THorseRequest): TPageQuery;
var Text: string;
begin
  Result.Page := 1;
  Result.PageSize := 20;
  Result.Search := Trim(Req.Query['search']);
  Result.Sort := Trim(Req.Query['sort']);
  Text := Trim(Req.Query['page']);
  if (Text <> '') and not TryStrToInt(Text, Result.Page) then
    raise EDomainValidation.Create('Page must be an integer.');
  Text := Trim(Req.Query['page_size']);
  if (Text <> '') and not TryStrToInt(Text, Result.PageSize) then
    raise EDomainValidation.Create('Page size must be an integer.');
  Result.Validate;
end;

function PageJson(const Items: TJSONArray; const Total: Integer; const Q: TPageQuery): TJSONObject;
begin
  Result := TJSONObject.Create;
  try
    Result.AddPair('items', Items);
    Result.AddPair('total', TJSONNumber.Create(Total));
    Result.AddPair('page', TJSONNumber.Create(Q.Page));
    Result.AddPair('page_size', TJSONNumber.Create(Q.PageSize));
    Result.AddPair('sort', Q.Sort);
  except
    Items.Free;
    Result.Free;
    raise;
  end;
end;

function CustomerJson(const Value: TCustomerResult): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('id', Value.Id);
  Result.AddPair('name', Value.Name);
  Result.AddPair('email', Value.Email);
  Result.AddPair('version', TJSONNumber.Create(Value.Version));
end;

function CustomerDtoJson(const Value: TCustomerDto): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('id', Value.Id);
  Result.AddPair('name', Value.Name);
  Result.AddPair('email', Value.Email);
  Result.AddPair('version', TJSONNumber.Create(Value.Version));
end;

function AccountJson(const Value: TAccountDto): TJSONObject;
var Items: TJSONArray; Id: string;
begin
  Result := TJSONObject.Create;
  Result.AddPair('id', Value.Id);
  Result.AddPair('login', Value.Login);
  Result.AddPair('display_name', Value.DisplayName);
  Result.AddPair('active', TJSONBool.Create(Value.Active));
  Result.AddPair('version', TJSONNumber.Create(Value.Version));
  Items := TJSONArray.Create;
  for Id in Value.RoleIds do Items.Add(Id);
  Result.AddPair('role_ids', Items);
end;

function RoleJson(const Value: TRoleDto): TJSONObject;
var Items: TJSONArray; P: string;
begin
  Result := TJSONObject.Create;
  Result.AddPair('id', Value.Id);
  Result.AddPair('code', Value.Code);
  Result.AddPair('display_name', Value.DisplayName);
  Result.AddPair('version', TJSONNumber.Create(Value.Version));
  Items := TJSONArray.Create;
  for P in Value.Permissions do Items.Add(P);
  Result.AddPair('permissions', Items);
end;

function EventJson(const Value: TEventDto): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('id', Value.Id);
  Result.AddPair('actor_id', Value.ActorId);
  Result.AddPair('action', Value.Action);
  Result.AddPair('entity_type', Value.EntityType);
  Result.AddPair('entity_id', Value.EntityId);
  Result.AddPair('correlation_id', Value.CorrelationId);
  Result.AddPair('occurred_at', Value.OccurredAt);
end;

function LogJson(const Value: TLogDto): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('id', Value.Id);
  Result.AddPair('level', Value.Level);
  Result.AddPair('event_name', Value.EventName);
  Result.AddPair('message', Value.MessageText);
  Result.AddPair('correlation_id', Value.CorrelationId);
  Result.AddPair('occurred_at', Value.OccurredAt);
end;

function DashboardJson(const Value: TDashboardDto): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('customers', TJSONNumber.Create(Value.Customers));
  Result.AddPair('users', TJSONNumber.Create(Value.Users));
  Result.AddPair('roles', TJSONNumber.Create(Value.Roles));
  Result.AddPair('audit_events', TJSONNumber.Create(Value.AuditEvents));
end;

function PreferencesJson(const Value: TPreferencesDto): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('theme_mode', Value.ThemeMode);
  Result.AddPair('palette', Value.Palette);
end;

function IdentityJson(const Value: TIdentity): TJSONObject;
var Items: TJSONArray; P: string;
begin
  Result := TJSONObject.Create;
  Result.AddPair('id', Value.UserId);
  Result.AddPair('display_name', Value.DisplayName);
  Items := TJSONArray.Create;
  for P in Value.Permissions do Items.Add(P);
  Result.AddPair('permissions', Items);
end;

function SessionJson(const Value: TSessionDto): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('token', Value.Token);
  Result.AddPair('expires_at', DateToISO8601(Value.ExpiresAt, True));
  Result.AddPair('user', IdentityJson(Value.Identity));
end;

function PermissionJson: TJSONArray;
var P: string;
begin
  Result := TJSONArray.Create;
  for P in PermissionNames do Result.Add(P);
end;

function ETagOf(const Version: Integer): string;
begin
  Result := '"' + IntToStr(Version) + '"';
end;

function IfMatchVersion(const Req: THorseRequest): Integer;
var Value: string;
begin
  Value := Trim(Req.Headers['If-Match']);
  if Value = '' then
    raise EPreconditionRequired.Create('If-Match header is required.');
  if (Length(Value) > 2) and (Value[1] = 'W') and (Value[2] = '/') then
    Value := Trim(Copy(Value, 3, MaxInt));
  if (Length(Value) >= 2) and (Value[1] = '"') and (Value[Length(Value)] = '"') then
    Value := Copy(Value, 2, Length(Value) - 2);
  if not TryStrToInt(Value, Result) or (Result < 1) then
    raise EDomainValidation.Create('If-Match must carry a resource version.');
end;

procedure SendJson(const Res: THorseResponse; const Status: Integer;
  const Value: TJSONObject; const ETag: string);
var Text: string;
begin
  try
    Text := Value.ToJSON;
  finally
    Value.Free;
  end;
  Res.ContentType('application/json; charset=utf-8').Status(Status);
  if ETag <> '' then Res.AddHeader('ETag', ETag);
  Res.Send(Text);
end;

procedure SendNoContent(const Res: THorseResponse);
begin
  Res.Status(204).Send('');
end;

function RequestIdOf(const Req: THorseRequest): string;
var Value: TObject;
begin
  Result := '';
  try
    Value := Req.Services.Resolve(TRequestInfo);
    if Value is TRequestInfo then Result := TRequestInfo(Value).RequestId;
  except
    Result := '';
  end;
  if Result = '' then
    try
      Result := Req.Headers['X-Request-Id'];
    except
      Result := '';
    end;
end;

function LooksLikeIntegrityViolation(const Value: string): Boolean;
var Text: string;
begin
  Text := LowerCase(Value);
  Result := (Pos('violation of primary or unique', Text) > 0) or
    (Pos('sqlcode -803', Text) > 0) or (Pos('sqlcode -530', Text) > 0) or
    (Pos('violation of foreign key', Text) > 0) or
    // Firebird 5 words a duplicate key as a duplicate in a unique index.
    (Pos('duplicate value', Text) > 0) or (Pos('unique index', Text) > 0);
end;

procedure MapException(const E: Exception; out Status: Integer; out Code: string);
begin
  Code := 'internal_error';
  Status := 500;
  if E is EMalformedJson then
  begin Status := 400; Code := 'malformed_json' end
  else if E is EPreconditionRequired then
  begin Status := 428; Code := 'precondition_required' end
  else if E is ETooManyRequests then
  begin Status := 429; Code := 'too_many_requests' end
  else if E is EAuthentication then
  begin Status := 401; Code := 'unauthenticated' end
  else if E is EPermissionDenied then
  begin Status := 403; Code := 'forbidden' end
  else if (E is ECustomerNotFound) or (E is EResourceNotFound) then
  begin Status := 404; Code := 'not_found' end
  else if (E is ECustomerVersionConflict) or (E is EResourceConflict) or
    (E is EResourceVersion) then
  begin Status := 412; Code := 'stale_version' end
  else if E is EDomainValidation then
  begin Status := 422; Code := 'validation_error' end
  else if LooksLikeIntegrityViolation(E.Message) then
  begin Status := 409; Code := 'conflict' end;
end;

procedure HandleApiError(const Req: THorseRequest; const Res: THorseResponse;
  const E: Exception);
var Status: Integer; Code, MessageText, RequestId: string; Json, Error: TJSONObject;
  Scope: TApiScope;
begin
  MapException(E, Status, Code);
  if Status = 500 then
    MessageText := 'Unexpected failure. Contact the administrator with the request id.'
  else if Status = 409 then
    MessageText := 'A record with the same unique value already exists.'
  else
    MessageText := E.Message;
  RequestId := RequestIdOf(Req);
  if (Status = 500) and (RequestId <> '') then
  begin
    // Keep the technical detail in the logs while the client gets a safe text.
    try
      Scope := TApiScope(Req.Services.Resolve(TApiScope));
      if Scope <> nil then
        Scope.LogError('api.unhandled', E.ClassName + ': ' + E.Message);
    except
      // Diagnostics must never mask the original error.
    end;
  end;
  Json := TJSONObject.Create;
  try
    Error := TJSONObject.Create;
    Error.AddPair('code', Code);
    Error.AddPair('message', MessageText);
    Json.AddPair('error', Error);
    Json.AddPair('request_id', RequestId);
    Res.ContentType('application/json; charset=utf-8').Status(Status);
    if Status = 401 then Res.AddHeader('WWW-Authenticate', 'Bearer');
    Res.Send(Json.ToJSON);
  finally
    Json.Free;
  end;
  // The exception is deliberately not echoed: internal details stay in logs.
end;

procedure HandleApiErrorCallback(const ARequest: THorseRequest;
  const AResponse: THorseResponse; const AException: Exception);
begin
  HandleApiError(ARequest, AResponse, AException);
end;

procedure InstallApiErrorHandler;
begin
  THorse.OnError(HandleApiErrorCallback);
end;

end.
