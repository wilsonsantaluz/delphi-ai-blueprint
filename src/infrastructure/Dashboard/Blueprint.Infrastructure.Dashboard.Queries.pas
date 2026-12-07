unit Blueprint.Infrastructure.Dashboard.Queries;

interface

uses
  Blueprint.Domain.Dashboard.Counts,
  Blueprint.Infrastructure.Core.Repository;

type
  TDashboardQueries = class(TSqlRepository, IDashboardQueries)
  public
    function Counts: TDashboardCounts;
  end;

implementation

uses
  FireDAC.Comp.Client;

function TDashboardQueries.Counts: TDashboardCounts;
var Q: TFDQuery;
begin
  Q := Query('SELECT (SELECT COUNT(*) FROM CUSTOMERS) AS C, (SELECT COUNT(*) FROM USER_ACCOUNTS) AS U, (SELECT COUNT(*) FROM ROLE_DEFINITIONS) AS R, (SELECT COUNT(*) FROM AUDIT_EVENTS) AS A FROM RDB$DATABASE');
  try Q.Open; Result.Customers := Q.FieldByName('C').AsInteger; Result.Users := Q.FieldByName('U').AsInteger;
    Result.Roles := Q.FieldByName('R').AsInteger; Result.AuditEvents := Q.FieldByName('A').AsInteger
  finally Q.Free end;
end;

end.
