unit Blueprint.Domain.Security;

interface

uses System.SysUtils, System.Generics.Collections;

type
  // Minimal permission vocabulary; roles and identity are resolved by an API-scoped policy.
  TPermission = record
    const CustomersRead = 'customers.read';
    const CustomersWrite = 'customers.write';
    const CustomersDelete = 'customers.delete';
    const UsersManage = 'users.manage';
    const RolesManage = 'roles.manage';
    const AuditRead = 'audit.read';
    const LogsRead = 'logs.read';
  end;

  TUserAccount = class
  private
    FId: string;
    FDisplayName: string;
    FActive: Boolean;
  public
    constructor Create(const AId, ADisplayName: string; const AActive: Boolean);
    procedure Rename(const AName: string);
    procedure SetActive(const AActive: Boolean);
    property Id: string read FId;
    property DisplayName: string read FDisplayName;
    property Active: Boolean read FActive;
  end;

implementation

uses Blueprint.Domain.Errors;

constructor TUserAccount.Create(const AId, ADisplayName: string;
  const AActive: Boolean);
begin
  inherited Create;
  if Trim(AId) = '' then
    raise EDomainValidation.Create('User ID is required.');
  FId := AId;
  FActive := AActive;
  Rename(ADisplayName);
end;

procedure TUserAccount.Rename(const AName: string);
begin
  if Trim(AName) = '' then
    raise EDomainValidation.Create('User name is required.');
  FDisplayName := Trim(AName);
end;

procedure TUserAccount.SetActive(const AActive: Boolean);
begin
  FActive := AActive;
end;

end.
