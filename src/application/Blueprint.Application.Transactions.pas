unit Blueprint.Application.Transactions;

// The use case defines the transaction boundary; repositories and handlers
// never commit. This helper keeps that boundary identical in every use case.

interface

uses
  System.SysUtils,
  Blueprint.Domain.Ports;

procedure RunInTransaction(const AUnitOfWork: IUnitOfWork; const AOperation: TProc);

implementation

procedure RunInTransaction(const AUnitOfWork: IUnitOfWork; const AOperation: TProc);
begin
  AUnitOfWork.BeginTransaction;
  try
    AOperation();
    AUnitOfWork.Commit;
  except
    AUnitOfWork.Rollback;
    raise;
  end;
end;

end.
