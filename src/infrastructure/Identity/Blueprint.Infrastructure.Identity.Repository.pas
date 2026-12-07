unit Blueprint.Infrastructure.Identity.Repository;

interface

uses
  Blueprint.Domain.Core.Identity,
  Blueprint.Domain.Identity.Sessions,
  Blueprint.Infrastructure.Core.Repository;

type
  TSessionRepository = class(TSqlRepository, ISessionRepository)
  public
    procedure Insert(const TokenHash, UserId: string; const ExpiresAt: TDateTime);
    function Find(const TokenHash: string; const NowUtc: TDateTime; out Identity: TIdentity): Boolean;
    procedure Revoke(const TokenHash: string);
    procedure RevokeUser(const UserId: string);
  end;

implementation

uses
  FireDAC.Comp.Client,
  FireDAC.Stan.Param;

procedure TSessionRepository.Insert(const TokenHash, UserId: string; const ExpiresAt: TDateTime);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO AUTH_SESSIONS (TOKEN_HASH, USER_ID, EXPIRES_AT) VALUES (:hash, :user, :expires)');
  try Q.ParamByName('hash').AsString := TokenHash; Q.ParamByName('user').AsString := UserId;
    Q.ParamByName('expires').AsDateTime := ExpiresAt; Q.ExecSQL
  finally Q.Free end;
end;
function TSessionRepository.Find(const TokenHash: string; const NowUtc: TDateTime; out Identity: TIdentity): Boolean;
var Q: TFDQuery;
begin
  Q := Query('SELECT U.ID, U.DISPLAY_NAME FROM AUTH_SESSIONS S JOIN USER_ACCOUNTS U ON U.ID = S.USER_ID WHERE S.TOKEN_HASH = :hash AND S.REVOKED = 0 AND S.EXPIRES_AT > :now AND U.ACTIVE = 1');
  try Q.ParamByName('hash').AsString := TokenHash; Q.ParamByName('now').AsDateTime := NowUtc; Q.Open;
    Result := not Q.Eof;
    if Result then begin
      Identity.UserId := Q.FieldByName('ID').AsString; Identity.DisplayName := Q.FieldByName('DISPLAY_NAME').AsString;
      Identity.Permissions := Strings('SELECT DISTINCT P.PERMISSION_CODE FROM ROLE_PERMISSIONS P JOIN USER_ROLE_LINKS L ON L.ROLE_ID = P.ROLE_ID WHERE L.USER_ID = :id ORDER BY P.PERMISSION_CODE', Identity.UserId);
    end;
  finally Q.Free end;
end;
procedure TSessionRepository.Revoke(const TokenHash: string);
begin ExecuteId('UPDATE AUTH_SESSIONS SET REVOKED = 1 WHERE TOKEN_HASH = :id', TokenHash) end;
procedure TSessionRepository.RevokeUser(const UserId: string);
begin ExecuteId('UPDATE AUTH_SESSIONS SET REVOKED = 1 WHERE USER_ID = :id', UserId) end;

end.
