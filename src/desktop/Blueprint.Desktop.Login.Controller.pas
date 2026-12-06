unit Blueprint.Desktop.Login.Controller;

// Screen controller for the login screen. The form only collects credentials
// and renders state; this class talks to the API and translates failures.

interface

uses
  Blueprint.Desktop.Api;

type
  TLoginController = class
  private
    FApi: TBlueprintApiClient;
  public
    constructor Create(const AApi: TBlueprintApiClient);
    function SignIn(const ALogin, APassword: string; out ASession: TSessionInfo;
      out AError: string): Boolean;
  end;

implementation

uses
  System.SysUtils;

constructor TLoginController.Create(const AApi: TBlueprintApiClient);
begin
  inherited Create;
  FApi := AApi;
end;

function TLoginController.SignIn(const ALogin, APassword: string;
  out ASession: TSessionInfo; out AError: string): Boolean;
begin
  AError := '';
  if Trim(ALogin) = '' then
  begin
    AError := 'Enter your login.';
    Exit(False);
  end;
  if APassword = '' then
  begin
    AError := 'Enter your password.';
    Exit(False);
  end;
  try
    ASession := FApi.Login(Trim(ALogin), APassword);
    Result := True;
  except
    on E: EBlueprintApi do
    begin
      AError := E.Message;
      Result := False;
    end;
    on E: Exception do
    begin
      AError := 'Cannot reach the API at ' + FApi.BaseUrl + '. ' + E.Message;
      Result := False;
    end;
  end;
end;

end.
