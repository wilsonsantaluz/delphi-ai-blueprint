unit Blueprint.Desktop.Core.Session;

// The signed-in session as returned by the API. Permission checks here only
// shape the UI (menus, buttons); the API enforces every permission again.

interface

type
  TSessionInfo = record
    Token: string;
    UserId: string;
    DisplayName: string;
    ExpiresAt: string;
    Permissions: TArray<string>;
    // An empty code means "no permission required".
    function HasPermission(const ACode: string): Boolean;
  end;

implementation

uses
  System.SysUtils;

function TSessionInfo.HasPermission(const ACode: string): Boolean;
var
  Value: string;
begin
  if ACode = '' then
    Exit(True);
  for Value in Permissions do
    if SameText(Value, ACode) then
      Exit(True);
  Result := False;
end;

end.
