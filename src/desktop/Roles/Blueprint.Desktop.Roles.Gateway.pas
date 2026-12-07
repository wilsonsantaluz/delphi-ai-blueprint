unit Blueprint.Desktop.Roles.Gateway;

// The Roles screen's view of the API: /v1/roles and the permission catalog
// at /v1/permissions.

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Paging;

type
  TRoleRow = record
    Id: string;
    Code: string;
    DisplayName: string;
    Version: Integer;
    Permissions: TArray<string>;
    // Presentation only: filled by the controller, never sent to the API.
    PermissionsText: string;
  end;

  TRoleInput = record
    Code: string;
    DisplayName: string;
    Permissions: TArray<string>;
  end;

  TPermissionCatalog = record
    Permissions: TArray<string>;
  end;

  IRolesGateway = interface
    ['{A6C41E28-93D7-4B5A-8F02-6E1D9B7C3A54}']
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TRoleRow>;
    function PermissionCatalog: TArray<string>;
    function Insert(const AInput: TRoleInput): TRoleRow;
    function Update(const AId: string; const AInput: TRoleInput;
      const AVersion: Integer): TRoleRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

  TRolesGateway = class(TInterfacedObject, IRolesGateway)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TRoleRow>;
    function PermissionCatalog: TArray<string>;
    function Insert(const AInput: TRoleInput): TRoleRow;
    function Update(const AId: string; const AInput: TRoleInput;
      const AVersion: Integer): TRoleRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

implementation

const
  Path = '/v1/roles';

constructor TRolesGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TRolesGateway.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TRoleRow>;
begin
  Result := FConnection.GetPage<TRoleRow>(Path, ARequest, ATotal);
end;

function TRolesGateway.PermissionCatalog: TArray<string>;
begin
  Result := FConnection.GetRecord<TPermissionCatalog>('/v1/permissions').Permissions;
end;

function TRolesGateway.Insert(const AInput: TRoleInput): TRoleRow;
begin
  Result := FConnection.PostRecord<TRoleInput, TRoleRow>(Path, AInput);
end;

function TRolesGateway.Update(const AId: string; const AInput: TRoleInput;
  const AVersion: Integer): TRoleRow;
begin
  Result := FConnection.PutRecord<TRoleInput, TRoleRow>(
    Path + '/' + PathSegment(AId), AInput, AVersion);
end;

procedure TRolesGateway.Delete(const AId: string; const AVersion: Integer);
begin
  FConnection.Delete(Path + '/' + PathSegment(AId), AVersion);
end;

end.
