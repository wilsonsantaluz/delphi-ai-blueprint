unit Blueprint.Desktop.Users.Gateway;

// The Users screen's view of the API: /v1/users, plus the role choices it
// needs from /v1/roles (read through its own records, not the Roles screen).

interface

uses
  Blueprint.Desktop.Core.Http,
  Blueprint.Desktop.Core.Paging;

type
  TUserRow = record
    Id: string;
    Login: string;
    DisplayName: string;
    Active: Boolean;
    Version: Integer;
    RoleIds: TArray<string>;
    // Presentation only: filled by the controller, never sent to the API.
    RolesText: string;
  end;

  TUserInput = record
    Login: string;
    DisplayName: string;
    // Empty on update keeps the current password.
    Password: string;
    Active: Boolean;
    RoleIds: TArray<string>;
  end;

  TRoleOption = record
    Id: string;
    Code: string;
    DisplayName: string;
  end;

  IUsersGateway = interface
    ['{2D7E5A93-1B6C-4F08-A2E4-9C3B7D51F6A8}']
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TUserRow>;
    // Every role, ordered by code.
    function RoleOptions: TArray<TRoleOption>;
    function Insert(const AInput: TUserInput): TUserRow;
    function Update(const AId: string; const AInput: TUserInput;
      const AVersion: Integer): TUserRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

  TUsersGateway = class(TInterfacedObject, IUsersGateway)
  private
    FConnection: TApiConnection;
  public
    // AConnection is borrowed.
    constructor Create(const AConnection: TApiConnection);
    function List(const ARequest: TPageRequest; out ATotal: Integer): TArray<TUserRow>;
    function RoleOptions: TArray<TRoleOption>;
    function Insert(const AInput: TUserInput): TUserRow;
    function Update(const AId: string; const AInput: TUserInput;
      const AVersion: Integer): TUserRow;
    procedure Delete(const AId: string; const AVersion: Integer);
  end;

implementation

const
  Path = '/v1/users';

constructor TUsersGateway.Create(const AConnection: TApiConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TUsersGateway.List(const ARequest: TPageRequest;
  out ATotal: Integer): TArray<TUserRow>;
begin
  Result := FConnection.GetPage<TUserRow>(Path, ARequest, ATotal);
end;

function TUsersGateway.RoleOptions: TArray<TRoleOption>;
var
  Page: Integer;
  Total: Integer;
  Items: TArray<TRoleOption>;
begin
  // The API caps page_size at MaxPageSize, so read every page.
  Result := nil;
  Page := 1;
  repeat
    Items := FConnection.GetPage<TRoleOption>('/v1/roles',
      TPageRequest.Make('', 'code', Page, MaxPageSize), Total);
    Result := Result + Items;
    Inc(Page);
  until (Length(Items) = 0) or (Length(Result) >= Total);
end;

function TUsersGateway.Insert(const AInput: TUserInput): TUserRow;
begin
  Result := FConnection.PostRecord<TUserInput, TUserRow>(Path, AInput);
end;

function TUsersGateway.Update(const AId: string; const AInput: TUserInput;
  const AVersion: Integer): TUserRow;
begin
  Result := FConnection.PutRecord<TUserInput, TUserRow>(
    Path + '/' + PathSegment(AId), AInput, AVersion);
end;

procedure TUsersGateway.Delete(const AId: string; const AVersion: Integer);
begin
  FConnection.Delete(Path + '/' + PathSegment(AId), AVersion);
end;

end.
