unit Blueprint.Desktop.Core.Http;

// Generic HTTP transport to the Blueprint API: base URL, bearer token,
// If-Match versions, the error envelope and typed record payloads. It knows no
// resource path; each feature gateway owns its paths and payload records.
// Depends only on the RTL (no VCL, no Rhema).

interface

uses
  System.SysUtils, System.JSON, System.Net.HttpClient, System.Net.URLClient,
  Blueprint.Desktop.Core.Errors,
  Blueprint.Desktop.Core.Paging,
  Blueprint.Desktop.Core.Records;

type
  // Owned by the composition root (the .dpr); gateways borrow it. One
  // connection per desktop process, used from the UI thread only.
  TApiConnection = class
  private
    FBaseUrl: string;
    FToken: string;
    FHttp: THTTPClient;
    function Headers(const AHasBody, AAuthenticated: Boolean;
      const AVersion: Integer): TNetHeaders;
    procedure RaiseApiError(const AStatus: Integer; const ABody: string);
    // Used by the generic helpers, so they cannot be implementation-local.
    class function RequireObject(const AValue: TJSONValue): TJSONObject; static;
    class function TotalOf(const ARoot: TJSONObject): Integer; static;
  public
    constructor Create(const ABaseUrl: string);
    destructor Destroy; override;
    // Sends one request and fails unless the status is in AExpected. Returns
    // the parsed body (nil when empty); the caller owns it. ABody is borrowed.
    function Send(const AMethod, APath: string; const ABody: TJSONValue;
      const AExpected: array of Integer; const AVersion: Integer = 0;
      const AAuthenticated: Boolean = True): TJSONValue;
    // Typed helpers over Send, mapping records with TJsonRecords.
    function GetRecord<T>(const APath: string): T;
    function GetPage<T>(const APath: string; const ARequest: TPageRequest;
      out ATotal: Integer): TArray<T>;
    function PostRecord<TBody, TResult>(const APath: string;
      const ABody: TBody): TResult;
    function PutRecord<TBody, TResult>(const APath: string; const ABody: TBody;
      const AVersion: Integer): TResult;
    procedure Delete(const APath: string; const AVersion: Integer);
    property BaseUrl: string read FBaseUrl;
    // Set by the session gateway after sign-in; cleared on sign-out.
    property Token: string read FToken write FToken;
  end;

function ResolveApiBaseUrl: string;
// Percent-encodes one path segment (an id), never a whole path.
function PathSegment(const AValue: string): string;
function PageQueryString(const APath: string; const ARequest: TPageRequest): string;

implementation

uses
  System.Classes, System.NetEncoding;

function ResolveApiBaseUrl: string;
begin
  Result := Trim(GetEnvironmentVariable('BLUEPRINT_API_URL'));
  if Result = '' then
    Result := 'http://127.0.0.1:8080';
  while (Result <> '') and (Result[Length(Result)] = '/') do
    Delete(Result, Length(Result), 1);
end;

function PathSegment(const AValue: string): string;
begin
  Result := TNetEncoding.URL.Encode(AValue);
end;

function PageQueryString(const APath: string; const ARequest: TPageRequest): string;
var
  Parts: TStringList;

  procedure Add(const AName, AValue: string);
  begin
    if Trim(AValue) <> '' then
      Parts.Add(TNetEncoding.URL.Encode(AName) + '=' + TNetEncoding.URL.Encode(AValue));
  end;

begin
  Parts := TStringList.Create;
  try
    Parts.Delimiter := '&';
    Parts.StrictDelimiter := True;
    Add('search', ARequest.Search);
    Add('sort', ARequest.Sort);
    Add('page', IntToStr(ARequest.Page));
    Add('page_size', IntToStr(ARequest.PageSize));
    Result := APath;
    if Parts.Count > 0 then
      Result := Result + '?' + Parts.DelimitedText;
  finally
    Parts.Free;
  end;
end;

function JsonText(const AObject: TJSONObject; const AName: string): string;
var
  Value: TJSONValue;
begin
  Result := '';
  if AObject = nil then
    Exit;
  Value := AObject.GetValue(AName);
  if (Value <> nil) and not (Value is TJSONNull) then
    Result := Value.Value;
end;

class function TApiConnection.RequireObject(const AValue: TJSONValue): TJSONObject;
begin
  if AValue is TJSONObject then
    Exit(TJSONObject(AValue));
  AValue.Free;
  raise EBlueprintApi.Create(0, 'invalid_response',
    'The API returned a response that is not a JSON object.', '');
end;

class function TApiConnection.TotalOf(const ARoot: TJSONObject): Integer;
begin
  Result := StrToIntDef(JsonText(ARoot, 'total'), 0);
end;

{ TApiConnection }

constructor TApiConnection.Create(const ABaseUrl: string);
begin
  inherited Create;
  FBaseUrl := ABaseUrl;
  while (FBaseUrl <> '') and (FBaseUrl[Length(FBaseUrl)] = '/') do
    System.Delete(FBaseUrl, Length(FBaseUrl), 1);
  FHttp := THTTPClient.Create;
  FHttp.ConnectionTimeout := 10000;
  FHttp.ResponseTimeout := 30000;
  FHttp.UserAgent := 'Delphi-AI-Blueprint-Desktop/1.0';
end;

destructor TApiConnection.Destroy;
begin
  FHttp.Free;
  inherited;
end;

function TApiConnection.Headers(const AHasBody, AAuthenticated: Boolean;
  const AVersion: Integer): TNetHeaders;
begin
  Result := [TNameValuePair.Create('Accept', 'application/json')];
  if AHasBody then
    Result := Result + [TNameValuePair.Create('Content-Type',
      'application/json; charset=utf-8')];
  // Sign-in is anonymous; a bearer token is only sent once a session exists.
  if AAuthenticated and (FToken <> '') then
    Result := Result + [TNameValuePair.Create('Authorization', 'Bearer ' + FToken)];
  if AVersion > 0 then
    Result := Result + [TNameValuePair.Create('If-Match',
      '"' + IntToStr(AVersion) + '"')];
end;

procedure TApiConnection.RaiseApiError(const AStatus: Integer; const ABody: string);
var
  Parsed: TJSONValue;
  Root, Error: TJSONObject;
  Code, MessageText, RequestId: string;
begin
  Code := 'http_error';
  MessageText := 'The API request failed with HTTP ' + IntToStr(AStatus) + '.';
  RequestId := '';
  Parsed := nil;
  if Trim(ABody) <> '' then
    Parsed := TJSONObject.ParseJSONValue(ABody);
  try
    if Parsed is TJSONObject then
    begin
      Root := TJSONObject(Parsed);
      RequestId := JsonText(Root, 'request_id');
      if Root.GetValue('error') is TJSONObject then
      begin
        Error := TJSONObject(Root.GetValue('error'));
        Code := JsonText(Error, 'code');
        MessageText := JsonText(Error, 'message');
      end;
    end;
  finally
    Parsed.Free;
  end;
  if RequestId <> '' then
    MessageText := MessageText + sLineBreak + 'Request id: ' + RequestId;
  raise EBlueprintApi.Create(AStatus, Code, MessageText, RequestId);
end;

function TApiConnection.Send(const AMethod, APath: string;
  const ABody: TJSONValue; const AExpected: array of Integer;
  const AVersion: Integer; const AAuthenticated: Boolean): TJSONValue;
var
  Request, Reply: TStringStream;
  Response: IHTTPResponse;
  CallHeaders: TNetHeaders;
  Url, Text: string;
  Allowed: Integer;
  Accepted: Boolean;
begin
  Url := FBaseUrl + APath;
  Request := nil;
  Reply := TStringStream.Create('', TEncoding.UTF8);
  try
    if ABody <> nil then
      Request := TStringStream.Create(ABody.ToJSON, TEncoding.UTF8);
    CallHeaders := Headers(ABody <> nil, AAuthenticated, AVersion);
    if SameText(AMethod, 'GET') then
      Response := FHttp.Get(Url, Reply, CallHeaders)
    else if SameText(AMethod, 'POST') then
      Response := FHttp.Post(Url, Request, Reply, CallHeaders)
    else if SameText(AMethod, 'PUT') then
      Response := FHttp.Put(Url, Request, Reply, CallHeaders)
    else if SameText(AMethod, 'DELETE') then
      Response := FHttp.Delete(Url, Reply, CallHeaders)
    else
      raise EBlueprintApi.Create(0, 'unsupported_method',
        'Unsupported HTTP method: ' + AMethod, '');
    Text := Reply.DataString;
  finally
    Request.Free;
    Reply.Free;
  end;
  Accepted := False;
  for Allowed in AExpected do
    if Response.StatusCode = Allowed then
      Accepted := True;
  if not Accepted then
    RaiseApiError(Response.StatusCode, Text);
  Result := nil;
  if Trim(Text) <> '' then
  begin
    Result := TJSONObject.ParseJSONValue(Text);
    if Result = nil then
      raise EBlueprintApi.Create(0, 'invalid_response',
        'The API returned a response that is not JSON.', '');
  end;
end;

function TApiConnection.GetRecord<T>(const APath: string): T;
var
  Root: TJSONObject;
begin
  Root := RequireObject(Send('GET', APath, nil, [200]));
  try
    Result := TJsonRecords.FromJson<T>(Root);
  finally
    Root.Free;
  end;
end;

function TApiConnection.GetPage<T>(const APath: string;
  const ARequest: TPageRequest; out ATotal: Integer): TArray<T>;
var
  Root: TJSONObject;
  Items: TJSONValue;
begin
  Root := RequireObject(Send('GET', PageQueryString(APath, ARequest), nil, [200]));
  try
    ATotal := TotalOf(Root);
    Items := Root.GetValue('items');
    if Items is TJSONArray then
      Result := TJsonRecords.ArrayFromJson<T>(TJSONArray(Items))
    else
      Result := nil;
  finally
    Root.Free;
  end;
end;

function TApiConnection.PostRecord<TBody, TResult>(const APath: string;
  const ABody: TBody): TResult;
var
  Body, Root: TJSONObject;
begin
  Body := TJsonRecords.ToJson<TBody>(ABody);
  try
    Root := RequireObject(Send('POST', APath, Body, [200, 201]));
  finally
    Body.Free;
  end;
  try
    Result := TJsonRecords.FromJson<TResult>(Root);
  finally
    Root.Free;
  end;
end;

function TApiConnection.PutRecord<TBody, TResult>(const APath: string;
  const ABody: TBody; const AVersion: Integer): TResult;
var
  Body, Root: TJSONObject;
begin
  Body := TJsonRecords.ToJson<TBody>(ABody);
  try
    Root := RequireObject(Send('PUT', APath, Body, [200], AVersion));
  finally
    Body.Free;
  end;
  try
    Result := TJsonRecords.FromJson<TResult>(Root);
  finally
    Root.Free;
  end;
end;

procedure TApiConnection.Delete(const APath: string; const AVersion: Integer);
begin
  Send('DELETE', APath, nil, [204], AVersion).Free;
end;

end.
