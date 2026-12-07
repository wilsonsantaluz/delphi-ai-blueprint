unit Blueprint.Domain.Identity.Sessions;

// Session and credential ports of the Identity feature. Tokens are stored only
// as hashes; IPasswordService owns hashing so no other unit sees a secret.

interface

uses
  Blueprint.Domain.Core.Identity;

type
  ISessionRepository = interface
    ['{BDB27B55-0C70-42E9-905A-24A64B3DE8D3}']
    procedure Insert(const ATokenHash, AUserId: string; const AExpiresAt: TDateTime);
    function Find(const ATokenHash: string; const ANowUtc: TDateTime;
      out AIdentity: TIdentity): Boolean;
    procedure Revoke(const ATokenHash: string);
    procedure RevokeUser(const AUserId: string);
  end;

  IPasswordService = interface
    ['{99FF46F8-3CD1-419A-A41A-82A46D6095C8}']
    function Hash(const APassword: string): string;
    function Verify(const APassword, AStoredHash: string): Boolean;
    function NewToken: string;
    function TokenHash(const AToken: string): string;
  end;

implementation

end.
