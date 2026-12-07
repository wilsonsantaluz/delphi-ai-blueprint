unit Blueprint.Desktop.Shell.Session;

// Sign-in and sign-out against /v1/auth. A successful sign-in stores the
// bearer token on the shared connection; sign-out clears it even when the API
// cannot be reached.

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Session;

type
  ISessionGateway = interface
    ['{9A4E6C12-B7D3-4F58-8E21-5C0B3A7D9F64}']
    function SignIn(const ALogin, APassword: string): TSessionInfo;
    procedure SignOut;
    function ServerUrl: string;
  end;

  TSessionGateway = class(TInterfacedObject, ISessionGateway)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function SignIn(const ALogin, APassword: string): TSessionInfo;
    procedure SignOut;
    function ServerUrl: string;
  end;

implementation

uses
  System.SysUtils, System.JSON,
  Blueprint.Desktop.Core.Errors,
  Blueprint.Desktop.Core.Records;

type
  TCredentials = record
    Login: string;
    Password: string;
  end;

  TSignedInUser = record
    Id: string;
    DisplayName: string;
    Permissions: TArray<string>;
  end;

constructor TSessionGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TSessionGateway.SignIn(const ALogin, APassword: string): TSessionInfo;
var
  Credentials: TCredentials;
  Body: TJSONObject;
  Reply: TJSONValue;
  Root: TJSONObject;
  User: TSignedInUser;
begin
  Credentials.Login := ALogin;
  Credentials.Password := APassword;
  Body := TJsonRecords.ToJson<TCredentials>(Credentials);
  try
    Reply := FConnection.Send('POST', '/v1/auth/login', Body, [200], 0, False);
  finally
    Body.Free;
  end;
  try
    if not (Reply is TJSONObject) or
       not (TJSONObject(Reply).GetValue('user') is TJSONObject) then
      raise EBlueprintApi.Create(0, 'invalid_response',
        'Login response has no user object.', '');
    Root := TJSONObject(Reply);
    Result.Token := Root.GetValue<string>('token', '');
    Result.ExpiresAt := Root.GetValue<string>('expires_at', '');
    User := TJsonRecords.FromJson<TSignedInUser>(TJSONObject(Root.GetValue('user')));
    Result.UserId := User.Id;
    Result.DisplayName := User.DisplayName;
    Result.Permissions := User.Permissions;
  finally
    Reply.Free;
  end;
  FConnection.Token := Result.Token;
end;

procedure TSessionGateway.SignOut;
begin
  if FConnection.Token = '' then
    Exit;
  try
    FConnection.Send('POST', '/v1/auth/logout', nil, [204]).Free;
  finally
    FConnection.Token := '';
  end;
end;

function TSessionGateway.ServerUrl: string;
begin
  Result := FConnection.BaseUrl;
end;

end.
