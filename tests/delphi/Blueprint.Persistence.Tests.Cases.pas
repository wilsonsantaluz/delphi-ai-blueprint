unit Blueprint.Persistence.Tests.Cases;
interface
uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Customers.Customer,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Infrastructure.Core.Persistence,
  Blueprint.Infrastructure.Customers.Repository;
type
  [TestFixture]
  TPersistenceTests = class
  public
    // Runs every statement once and one thread before the measured tests:
    // FireDAC's driver manager and the RTL thread bookkeeping are process-wide,
    // created on first use and freed at finalization (checked by the runner's
    // ReportMemoryLeaksOnShutdown), so they must not count as per-test leaks.
    [SetupFixture] procedure WarmUpProcessWideState;
    [Test] procedure CommitReadUpdateConflictDelete;
    [Test] procedure RollbackLeavesNoCustomer;
    [Test] procedure ScopeCleanupRollsBack;
    [Test] procedure NestedTransactionRejected;
    [Test] procedure MissingAuditContextRollsBack;
    [Test] procedure CrossThreadAccessRejected;
  end;
implementation
function Scope: TRequestPersistence;
begin Result := TRequestPersistence.Create('BlueprintTests', '123e4567-e89b-42d3-a456-426614174000', '123e4567-e89b-42d3-a456-426614174001') end;
procedure TPersistenceTests.WarmUpProcessWideState;
var S: TRequestPersistence; Keep: IUnitOfWork; R: ICustomerRepository; Worker: TThread; C, Loaded: TCustomer;
begin
  // Exercise every statement once (read, insert, audit, update, delete) and
  // roll back: the measured tests then start with warm driver/metadata caches.
  S := Scope; Keep := S; R := TCustomerRepository.Create(S);
  C := TCustomer.Create(S.NewId, 'Warm-up', '');
  try
    S.BeginTransaction;
    R.Add(C); S.Append('customers.created', 'customers', C.Id);
    Loaded := R.FindById(C.Id);
    try R.UpdateIfVersion(Loaded, 1) finally Loaded.Free end;
    R.DeleteIfVersion(C.Id, 2);
    S.Rollback;
  finally C.Free end;
  Worker := TThread.CreateAnonymousThread(procedure begin end);
  Worker.FreeOnTerminate := False;
  try Worker.Start; Worker.WaitFor finally Worker.Free end;
  R := nil; Keep := nil;
end;
procedure TPersistenceTests.CommitReadUpdateConflictDelete;
var S: TRequestPersistence; Keep: IUnitOfWork; R: ICustomerRepository; C, Loaded: TCustomer; Id: string;
begin
  S := Scope; Keep := S; R := TCustomerRepository.Create(S); Id := S.NewId;
  C := TCustomer.Create(Id, 'O''Brien :id', '');
  try
    S.BeginTransaction; R.Add(C); S.Append('customers.created', 'customers', Id); S.Commit;
    S.BeginTransaction;
    Loaded := R.FindById(Id);
    try
      Assert.IsNotNull(Loaded); Assert.AreEqual(C.Name, Loaded.Name);
      Loaded.Rename('Updated');
      Assert.IsTrue(R.UpdateIfVersion(Loaded, 1));
      Assert.IsFalse(R.UpdateIfVersion(Loaded, 1));
    finally Loaded.Free end;
    S.Commit;
    S.BeginTransaction;
    Loaded := R.FindById(Id);
    try Assert.AreEqual(2, Loaded.Version); Assert.AreEqual('Updated', Loaded.Name)
    finally Loaded.Free end;
    Assert.IsFalse(R.DeleteIfVersion(Id, 1));
    Assert.IsTrue(R.DeleteIfVersion(Id, 2)); S.Commit;
    S.BeginTransaction; Loaded := R.FindById(Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; R := nil; Keep := nil end;
end;
procedure TPersistenceTests.RollbackLeavesNoCustomer;
var S: TRequestPersistence; Keep: IUnitOfWork; R: ICustomerRepository; C, Loaded: TCustomer;
begin
  S := Scope; Keep := S; R := TCustomerRepository.Create(S); C := TCustomer.Create(S.NewId, 'Rollback', '');
  try
    S.BeginTransaction; R.Add(C); S.Rollback;
    S.BeginTransaction; Loaded := R.FindById(C.Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; R := nil; Keep := nil end;
end;
procedure TPersistenceTests.ScopeCleanupRollsBack;
var S: TRequestPersistence; Keep: IUnitOfWork; R: ICustomerRepository; C, Loaded: TCustomer;
begin
  S := Scope; Keep := S; R := TCustomerRepository.Create(S); C := TCustomer.Create(S.NewId, 'Cleanup', '');
  try
    S.BeginTransaction; R.Add(C); R := nil; Keep := nil;
    S := Scope; Keep := S; R := TCustomerRepository.Create(S); S.BeginTransaction; Loaded := R.FindById(C.Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; R := nil; Keep := nil end;
end;
procedure TPersistenceTests.NestedTransactionRejected;
var S: TRequestPersistence; Keep: IUnitOfWork;
begin
  S := Scope; Keep := S;
  S.BeginTransaction;
  Assert.WillRaise(procedure begin S.BeginTransaction end, EInvalidOpException);
  S.Rollback; Keep := nil;
end;
procedure TPersistenceTests.MissingAuditContextRollsBack;
var S: TRequestPersistence; Keep: IUnitOfWork; R: ICustomerRepository; C, Loaded: TCustomer;
begin
  S := TRequestPersistence.Create('BlueprintTests', '', ''); Keep := S; R := TCustomerRepository.Create(S);
  C := TCustomer.Create(S.NewId, 'Audit rollback', '');
  try
    S.BeginTransaction; R.Add(C);
    Assert.WillRaise(procedure begin S.Append('customers.created', 'customers', C.Id) end, EInvalidOpException);
    S.Rollback; S.BeginTransaction; Loaded := R.FindById(C.Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; R := nil; Keep := nil end;
end;
procedure TPersistenceTests.CrossThreadAccessRejected;
var S: TRequestPersistence; Keep: IUnitOfWork; Worker: TThread; Rejected: Boolean;
begin
  S := Scope; Keep := S; Rejected := False;
  Worker := TThread.CreateAnonymousThread(procedure
    begin
      try S.BeginTransaction
      except on E: EInvalidOpException do Rejected := True end;
    end);
  Worker.FreeOnTerminate := False;
  try Worker.Start; Worker.WaitFor; Assert.IsTrue(Rejected)
  finally Worker.Free; Keep := nil end;
end;
initialization
  TDUnitX.RegisterTestFixture(TPersistenceTests);
end.
