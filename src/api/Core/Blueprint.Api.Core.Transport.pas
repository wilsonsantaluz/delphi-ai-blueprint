unit Blueprint.Api.Core.Transport;

// Pure HTTP adaptation helpers: request parsing, request ids, ETags and the
// IResult response objects that serialize typed wire contracts. No business
// rule, no SQL and no storage type is allowed here.

interface

uses
  System.SysUtils,
  System.Rtti,
  System.JSON,
  System.Classes,
  Dext.Web.Interfaces,
  Blueprint.Domain.Core.Paging;

type
  EMalformedJson = class(Exception);
  EPreconditionRequired = class(Exception);

  TApiJsonResult = class(TInterfacedObject, IResult)
  private
    FStatus: Integer;
    FValue: TValue;
    FETag: string;
    FLocation: string;
  public
    constructor Create(const AStatus: Integer; const AValue: TValue;
      const AETag: string = ''; const ALocation: string = '');
    procedure Execute(AContext: IHttpContext);
  end;

  TApiNoContentResult = class(TInterfacedObject, IResult)
  public
    procedure Execute(AContext: IHttpContext);
  end;

function NewCorrelationId: string;
procedure SetRequestId(AContext: IHttpContext; const AValue: string);
function RequestIdOf(AContext: IHttpContext): string;
function CorrelationIdOf(AContext: IHttpContext): string;
function BearerTokenOf(AContext: IHttpContext): string;
function BodyText(AContext: IHttpContext): string;
function ParseBody(AContext: IHttpContext): TJSONObject;
function FieldText(const AObj: TJSONObject; const AName: string): string;
function FieldInt(const AObj: TJSONObject; const AName: string;
  const ADefault: Integer): Integer;
function FieldBool(const AObj: TJSONObject; const AName: string;
  const ADefault: Boolean): Boolean;
function FieldStrings(const AObj: TJSONObject; const AName: string): TArray<string>;
function PageFrom(AContext: IHttpContext): TPageQuery;
function RouteId(AContext: IHttpContext): string;
function ETagOf(const AVersion: Integer): string;
function IfMatchVersion(AContext: IHttpContext): Integer;

implementation

uses
  System.Generics.Collections,
  Blueprint.Domain.Core.Errors,
  Dext.Collections.Dict;

const
  RequestIdKey = 'blueprint.request_id';

function NewCorrelationId: string;
var
  G: TGUID;
begin
  CreateGUID(G);
  Result := LowerCase(Copy(GUIDToString(G), 2, 36));
end;

procedure SetRequestId(AContext: IHttpContext; const AValue: string);
begin
  AContext.Items.AddOrSetValue(RequestIdKey, TValue.From<string>(AValue));
end;

function RequestIdOf(AContext: IHttpContext): string;
var
  Value: TValue;
begin
  Result := '';
  if (AContext <> nil) and AContext.Items.TryGetValue(RequestIdKey, Value) then
  begin
    if Value.IsType<string> then
      Result := Value.AsString;
  end;
end;

function CorrelationIdOf(AContext: IHttpContext): string;
var
  Value: string;
  I: Integer;
begin
  Value := Trim(AContext.Request.GetHeader('X-Request-Id'));
  if (Value = '') or (Length(Value) > 64) then
    Exit(NewCorrelationId);
  for I := 1 to Length(Value) do
    if not CharInSet(Value[I], ['a'..'z', 'A'..'Z', '0'..'9', '-', '_']) then
      Exit(NewCorrelationId);
  Result := Value;
end;

function BearerTokenOf(AContext: IHttpContext): string;
var
  Value: string;
begin
  Value := Trim(AContext.Request.GetHeader('Authorization'));
  if Value = '' then
    Exit('');
  if not SameText(Copy(Value, 1, 7), 'Bearer ') then
    raise EAuthentication.Create('Unsupported authorization scheme.');
  Result := Trim(Copy(Value, 8, MaxInt));
  if Result = '' then
    raise EAuthentication.Create('Authentication required.');
end;

function BodyText(AContext: IHttpContext): string;
var
  Stream: TStream;
  Buffer: TBytes;
  Size: Integer;
begin
  Result := '';
  Stream := AContext.Request.GetBody;
  if Stream = nil then
    Exit;
  Stream.Position := 0;
  Size := Stream.Size - Stream.Position;
  if Size <= 0 then
    Exit;
  SetLength(Buffer, Size);
  Stream.ReadBuffer(Buffer[0], Size);
  Result := TEncoding.UTF8.GetString(Buffer);
end;

function ParseBody(AContext: IHttpContext): TJSONObject;
var
  Text: string;
  Value: TJSONValue;
begin
  Text := Trim(BodyText(AContext));
  if Text = '' then
    raise EMalformedJson.Create('A JSON object body is required.');
  Value := TJSONObject.ParseJSONValue(Text);
  if not (Value is TJSONObject) then
  begin
    Value.Free;
    raise EMalformedJson.Create('Malformed JSON body.');
  end;
  Result := TJSONObject(Value);
end;

function FieldText(const AObj: TJSONObject; const AName: string): string;
var
  Value: TJSONValue;
begin
  if AObj = nil then
    Exit('');
  Value := AObj.GetValue(AName);
  if (Value = nil) or (Value is TJSONNull) then
    Result := ''
  else
    Result := Value.Value;
end;

function FieldInt(const AObj: TJSONObject; const AName: string;
  const ADefault: Integer): Integer;
var
  Value: TJSONValue;
  Text: string;
begin
  Result := ADefault;
  if AObj = nil then
    Exit;
  Value := AObj.GetValue(AName);
  if Value = nil then
    Exit;
  if Value is TJSONNumber then
    Exit(TJSONNumber(Value).AsInt);
  Text := Value.Value;
  if not TryStrToInt(Text, Result) then
    Result := ADefault;
end;

function FieldBool(const AObj: TJSONObject; const AName: string;
  const ADefault: Boolean): Boolean;
var
  Value: TJSONValue;
  Text: string;
begin
  Result := ADefault;
  if AObj = nil then
    Exit;
  Value := AObj.GetValue(AName);
  if Value = nil then
    Exit;
  if Value is TJSONBool then
    Exit(TJSONBool(Value).AsBoolean);
  Text := LowerCase(Trim(Value.Value));
  if Text = '' then
    Exit;
  Result := (Text = 'true') or (Text = '1');
end;

function FieldStrings(const AObj: TJSONObject; const AName: string): TArray<string>;
var
  Value: TJSONValue;
  ArrayValue: TJSONArray;
  Items: TList<string>;
  I: Integer;
begin
  Items := TList<string>.Create;
  try
    if AObj <> nil then
    begin
      Value := AObj.GetValue(AName);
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

function PageFrom(AContext: IHttpContext): TPageQuery;
var
  Text: string;
begin
  Result.Page := 1;
  Result.PageSize := 20;
  Result.Search := Trim(AContext.Request.GetQueryParam('search'));
  Result.Sort := Trim(AContext.Request.GetQueryParam('sort'));
  Text := Trim(AContext.Request.GetQueryParam('page'));
  if (Text <> '') and not TryStrToInt(Text, Result.Page) then
    raise EDomainValidation.Create('Page must be an integer.');
  Text := Trim(AContext.Request.GetQueryParam('page_size'));
  if (Text <> '') and not TryStrToInt(Text, Result.PageSize) then
    raise EDomainValidation.Create('Page size must be an integer.');
  Result.Validate;
end;

function RouteId(AContext: IHttpContext): string;
begin
  Result := AContext.Request.RouteParams['id'];
end;

function ETagOf(const AVersion: Integer): string;
begin
  Result := '"' + IntToStr(AVersion) + '"';
end;

function IfMatchVersion(AContext: IHttpContext): Integer;
var
  Value: string;
begin
  Value := Trim(AContext.Request.GetHeader('If-Match'));
  if Value = '' then
    raise EPreconditionRequired.Create('If-Match header is required.');
  if (Length(Value) > 2) and (Value[1] = 'W') and (Value[2] = '/') then
    Value := Trim(Copy(Value, 3, MaxInt));
  if (Length(Value) >= 2) and (Value[1] = '"') and (Value[Length(Value)] = '"') then
    Value := Copy(Value, 2, Length(Value) - 2);
  if not TryStrToInt(Value, Result) or (Result < 1) then
    raise EDomainValidation.Create('If-Match must carry a resource version.');
end;

{ TApiJsonResult }

constructor TApiJsonResult.Create(const AStatus: Integer; const AValue: TValue;
  const AETag, ALocation: string);
begin
  inherited Create;
  FStatus := AStatus;
  FValue := AValue;
  FETag := AETag;
  FLocation := ALocation;
end;

procedure TApiJsonResult.Execute(AContext: IHttpContext);
begin
  if FETag <> '' then
    AContext.Response.AddHeader('ETag', FETag);
  if FLocation <> '' then
    AContext.Response.AddHeader('Location', FLocation);
  AContext.Response.Status(FStatus);
  AContext.Response.Json(FValue);
end;

{ TApiNoContentResult }

procedure TApiNoContentResult.Execute(AContext: IHttpContext);
begin
  AContext.Response.Status(204);
end;

end.
