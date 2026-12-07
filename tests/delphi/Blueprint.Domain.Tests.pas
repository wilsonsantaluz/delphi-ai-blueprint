unit Blueprint.Domain.Tests;

interface

uses DUnitX.TestFramework, Blueprint.Domain.Customers.Customer;

type
  [TestFixture]
  TCustomerDomainTests = class
  public
    [Test] procedure AcceptsValidCustomer;
    [Test] procedure RejectsBlankName;
    [Test] procedure RejectsInvalidEmail;
    [Test] procedure RejectsNonIncreasingVersion;
    [Test] procedure AllowsChangingCustomer;
    [Test] procedure RejectsMalformedUuid;
    [Test] procedure RejectsWrongLengthUuid;
  end;

  [TestFixture]
  TPageQueryTests = class
  public
    [Test] procedure AcceptsSortFieldAndDirection;
    [Test] procedure RejectsInvalidSortToken;
  end;

implementation

uses
  System.SysUtils,
  Blueprint.Domain.Core.Errors,
  Blueprint.Domain.Core.Paging;

const
  ExampleId = '123e4567-e89b-42d3-a456-426614174000';

procedure TCustomerDomainTests.AcceptsValidCustomer;
var C: TCustomer;
begin
  C := TCustomer.Create(ExampleId, '  Ada  ', 'ada@example.org');
  try
    Assert.AreEqual('Ada', C.Name);
    Assert.AreEqual(1, C.Version);
  finally C.Free end;
end;

procedure TCustomerDomainTests.RejectsBlankName;
var C: TCustomer; Raised: Boolean;
begin
  Raised := False;
  C := nil;
  try
    C := TCustomer.Create(ExampleId, ' ', '');
  except on E: EDomainValidation do Raised := True end;
  C.Free;
  Assert.IsTrue(Raised);
end;

procedure TCustomerDomainTests.RejectsInvalidEmail;
var C: TCustomer; Raised: Boolean;
begin
  Raised := False;
  C := nil;
  try
    C := TCustomer.Create(ExampleId, 'Ada', 'not-an-email');
  except on E: EDomainValidation do Raised := True end;
  C.Free;
  Assert.IsTrue(Raised);
end;

procedure TCustomerDomainTests.RejectsNonIncreasingVersion;
var C: TCustomer; Raised: Boolean;
begin
  C := TCustomer.Create(ExampleId, 'Ada', '');
  try
    Raised := False;
    try C.MarkPersistedVersion(1)
    except on E: EDomainValidation do Raised := True end;
    Assert.IsTrue(Raised);
  finally C.Free end;
end;

procedure TCustomerDomainTests.AllowsChangingCustomer;
var C: TCustomer;
begin
  C := TCustomer.Create(ExampleId, 'Ada', '');
  try
    C.Rename('Ada Lovelace');
    C.ChangeEmail('ada@example.org');
    C.MarkPersistedVersion(2);
    Assert.AreEqual('Ada Lovelace', C.Name);
    Assert.AreEqual(2, C.Version);
  finally C.Free end;
end;

procedure TCustomerDomainTests.RejectsMalformedUuid;
begin
  Assert.WillRaise(procedure
    var C: TCustomer;
    begin
      C := TCustomer.Create('zzze4567-e89b-42d3-a456-426614174000', 'Ada', '');
      C.Free;
    end, EDomainValidation);
end;

procedure TCustomerDomainTests.RejectsWrongLengthUuid;
begin
  Assert.WillRaise(procedure
    var C: TCustomer;
    begin
      C := TCustomer.Create('{123e4567-e89b-42d3-a456-426614174000}', 'Ada', '');
      C.Free;
    end, EDomainValidation);
end;

function SortRejected(const ASort: string): Boolean;
var Q: TPageQuery;
begin
  Q.Page := 1;
  Q.PageSize := 20;
  Q.Search := '';
  Q.Sort := ASort;
  try
    Q.Validate;
    Result := False;
  except
    on E: EDomainValidation do Result := True;
  end;
end;

procedure TPageQueryTests.AcceptsSortFieldAndDirection;
begin
  Assert.IsFalse(SortRejected(''));
  Assert.IsFalse(SortRejected('name'));
  Assert.IsFalse(SortRejected('-occurred_at'));
  Assert.IsFalse(SortRejected('FIELD_1'));
end;

procedure TPageQueryTests.RejectsInvalidSortToken;
begin
  Assert.IsTrue(SortRejected('-'));
  Assert.IsTrue(SortRejected('1name'));
  Assert.IsTrue(SortRejected('name;drop'));
  Assert.IsTrue(SortRejected('name desc'));
  Assert.IsTrue(SortRejected(StringOfChar('a', 41)));
end;

initialization
  TDUnitX.RegisterTestFixture(TCustomerDomainTests);
  TDUnitX.RegisterTestFixture(TPageQueryTests);

end.
