unit Blueprint.Application.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Core.Audit,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Domain.Customers.Customer,
  Blueprint.Application.Core.Authorization,
  Blueprint.Application.Customers.Types,
  Blueprint.Application.Customers.CreateCustomer,
  Blueprint.Application.Customers.UpdateCustomer,
  Blueprint.Application.Customers.DeleteCustomer;

type
  // A transaction-aware fake: staged state/audit are published only on commit.
  TRequestFake = class(TInterfacedObject, ICustomerRepository, IUnitOfWork,
    IIdGenerator, IIdentityPolicy, IAuditWriter)
  public
    Name, StagedName, Events, StagedEvents, Permission: string;
    Version, StagedVersion, Begins, Commits, Rollbacks, Writes: Integer;
    Active, Denied, FailAudit, Race: Boolean;
    function FindById(const AId: string): TCustomer;
    procedure Add(const ACustomer: TCustomer);
    function UpdateIfVersion(const ACustomer: TCustomer; const AExpectedVersion: Integer): Boolean;
    function DeleteIfVersion(const AId: string; const AExpectedVersion: Integer): Boolean;
    procedure BeginTransaction;
    procedure Commit;
    procedure Rollback;
    function NewId: string;
    function UserId: string;
    function IsAuthenticated: Boolean;
    procedure Require(const APermission: string);
    procedure Append(const AAction, AEntityType, AEntityId: string);
  end;

  [TestFixture]
  TCustomersApplicationTests = class
  private
    F: TRequestFake;
    FKeepAlive: IUnitOfWork;
    FCreate: TCreateCustomer;
    FUpdate: TUpdateCustomer;
    FDelete: TDeleteCustomer;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure CreateCommitsCustomerAndAudit;
    [Test] procedure InvalidCreateNeverBegins;
    [Test] procedure DeniedWriteNeverBegins;
    [Test] procedure UpdateIncrementsVersion;
    [Test] procedure StaleVersionRollsBack;
    [Test] procedure ConcurrentWriteRollsBack;
    [Test] procedure MissingCustomerRollsBack;
    [Test] procedure AuditFailureRollsBackCustomer;
    [Test] procedure DeleteCommitsAndUsesDeletePermission;
    [Test] procedure DeleteMissingCustomerRollsBack;
    [Test] procedure DeleteStaleVersionRollsBack;
    [Test] procedure MissingVersionNeverBegins;
    [Test] procedure RequestScopesAreIndependent;
  end;

implementation

uses Blueprint.Domain.Core.Errors;

const Id = '123e4567-e89b-42d3-a456-426614174000';

function TRequestFake.NewId: string;
begin Result := Id end;
function TRequestFake.UserId: string;
begin Result := 'test-actor' end;
function TRequestFake.IsAuthenticated: Boolean;
begin Result := True end;
procedure TRequestFake.Require(const APermission: string);
begin
  Permission := APermission;
  if Denied then raise EPermissionDenied.Create('Denied');
end;
procedure TRequestFake.BeginTransaction;
begin
  if Active then raise Exception.Create('Nested transaction');
  Active := True; Inc(Begins);
  StagedName := Name; StagedVersion := Version; StagedEvents := Events;
end;
procedure TRequestFake.Commit;
begin
  if not Active then raise Exception.Create('No transaction');
  Name := StagedName; Version := StagedVersion; Events := StagedEvents;
  Active := False; Inc(Commits);
end;
procedure TRequestFake.Rollback;
begin Active := False; Inc(Rollbacks) end;
function TRequestFake.FindById(const AId: string): TCustomer;
begin
  Result := nil;
  if StagedVersion > 0 then Result := TCustomer.Create(AId, StagedName, '', StagedVersion);
end;
procedure TRequestFake.Add(const ACustomer: TCustomer);
begin
  Assert.IsTrue(Active); Inc(Writes);
  StagedName := ACustomer.Name; StagedVersion := ACustomer.Version;
end;
function TRequestFake.UpdateIfVersion(const ACustomer: TCustomer; const AExpectedVersion: Integer): Boolean;
begin
  Assert.IsTrue(Active);
  Result := not Race and (StagedVersion = AExpectedVersion);
  if Result then begin Inc(Writes); StagedName := ACustomer.Name; Inc(StagedVersion) end;
end;
function TRequestFake.DeleteIfVersion(const AId: string; const AExpectedVersion: Integer): Boolean;
begin
  Assert.IsTrue(Active);
  Result := (StagedVersion > 0) and (StagedVersion = AExpectedVersion);
  if Result then begin Inc(Writes); StagedVersion := 0; StagedName := '' end;
end;
procedure TRequestFake.Append(const AAction, AEntityType, AEntityId: string);
begin
  Assert.IsTrue(Active);
  Assert.AreEqual(Id, AEntityId);
  if FailAudit then raise Exception.Create('Audit unavailable');
  StagedEvents := AAction;
end;
procedure TCustomersApplicationTests.Setup;
begin
  F := TRequestFake.Create; FKeepAlive := F;
  FCreate := TCreateCustomer.Create(F, F, F, F, F);
  FUpdate := TUpdateCustomer.Create(F, F, F, F);
  FDelete := TDeleteCustomer.Create(F, F, F, F);
end;
procedure TCustomersApplicationTests.TearDown;
begin
  FDelete.Free; FUpdate.Free; FCreate.Free;
  FKeepAlive := nil;
end;
function CreateInput(const AName, AEmail: string): TCreateCustomerInput;
begin
  Result.Name := AName; Result.Email := AEmail;
end;
function UpdateInput(const AName, AEmail: string; const AVersion: Integer): TUpdateCustomerInput;
begin
  Result.Id := Id; Result.Name := AName; Result.Email := AEmail;
  Result.ExpectedVersion := AVersion;
end;
function DeleteInput(const AVersion: Integer): TDeleteCustomerInput;
begin
  Result.Id := Id; Result.ExpectedVersion := AVersion;
end;
procedure TCustomersApplicationTests.CreateCommitsCustomerAndAudit;
var R: TCustomerResult;
begin
  R := FCreate.Execute(CreateInput('Ada', ''));
  Assert.AreEqual(Id, R.Id); Assert.AreEqual(1, R.Version);
  Assert.AreEqual('Ada', F.Name); Assert.AreEqual('customers.created', F.Events);
  Assert.AreEqual(1, F.Commits); Assert.AreEqual(0, F.Rollbacks);
end;
procedure TCustomersApplicationTests.InvalidCreateNeverBegins;
begin
  Assert.WillRaise(procedure begin FCreate.Execute(CreateInput(' ', '')) end, EDomainValidation);
  Assert.AreEqual(0, F.Begins); Assert.AreEqual(0, F.Writes);
end;
procedure TCustomersApplicationTests.DeniedWriteNeverBegins;
begin
  F.Denied := True;
  Assert.WillRaise(procedure begin FCreate.Execute(CreateInput('Ada', '')) end, EPermissionDenied);
  Assert.WillRaise(procedure begin FUpdate.Execute(UpdateInput('Ada', '', 1)) end, EPermissionDenied);
  Assert.WillRaise(procedure begin FDelete.Execute(DeleteInput(1)) end, EPermissionDenied);
  Assert.AreEqual(0, F.Begins); Assert.AreEqual(0, F.Writes);
end;
procedure TCustomersApplicationTests.UpdateIncrementsVersion;
var R: TCustomerResult;
begin
  F.Name := 'Ada'; F.Version := 1;
  R := FUpdate.Execute(UpdateInput('Grace', '', 1));
  Assert.AreEqual(2, R.Version); Assert.AreEqual(2, F.Version);
  Assert.AreEqual('Grace', F.Name); Assert.AreEqual('customers.updated', F.Events);
  Assert.AreEqual(1, F.Commits);
end;
procedure TCustomersApplicationTests.StaleVersionRollsBack;
begin
  F.Name := 'Ada'; F.Version := 2;
  Assert.WillRaise(procedure begin FUpdate.Execute(UpdateInput('Grace', '', 1)) end, EVersionConflict);
  Assert.AreEqual(1, F.Rollbacks); Assert.AreEqual(0, F.Writes);
  Assert.AreEqual('Ada', F.Name);
end;
procedure TCustomersApplicationTests.ConcurrentWriteRollsBack;
begin
  F.Name := 'Ada'; F.Version := 1; F.Race := True;
  Assert.WillRaise(procedure begin FUpdate.Execute(UpdateInput('Grace', '', 1)) end, EVersionConflict);
  Assert.AreEqual(1, F.Rollbacks); Assert.AreEqual(1, F.Version);
end;
procedure TCustomersApplicationTests.MissingCustomerRollsBack;
begin
  Assert.WillRaise(procedure begin FUpdate.Execute(UpdateInput('Grace', '', 1)) end, ENotFound);
  Assert.AreEqual(1, F.Rollbacks); Assert.AreEqual(0, F.Commits);
end;
procedure TCustomersApplicationTests.AuditFailureRollsBackCustomer;
begin
  F.FailAudit := True;
  Assert.WillRaise(procedure begin FCreate.Execute(CreateInput('Ada', '')) end, Exception);
  Assert.AreEqual(0, F.Version); Assert.AreEqual('', F.Events);
  Assert.AreEqual(1, F.Rollbacks); Assert.AreEqual(0, F.Commits);
end;
procedure TCustomersApplicationTests.DeleteCommitsAndUsesDeletePermission;
begin
  F.Name := 'Ada'; F.Version := 1;
  FDelete.Execute(DeleteInput(1));
  Assert.AreEqual('customers.delete', F.Permission);
  Assert.AreEqual('customers.deleted', F.Events); Assert.AreEqual(0, F.Version);
  Assert.AreEqual(1, F.Commits);
end;
procedure TCustomersApplicationTests.MissingVersionNeverBegins;
begin
  Assert.WillRaise(procedure begin FUpdate.Execute(UpdateInput('Ada', '', 0)) end, EDomainValidation);
  Assert.WillRaise(procedure begin FDelete.Execute(DeleteInput(0)) end, EDomainValidation);
  Assert.AreEqual(0, F.Begins);
end;
procedure TCustomersApplicationTests.DeleteMissingCustomerRollsBack;
begin
  Assert.WillRaise(procedure begin FDelete.Execute(DeleteInput(1)) end, ENotFound);
  Assert.AreEqual(1, F.Rollbacks); Assert.AreEqual(0, F.Writes);
end;
procedure TCustomersApplicationTests.DeleteStaleVersionRollsBack;
begin
  F.Name := 'Ada'; F.Version := 2;
  Assert.WillRaise(procedure begin FDelete.Execute(DeleteInput(1)) end, EVersionConflict);
  Assert.AreEqual(1, F.Rollbacks); Assert.AreEqual(0, F.Writes);
end;
procedure TCustomersApplicationTests.RequestScopesAreIndependent;
var Other: TRequestFake; Keep: IUnitOfWork;
  OtherCreate: TCreateCustomer;
begin
  Other := TRequestFake.Create; Keep := Other;
  OtherCreate := TCreateCustomer.Create(Other, Other, Other, Other, Other);
  try
    FCreate.Execute(CreateInput('Ada', '')); Other.FailAudit := True;
    Assert.WillRaise(procedure begin OtherCreate.Execute(CreateInput('Grace', '')) end, Exception);
    Assert.AreEqual('Ada', F.Name); Assert.AreEqual(1, F.Commits);
    Assert.AreEqual(0, Other.Version); Assert.AreEqual(1, Other.Rollbacks);
  finally OtherCreate.Free; Keep := nil end;
end;

initialization
  TDUnitX.RegisterTestFixture(TCustomersApplicationTests);
end.
