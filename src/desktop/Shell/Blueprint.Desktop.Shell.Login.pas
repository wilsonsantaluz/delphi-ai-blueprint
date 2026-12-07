unit Blueprint.Desktop.Shell.Login;

// Sign-in dialog: passive view over TLoginController.

interface

uses
  System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  RhemaVCL.Controls,
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Session,
  Blueprint.Desktop.Shell.Login.Controller;

type
  TLoginForm = class(TForm)
    BrandCard: TRhemCard;
    BrandUsers: TLabel;
    BrandAudit: TLabel;
    BrandSessions: TLabel;
    Card: TRhemCard;
    FieldLogin: TRhemFormField;
    EditLogin: TEdit;
    FieldPassword: TRhemFormField;
    EditPassword: TEdit;
    ErrorBadge: TRhemStatusIndicator;
    ButtonSignIn: TRhemButton;
    ServerLabel: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure SignInClick(Sender: TObject);
  private
    FController: TLoginController;
    FSession: TSessionInfo;
    FBusy: Boolean;
    procedure SignIn;
    procedure ShowError(const AMessage: string);
  public
    destructor Destroy; override;
    procedure Configure(const AConnection: TApiConnection);
    property Session: TSessionInfo read FSession;
  end;

// AConnection is borrowed; on success it carries the new session token.
function ShowLoginDialog(const AConnection: TApiConnection;
  out ASession: TSessionInfo): Boolean;

implementation

{$R *.dfm}

uses
  Blueprint.Desktop.Core.NativeTheme,
  System.SysUtils, System.UITypes, Winapi.Windows, Vcl.Graphics, RhemaVCL.Theme,
  Blueprint.Desktop.Shell.Session;

function ShowLoginDialog(const AConnection: TApiConnection;
  out ASession: TSessionInfo): Boolean;
var
  Form: TLoginForm;
begin
  Form := TLoginForm.Create(nil);
  try
    Form.Configure(AConnection);
    Result := Form.ShowModal = mrOk;
    if Result then ASession := Form.Session;
  finally
    Form.Free;
  end;
end;

destructor TLoginForm.Destroy;
begin
  // The screen owns its controller (MEMORY-MANAGEMENT rule 1).
  FreeAndNil(FController);
  inherited;
end;

procedure TLoginForm.Configure(const AConnection: TApiConnection);
begin
  FreeAndNil(FController); // re-binding must not orphan the previous one
  FController := TLoginController.Create(TSessionGateway.Create(AConnection));
  ServerLabel.Caption := 'API: ' + FController.ServerUrl;
end;

procedure TLoginForm.FormCreate(Sender: TObject);
begin
  Color := TRhemTheme.Tokens.Background;
  ErrorBadge.Visible := False;
  ErrorBadge.Tone := rtDanger;
  ErrorBadge.Style := ssPill;
  ThemeLabel(BrandUsers);
  ThemeLabel(BrandAudit);
  ThemeLabel(BrandSessions);
  ThemeLabel(ServerLabel);
  ActiveControl := EditLogin;
end;

procedure TLoginForm.FormShow(Sender: TObject);
begin
  EditLogin.SetFocus;
end;

procedure TLoginForm.ShowError(const AMessage: string);
begin
  ErrorBadge.Caption := AMessage;
  ErrorBadge.Visible := AMessage <> '';
end;

procedure TLoginForm.SignInClick(Sender: TObject);
begin
  SignIn;
end;

procedure TLoginForm.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    SignIn;
  end
  else if Key = VK_ESCAPE then
  begin
    Key := 0;
    ModalResult := mrCancel;
  end;
end;

procedure TLoginForm.SignIn;
var
  Error: string;
begin
  if FBusy or (FController = nil) then Exit;
  FBusy := True;
  ButtonSignIn.Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    ShowError('');
    if FController.SignIn(EditLogin.Text, EditPassword.Text, FSession, Error) then
      ModalResult := mrOk
    else
      ShowError(Error);
  finally
    Screen.Cursor := crDefault;
    ButtonSignIn.Enabled := True;
    FBusy := False;
  end;
end;

end.
