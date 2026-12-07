unit Blueprint.Domain.Customers.Customer;

interface

uses System.SysUtils, Blueprint.Domain.Core.Errors;

type
  // Pure domain entity. It is NOT a Trysil or FireDAC record.
  TCustomer = class
  private
    FId: string;
    FName: string;
    FEmail: string;
    FVersion: Integer;
    class function CheckName(const AValue: string): string; static;
    class function CheckEmail(const AValue: string): string; static;
  public
    constructor Create(const AId, AName, AEmail: string; const AVersion: Integer = 1);
    procedure Rename(const AName: string);
    procedure ChangeEmail(const AEmail: string);
    procedure MarkPersistedVersion(const AVersion: Integer);
    property Id: string read FId;
    property Name: string read FName;
    property Email: string read FEmail;
    property Version: Integer read FVersion;
  end;

implementation

class function TCustomer.CheckName(const AValue: string): string;
begin
  Result := Trim(AValue);
  if Result = '' then
    raise EDomainValidation.Create('Customer name is required.');
  if Length(Result) > 120 then
    raise EDomainValidation.Create('Customer name cannot exceed 120 characters.');
end;

class function TCustomer.CheckEmail(const AValue: string): string;
begin
  Result := Trim(AValue);
  if Result = '' then
    Exit;
  if (Length(Result) > 254) or (Pos('@', Result) <= 1) or
     (Pos(' ', Result) <> 0) or (Result[Length(Result)] = '@') then
    raise EDomainValidation.Create('Invalid email address.');
  // Deliberately basic syntax: authoritative uniqueness belongs to persistence.
end;

constructor TCustomer.Create(const AId, AName, AEmail: string; const AVersion: Integer);
var
  ParsedId: TGUID;
begin
  inherited Create;
  if Length(AId) <> 36 then
    raise EDomainValidation.Create('Customer ID must be a UUID.');
  try
    ParsedId := StringToGUID('{' + AId + '}');
  except
    on E: EConvertError do
      raise EDomainValidation.Create('Customer ID must be a UUID.');
  end;
  if AVersion < 1 then
    raise EDomainValidation.Create('Customer version must be positive.');
  FId := LowerCase(AId);
  FName := CheckName(AName);
  FEmail := CheckEmail(AEmail);
  FVersion := AVersion;
end;

procedure TCustomer.Rename(const AName: string);
begin
  FName := CheckName(AName);
end;

procedure TCustomer.ChangeEmail(const AEmail: string);
begin
  FEmail := CheckEmail(AEmail);
end;

procedure TCustomer.MarkPersistedVersion(const AVersion: Integer);
begin
  if AVersion <= FVersion then
    raise EDomainValidation.Create('Persisted version must increase.');
  FVersion := AVersion;
end;

end.
