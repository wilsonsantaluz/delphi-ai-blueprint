unit Blueprint.Infrastructure.Identity.Passwords;
interface
uses
  System.SysUtils,
  Blueprint.Domain.Identity.Sessions;
type
  TWindowsPasswordService = class(TInterfacedObject, IPasswordService)
  private
    class function Derive(const Password: string; const Salt: TBytes; Iterations: UInt64): TBytes; static;
  public
    function Hash(const Password: string): string;
    function Verify(const Password, StoredHash: string): Boolean;
    function NewToken: string;
    function TokenHash(const Token: string): string;
  end;
implementation
uses System.Hash, System.NetEncoding, Blueprint.Domain.Core.Errors;
// ABI checked against Microsoft bcrypt.h documentation. No crypto implementation vendored.
function BCryptOpenAlgorithmProvider(out Alg: Pointer; Name, AImplementation: PWideChar; Flags: Cardinal): LongInt; stdcall; external 'bcrypt.dll';
function BCryptCloseAlgorithmProvider(Alg: Pointer; Flags: Cardinal): LongInt; stdcall; external 'bcrypt.dll';
function BCryptDeriveKeyPBKDF2(Alg: Pointer; Password: PByte; PasswordSize: Cardinal; Salt: PByte; SaltSize: Cardinal; Iterations: UInt64; Output: PByte; OutputSize, Flags: Cardinal): LongInt; stdcall; external 'bcrypt.dll';
function BCryptGenRandom(Alg: Pointer; Output: PByte; Size, Flags: Cardinal): LongInt; stdcall; external 'bcrypt.dll';
procedure Check(Status: LongInt);
begin if Status < 0 then raise EInvalidOpException.Create('Windows cryptographic provider failed.') end;
function RandomBytes(Count: Integer): TBytes;
begin SetLength(Result, Count); Check(BCryptGenRandom(nil, @Result[0], Count, 2)) end;
class function TWindowsPasswordService.Derive(const Password: string; const Salt: TBytes; Iterations: UInt64): TBytes;
var Alg: Pointer; Bytes: TBytes;
begin
  Bytes := TEncoding.UTF8.GetBytes(Password);
  Check(BCryptOpenAlgorithmProvider(Alg, 'SHA256', nil, 8));
  try
    SetLength(Result, 32);
    Check(BCryptDeriveKeyPBKDF2(Alg, Pointer(Bytes), Length(Bytes), Pointer(Salt), Length(Salt), Iterations, @Result[0], 32, 0));
  finally
    if Length(Bytes) > 0 then FillChar(Bytes[0], Length(Bytes), 0);
    BCryptCloseAlgorithmProvider(Alg, 0);
  end;
end;
function TWindowsPasswordService.Hash(const Password: string): string;
var Salt: TBytes;
begin
  if (Length(Password) < 12) or (Length(Password) > 128) then
    raise EDomainValidation.Create('Password must contain 12..128 characters.');
  Salt := RandomBytes(16);
  Result := 'pbkdf2-sha256$600000$' + TNetEncoding.Base64.EncodeBytesToString(Salt) + '$' +
    TNetEncoding.Base64.EncodeBytesToString(Derive(Password, Salt, 600000));
end;
function TWindowsPasswordService.Verify(const Password, StoredHash: string): Boolean;
var Parts: TArray<string>; Salt, Expected, Actual: TBytes; N, I, Difference: Integer;
begin
  Result := False;
  if (Length(Password) > 128) or (Length(StoredHash) > 255) then Exit;
  Parts := StoredHash.Split(['$']);
  if (Length(Parts) <> 4) or (Parts[0] <> 'pbkdf2-sha256') then Exit;
  if not TryStrToInt(Parts[1], N) or (N < 600000) or (N > 2000000) then Exit;
  try
    Salt := TNetEncoding.Base64.DecodeStringToBytes(Parts[2]);
    Expected := TNetEncoding.Base64.DecodeStringToBytes(Parts[3]);
  except Exit end;
  if (Length(Salt) <> 16) or (Length(Expected) <> 32) then Exit;
  Actual := Derive(Password, Salt, N);
  Difference := 0;
  for I := 0 to 31 do Difference := Difference or (Actual[I] xor Expected[I]);
  Result := Difference = 0;
end;
function TWindowsPasswordService.NewToken: string;
begin Result := THash.DigestAsString(RandomBytes(32)) end;
function TWindowsPasswordService.TokenHash(const Token: string): string;
begin Result := THashSHA2.GetHashString(Token) end;
end.
