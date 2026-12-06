unit Blueprint.Persistence.Tests.Cases;
interface
uses System.SysUtils, System.Classes, DUnitX.TestFramework, Blueprint.Domain.Ports,
  Blueprint.Domain.Entities.Customer, Blueprint.Infrastructure.Persistence;
type
  [TestFixture]
  TPersistenceTests = class
  public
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
procedure TPersistenceTests.CommitReadUpdateConflictDelete;
var S: TRequestPersistence; Keep: IUnitOfWork; C, Loaded: TCustomer; Id: string;
begin
  S := Scope; Keep := S; Id := S.NewId;
  C := TCustomer.Create(Id, 'O''Brien :id', '');
  try
    S.BeginTransaction; S.Add(C); S.Append('customers.created', Id); S.Commit;
    S.BeginTransaction;
    Loaded := S.FindById(Id);
    try
      Assert.IsNotNull(Loaded); Assert.AreEqual(C.Name, Loaded.Name);
      Loaded.Rename('Updated');
      Assert.IsTrue(S.UpdateIfVersion(Loaded, 1));
      Assert.IsFalse(S.UpdateIfVersion(Loaded, 1));
    finally Loaded.Free end;
    S.Commit;
    S.BeginTransaction;
    Loaded := S.FindById(Id);
    try Assert.AreEqual(2, Loaded.Version); Assert.AreEqual('Updated', Loaded.Name)
    finally Loaded.Free end;
    Assert.IsFalse(S.DeleteIfVersion(Id, 1));
    Assert.IsTrue(S.DeleteIfVersion(Id, 2)); S.Commit;
    S.BeginTransaction; Loaded := S.FindById(Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; Keep := nil end;
end;
procedure TPersistenceTests.RollbackLeavesNoCustomer;
var S: TRequestPersistence; Keep: IUnitOfWork; C, Loaded: TCustomer;
begin
  S := Scope; Keep := S; C := TCustomer.Create(S.NewId, 'Rollback', '');
  try
    S.BeginTransaction; S.Add(C); S.Rollback;
    S.BeginTransaction; Loaded := S.FindById(C.Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; Keep := nil end;
end;
procedure TPersistenceTests.ScopeCleanupRollsBack;
var S: TRequestPersistence; Keep: IUnitOfWork; C, Loaded: TCustomer;
begin
  S := Scope; Keep := S; C := TCustomer.Create(S.NewId, 'Cleanup', '');
  try
    S.BeginTransaction; S.Add(C); Keep := nil;
    S := Scope; Keep := S; S.BeginTransaction; Loaded := S.FindById(C.Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; Keep := nil end;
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
var S: TRequestPersistence; Keep: IUnitOfWork; C, Loaded: TCustomer;
begin
  S := TRequestPersistence.Create('BlueprintTests', '', ''); Keep := S;
  C := TCustomer.Create(S.NewId, 'Audit rollback', '');
  try
    S.BeginTransaction; S.Add(C);
    Assert.WillRaise(procedure begin S.Append('customers.created', C.Id) end, EInvalidOpException);
    S.Rollback; S.BeginTransaction; Loaded := S.FindById(C.Id);
    try Assert.IsNull(Loaded) finally Loaded.Free end;
    S.Rollback;
  finally C.Free; Keep := nil end;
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
