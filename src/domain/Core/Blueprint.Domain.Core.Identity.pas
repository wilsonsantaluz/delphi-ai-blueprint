unit Blueprint.Domain.Core.Identity;

// The authenticated caller: who it is and which permission codes it holds.
// Permission codes are opaque strings owned by each feature.

interface

type
  TIdentity = record
    UserId: string;
    DisplayName: string;
    Permissions: TArray<string>;
    function IsAuthenticated: Boolean;
    function HasPermission(const ACode: string): Boolean;
  end;

implementation

function TIdentity.IsAuthenticated: Boolean;
begin
  Result := UserId <> '';
end;

function TIdentity.HasPermission(const ACode: string): Boolean;
var
  Code: string;
begin
  for Code in Permissions do
    if Code = ACode then
      Exit(True);
  Result := False;
end;

end.
