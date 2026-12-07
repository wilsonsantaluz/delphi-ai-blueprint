unit Blueprint.Desktop.Shell.Login.Controller;

// Sign-in state for the login dialog: input checks and the user-facing error.
// API calls go through ISessionGateway (testable without HTTP).

interface

uses
  Blueprint.Desktop.Core.Session,
  Blueprint.Desktop.Shell.Session;

type
  TLoginController = class
  private
    FGateway: ISessionGateway;
  public
    constructor Create(const AGateway: ISessionGateway);
    function SignIn(const ALogin, APassword: string; out ASession: TSessionInfo;
      out AError: string): Boolean;
    function ServerUrl: string;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Desktop.Core.Errors;

constructor TLoginController.Create(const AGateway: ISessionGateway);
begin
  inherited Create;
  if AGateway = nil then
    raise EArgumentNilException.Create('Session gateway is required.');
  FGateway := AGateway;
end;

function TLoginController.SignIn(const ALogin, APassword: string;
  out ASession: TSessionInfo; out AError: string): Boolean;
begin
  AError := '';
  ASession := Default(TSessionInfo);
  if Trim(ALogin) = '' then
    AError := 'Enter your login.'
  else if APassword = '' then
    AError := 'Enter your password.'
  else
    try
      ASession := FGateway.SignIn(Trim(ALogin), APassword);
    except
      on E: EBlueprintApi do
        AError := E.Message;
      on E: Exception do
        AError := 'Cannot reach the API at ' + FGateway.ServerUrl + '. ' + E.Message;
    end;
  Result := AError = '';
end;

function TLoginController.ServerUrl: string;
begin
  Result := FGateway.ServerUrl;
end;

end.
