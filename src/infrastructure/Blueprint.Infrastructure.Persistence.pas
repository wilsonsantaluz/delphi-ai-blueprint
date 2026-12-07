unit Blueprint.Infrastructure.Persistence;

interface

uses
  System.SysUtils,
  System.Classes,
  Data.DB,
  FireDAC.Comp.Client,
  Trysil.Context,
  Trysil.Data.FireDAC.FirebirdSQL,
  Blueprint.Domain.Core.Persistence,
  Blueprint.Domain.Core.Audit,
  Blueprint.Domain.Customers.Repository,
  Blueprint.Domain.Customers.Customer;

type
  // The driver owns the FireDAC connection; this reference only borrows it.
  TBlueprintConnection = class(TTFirebirdSQLConnection)
  private
    FNative: TFDConnection;
  protected
    procedure DoConfigureConnection(const AConnection: TFDConnection); override;
  public
    property Native: TFDConnection read FNative;
  end;

  TRequestPersistence = class(TInterfacedObject, ICustomerRepository,
    IUnitOfWork, IIdGenerator, IAuditWriter)
  private
    FConnectionName, FActorId, FCorrelationId: string;
    FThread: TThreadID;
    FConnection: TBlueprintConnection;
    FContext: TTContext;
    procedure CheckThread;
    procedure EnsureOpen;
    procedure RequireTransaction;
    function Query(const ASql: string): TFDQuery;
  public
    constructor Create(const AConnectionName, AActorId, ACorrelationId: string);
    function NewQuery(const ASql: string): TFDQuery;
    procedure SetActor(const AActorId: string);
    property CorrelationId: string read FCorrelationId;
    destructor Destroy; override;
    procedure BeginTransaction;
    procedure Commit;
    procedure Rollback;
    function NewId: string;
    function FindById(const AId: string): TCustomer;
    procedure Add(const ACustomer: TCustomer);
    function UpdateIfVersion(const ACustomer: TCustomer; const AExpectedVersion: Integer): Boolean;
    function DeleteIfVersion(const AId: string; const AExpectedVersion: Integer): Boolean;
    procedure Append(const AAction, AEntityType, AEntityId: string);
  end;

// Call once at bootstrap before accepting worker requests. No global DB handle.
procedure ConfigurePersistence(const AName, ADatabase, AVendorLib: string);

// The concrete persistence behind an opaque request-owned reference. Only
// composition code (API feature modules) calls this; raises EInvalidCast when
// the reference is not a TRequestPersistence.
function RequestPersistenceOf(const AOwner: IInterface): TRequestPersistence;

implementation

uses FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.ConsoleUI.Wait, FireDAC.Phys.FB,
  Trysil.Types, Trysil.Attributes;

type
  [TTable('CUSTOMERS')]
  [TSequence('SEQ_CUSTOMERS')]
  // FRowId is only referenced through the Trysil attributes: it maps the
  // technical primary key, which must never be exposed outside persistence.
  {$HINTS OFF}
  TCustomerRow = class
  private
    [TPrimaryKey] [TColumn('ROWID')]
    FRowId: TTPrimaryKey;
    [TColumn('ID')]
    FId: string;
    [TColumn('NAME')]
    FName: string;
    [TColumn('EMAIL')]
    FEmail: string;
    [TColumn('VERSION')]
    FVersion: Integer;
  end;
  {$HINTS ON}

procedure ConfigurePersistence(const AName, ADatabase, AVendorLib: string);
var Params: TStringList;
begin
  if not FileExists(ADatabase) or not FileExists(AVendorLib) then
    raise EArgumentException.Create('Existing database and verified Firebird client required.');
  TTFirebirdSQLConnection.Driver.VendorLib := ExpandFileName(AVendorLib);
  TFDPhysFBDriverLink(TTFirebirdSQLConnection.Driver.DriverLink).Embedded := True;
  Params := TStringList.Create;
  try
    Params.Values['Database'] := ExpandFileName(ADatabase);
    Params.Values['User_Name'] := 'SYSDBA'; // Embedded OS-authorized development DB only.
    Params.Values['Protocol'] := 'Local';
    Params.Values['CharacterSet'] := 'UTF8';
    Params.Values['Pooled'] := 'False';
    TTFirebirdSQLConnection.RegisterConnection(AName, Params);
  finally Params.Free end;
end;

procedure TBlueprintConnection.DoConfigureConnection(const AConnection: TFDConnection);
begin
  inherited;
  FNative := AConnection;
  AConnection.Params.Values['Protocol'] := 'Local';
  AConnection.TxOptions.Isolation := xiReadCommitted;
  // Firebird 5 ReadConsistency=1 (default) upgrades READ COMMITTED.
  // FireDAC supplies rec_version; adding read_consistency duplicates TPB modes.
  AConnection.TxOptions.Params.Add('lock_timeout=5');
  AConnection.UpdateOptions.LockWait := True;
  AConnection.TxOptions.EnableNested := False;
  AConnection.TxOptions.AutoStart := False;
  AConnection.TxOptions.AutoStop := False;
end;

constructor TRequestPersistence.Create(const AConnectionName, AActorId, ACorrelationId: string);
begin
  inherited Create;
  FThread := TThread.CurrentThread.ThreadID;
  FConnectionName := AConnectionName;
  FActorId := AActorId;
  FCorrelationId := ACorrelationId;
end;

procedure TRequestPersistence.CheckThread;
begin
  if FThread <> TThread.CurrentThread.ThreadID then
    raise EInvalidOpException.Create('Persistence scope cannot cross worker threads.');
end;

procedure TRequestPersistence.EnsureOpen;
begin
  CheckThread;
  if FConnection = nil then
  begin
    FConnection := TBlueprintConnection.Create(FConnectionName);
    try
      FContext := TTContext.Create(FConnection);
    except
      FreeAndNil(FConnection);
      raise;
    end;
  end;
end;

procedure TRequestPersistence.RequireTransaction;
begin
  EnsureOpen;
  if not FConnection.InTransaction then
    raise EInvalidOpException.Create('An application-owned transaction is required.');
end;

function TRequestPersistence.Query(const ASql: string): TFDQuery;
begin
  RequireTransaction;
  Result := TFDQuery.Create(nil);
  try
    Result.Connection := FConnection.Native;
    Result.SQL.Text := ASql;
  except Result.Free; raise end;
end;

procedure TRequestPersistence.BeginTransaction;
begin
  EnsureOpen;
  if FConnection.InTransaction then raise EInvalidOpException.Create('Nested transaction forbidden.');
  FConnection.StartTransaction;
end;

procedure TRequestPersistence.Commit;
begin RequireTransaction; FConnection.CommitTransaction end;

procedure TRequestPersistence.Rollback;
begin
  CheckThread;
  if Assigned(FConnection) and FConnection.InTransaction then
    FConnection.RollbackTransaction;
end;

destructor TRequestPersistence.Destroy;
begin
  try
    Rollback;
  finally
    try
      FContext.Free;
    finally
      try
        FConnection.Free;
      finally
        inherited;
      end;
    end;
  end;
end;

function TRequestPersistence.NewId: string;
var G: TGUID;
begin
  CreateGUID(G);
  Result := LowerCase(Copy(GUIDToString(G), 2, 36));
end;

function TRequestPersistence.FindById(const AId: string): TCustomer;
var Q: TFDQuery; Row: TCustomerRow;
begin
  Result := nil;
  Q := Query('SELECT ROWID FROM CUSTOMERS WHERE ID = :id');
  try
    Q.ParamByName('id').AsString := AId;
    Q.Open;
    if Q.Eof then Exit;
    // Context owns Row; the application receives an independent domain object.
    Row := FContext.Get<TCustomerRow>(Q.FieldByName('ROWID').AsInteger);
    FContext.Refresh<TCustomerRow>(Row);
    Result := TCustomer.Create(Row.FId, Row.FName, Row.FEmail, Row.FVersion);
  finally Q.Free end;
end;

procedure TRequestPersistence.Add(const ACustomer: TCustomer);
var Q: TFDQuery;
begin
  Q := Query('INSERT INTO CUSTOMERS (ID, NAME, EMAIL, VERSION) VALUES (:id, :name, NULLIF(:email, ''''), :version)');
  try
    Q.ParamByName('id').AsString := ACustomer.Id;
    Q.ParamByName('name').AsString := ACustomer.Name;
    Q.ParamByName('email').AsString := ACustomer.Email;
    Q.ParamByName('version').AsInteger := ACustomer.Version;
    Q.ExecSQL;
  finally Q.Free end;
end;

function TRequestPersistence.UpdateIfVersion(const ACustomer: TCustomer; const AExpectedVersion: Integer): Boolean;
var Q: TFDQuery;
begin
  Q := Query('UPDATE CUSTOMERS SET NAME = :name, EMAIL = NULLIF(:email, ''''), VERSION = VERSION + 1, UPDATED_AT = CURRENT_TIMESTAMP WHERE ID = :id AND VERSION = :version');
  try
    Q.ParamByName('id').AsString := ACustomer.Id;
    Q.ParamByName('name').AsString := ACustomer.Name;
    Q.ParamByName('email').AsString := ACustomer.Email;
    Q.ParamByName('version').AsInteger := AExpectedVersion;
    Q.ExecSQL;
    Result := Q.RowsAffected = 1;
  finally Q.Free end;
end;

function TRequestPersistence.DeleteIfVersion(const AId: string; const AExpectedVersion: Integer): Boolean;
var Q: TFDQuery;
begin
  Q := Query('DELETE FROM CUSTOMERS WHERE ID = :id AND VERSION = :version');
  try
    Q.ParamByName('id').AsString := AId;
    Q.ParamByName('version').AsInteger := AExpectedVersion;
    Q.ExecSQL;
    Result := Q.RowsAffected = 1;
  finally Q.Free end;
end;

function TRequestPersistence.NewQuery(const ASql: string): TFDQuery;
begin
  Result := Query(ASql);
end;

procedure TRequestPersistence.SetActor(const AActorId: string);
begin
  CheckThread;
  if (FActorId <> '') and (FActorId <> AActorId) then
    raise EInvalidOpException.Create('Request actor is immutable once authenticated.');
  FActorId := AActorId;
end;

procedure TRequestPersistence.Append(const AAction, AEntityType, AEntityId: string);
var Q: TFDQuery;
begin
  if (FActorId = '') or (FCorrelationId = '') then
    raise EInvalidOpException.Create('Audit requires actor and correlation IDs.');
  Q := Query('INSERT INTO AUDIT_EVENTS (EVENT_ID, ACTOR_ID, ACTION_CODE, ENTITY_TYPE, ENTITY_ID, CORRELATION_ID) VALUES (:id, :actor, :action, :type, :entity, :correlation)');
  try
    Q.ParamByName('id').AsString := NewId;
    Q.ParamByName('actor').AsString := FActorId;
    Q.ParamByName('action').AsString := AAction;
    Q.ParamByName('type').AsString := AEntityType;
    Q.ParamByName('entity').AsString := AEntityId;
    Q.ParamByName('correlation').AsString := FCorrelationId;
    Q.ExecSQL;
  finally Q.Free end;
end;

function RequestPersistenceOf(const AOwner: IInterface): TRequestPersistence;
begin
  Result := AOwner as TRequestPersistence;
end;

end.
