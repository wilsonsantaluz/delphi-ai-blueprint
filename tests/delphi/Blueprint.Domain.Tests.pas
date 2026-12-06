unit Blueprint.Domain.Tests;

interface

uses DUnitX.TestFramework, Blueprint.Domain.Entities.Customer;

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

implementation

uses System.SysUtils, Blueprint.Domain.Errors;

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

initialization
  TDUnitX.RegisterTestFixture(TCustomerDomainTests);

end.
