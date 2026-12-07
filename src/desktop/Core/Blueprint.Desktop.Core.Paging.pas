unit Blueprint.Desktop.Core.Paging;

// Generic list request shared by gateways, controllers and the grid loader.

interface

type
  TPageRequest = record
    Search: string;
    // Field name, '-' prefix for descending; empty for the API default.
    Sort: string;
    // 1-based.
    Page: Integer;
    PageSize: Integer;
    class function Make(const ASearch, ASort: string;
      const APage, APageSize: Integer): TPageRequest; static;
  end;

const
  // The API rejects larger pages (TPageQuery.Validate).
  MaxPageSize = 100;

implementation

class function TPageRequest.Make(const ASearch, ASort: string;
  const APage, APageSize: Integer): TPageRequest;
begin
  Result.Search := ASearch;
  Result.Sort := ASort;
  Result.Page := APage;
  Result.PageSize := APageSize;
end;

end.
