unit Blueprint.Domain.Core.Paging;

// Generic list query and page. The sort syntax is validated here; each
// repository decides which field names it accepts (whitelist).

interface

type
  TPageQuery = record
    Search: string;
    Sort: string;
    Page: Integer;
    PageSize: Integer;
    procedure Validate;
  end;

  TPage<T> = record
    Items: TArray<T>;
    Total: Integer;
    class function Create(const AItems: TArray<T>; const ATotal: Integer): TPage<T>; static;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors;

procedure TPageQuery.Validate;
var
  Spec: string;
  I: Integer;
begin
  if (Page < 1) or (Page > 100000) or (PageSize < 1) or (PageSize > 100) or
     (Length(Search) > 120) then
    raise EDomainValidation.Create('Invalid paging or search; page_size must be 1..100.');
  Spec := Sort;
  if Spec = '' then
    Exit;
  if Spec[1] = '-' then
    Spec := Copy(Spec, 2, MaxInt);
  if (Spec = '') or (Length(Spec) > 40) or not CharInSet(Spec[1], ['a'..'z', 'A'..'Z']) then
    raise EDomainValidation.Create('Sort must be a field name, optionally prefixed with "-".');
  for I := 2 to Length(Spec) do
    if not CharInSet(Spec[I], ['a'..'z', 'A'..'Z', '0'..'9', '_']) then
      raise EDomainValidation.Create('Sort must be a field name, optionally prefixed with "-".');
end;

class function TPage<T>.Create(const AItems: TArray<T>; const ATotal: Integer): TPage<T>;
begin
  Result.Items := AItems;
  Result.Total := ATotal;
end;

end.
