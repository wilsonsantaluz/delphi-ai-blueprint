unit Blueprint.Application.Identity.Types;

// Transport-neutral inputs and results for authentication use cases.

interface

uses
  Blueprint.Domain.Core.Identity;

type
  TLoginInput = record
    Login: string;
    Password: string;
  end;

  TLoginResult = record
    Token: string;
    ExpiresAt: TDateTime;
    Identity: TIdentity;
  end;

implementation

end.
