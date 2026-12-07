# Auditoria arquitetural e proposta — organização por funcionalidade

> **Status: registro de auditoria (histórico).** As regras resultantes estão em
> [ADR-0005](adr/0005-feature-first-architecture.md) e em
> [ARCHITECTURE.md](ARCHITECTURE.md), que prevalecem sobre este texto. As fases
> de refatoração (§5) exigem autorização do responsável, fase a fase; agentes
> não devem implementá-las a partir deste documento.
>
> Base: branch `feat/complete-demo` em `cafc431` (2026-12-06). Nenhum código-fonte
> foi alterado para produzir esta auditoria. Medições feitas por leitura de
> código e por um script de grafo de dependências (somente leitura).
> Trechos de código marcados como *esboço* não foram compilados.

---

## Sumário executivo

A direção das dependências está **correta**: no grafo medido não existe uma
única aresta invertida (domínio → aplicação, aplicação → infraestrutura,
desktop → servidor). As use cases também estão bem formadas (uma unit por
operação, injeção por construtor, transação explícita).

O problema é de **concentração**, não de direção. Seis units funcionam como
agregadores que precisam ser editados a cada nova entidade, e o próprio
contrato normativo induziu um deles (“grid JSON conversion belongs to **one**
adapter”). Hoje, adicionar um CRUD exige editar **11 arquivos compartilhados
existentes** além dos pontos legítimos de registro.

Há ainda **defeitos reais de ownership** que independem da reorganização:
oito controllers de tela vazam memória a cada navegação, e o cliente HTTP do
desktop é liberado antes dos formulários que o referenciam.

Recomendação: refatoração incremental (strangler) em 6 fases, cada uma
compilável e coberta pelos 38 + 6 testes DUnitX e pelas 51 asserções de
integração, começando pela correção de ownership e pelo verificador de
arquitetura em modo relatório — antes de mover qualquer arquivo.

---

## 1. Diagnóstico da arquitetura atual

### 1.1 Medições

Grafo de `uses` entre units do projeto (`src/**/*.pas`, interface +
implementation):

| De → Para | Arestas | Avaliação |
|---|---:|---|
| api → application | 35 | esperado |
| api → domain | 13 | esperado |
| api → infrastructure | 3 | somente composição (`Api.Scope`, `Server.dpr`) |
| application → domain | 69 | esperado |
| infrastructure → domain | 7 | esperado |
| desktop → desktop | 51 | desktop isolado do servidor |
| **qualquer aresta invertida** | **0** | ✅ |

Fan-in (quantas units do projeto dependem de cada uma):

| Unit | Fan-in | Linhas | Diagnóstico |
|---|---:|---:|---|
| `Blueprint.Domain.Management` | **36** | 126 | agregador de domínio (ver 1.2-A) |
| `Blueprint.Domain.Ports` | 26 | 32 | aceitável, mas mistura porta de Customer com portas transversais |
| `Blueprint.Domain.Errors` | 24 | 10 | transversal legítimo; hierarquia duplicada |
| `Blueprint.Desktop.Api` | **19** | 769 | agregador do desktop (ver 1.2-C) |
| `Blueprint.Api.Scope` | 8 | 387 | service locator (ver 1.2-B) |
| `Blueprint.Desktop.Grid.Adapter` | 6 | 313 | agregador (ver 1.2-D) |

### 1.2 Units problemáticas (evidências)

**A. `src/domain/Blueprint.Domain.Management.pas` — “god unit” de domínio.**
Contém, numa só unit: `TPageQuery` (paginação), seis DTOs de entidades
diferentes (`TAccountDto`, `TRoleDto`, `TCustomerDto`, `TEventDto`,
`TLogDto`, `TDashboardDto`), identidade/sessão (`TIdentity`, `TSessionDto`),
preferências, quatro exceções, seis interfaces de repositório
(`IAccountRepository`, `IRoleRepository`, `ISessionRepository`,
`ICustomerQueries`, `IObservabilityRepository`, `IUserPreferencesRepository`),
`IPasswordService` e o catálogo de permissões (`PermissionNames`, linha 121).
Qualquer alteração recompila 36 units. O gerador propaga o problema:
`scripts/new_module.py:54` faz cada novo módulo depender dessa unit.

**B. `src/api/Blueprint.Api.Scope.pas` — service locator por requisição.**
`TApiScope` declara 19 campos de use case (linhas 56–76), 19 getters
preguiçosos (272–389) e 19 linhas de destruição (194–228). Cada nova use case
exige quatro edições nesta unit (uses, campo, getter, destrutor). Os
controllers obtêm dependências por `ScopeOf(AContext).CreateCustomer` —
exatamente o “service locator” que o contrato proíbe
(implementation-contract.md, linha 13). Risco latente: `FAccess` é criado com
identidade vazia no construtor (linha 190) e substituído em `Authenticate`
(linha 236); uma use case construída antes da autenticação reteria a política
anônima.

**C. `src/desktop/Blueprint.Desktop.Api.pas` — cliente HTTP único para todos os módulos.**
769 linhas, 8 records de linha (`TCustomerRow`, `TAccountRow`, `TRoleRow`,
`TEventRow`, `TLogRow`, `TDashboardStats`, `TSessionInfo`, `TPreferences`,
linhas 27–88) e `TBlueprintApiClient` com 25 métodos públicos de 7
funcionalidades (linhas 90–148). Cada método repete o mapeamento JSON ⇄ record
(ex.: `CreateCustomer` e `UpdateCustomer`, linhas 544–589, são quase
idênticos). É classe concreta sem interface: controllers não podem ser
testados sem HTTP real. O contrato pede “typed service interfaces per module”
(linha 20).

**D. `src/desktop/Blueprint.Desktop.Grid.Adapter.pas` — o caso da imagem.**
`TGridRows` tem `ShowCustomers`, `ShowUsers`, `ShowRoles`, `ShowEvents`,
`ShowLogs`, `SelectedCustomer`, `SelectedUser`, `SelectedRole` (linhas
16–38). O comentário do topo (linhas 3–6) cita a regra do contrato “grid JSON
conversion belongs to one adapter” (implementation-contract.md, linha 20):
**a regra produziu o agregador**. Além disso, a seleção faz ida-e-volta JSON
para reconstruir o record (`RowTextArray`, linhas 86–111), e os nomes de
campo (`'display_name'`, `'roles_text'`) aparecem duplicados no frame e no
adapter.

**E. Shell do desktop — tabelas `case` por número mágico.**
`Blueprint.Desktop.Main.pas`: `PermissionForTag` (76–88), `CreateFrame`
(90–103), visibilidade por tag (169–174), limites fixos `0 to 5` (150) e
`> 6` (230), conversão de paleta (105–113). `Blueprint.Desktop.Navigation.pas`
repete título e ícone em mais dois `case` (27–58). O mesmo inteiro (`Tag`) é
mantido em sincronia manual em três units e no DFM. O contrato diz que Main
apenas hospeda/navega (linha 26).

**F. `src/api/Blueprint.Api.Contracts.pas`** — 18 records de resposta e 15
funções de mapeamento de todas as funcionalidades (linhas 20–168); cinco pares
quase idênticos `TXxxPage`/`XxxPageOf`.

**G. `src/infrastructure/Blueprint.Infrastructure.Management.pas`** — seis
repositórios de seis funcionalidades numa unit (linhas 6–66).
`Blueprint.Infrastructure.Persistence.pas` acumula conexão + Unit of Work +
gerador de IDs + auditoria + **repositório de Customer** na mesma classe
`TRequestPersistence` (linhas 20–47): Customer segue um padrão e as demais
entidades outro.

**H. Testes** — `tests/delphi/Blueprint.Management.Tests.pas` (682 linhas) é
um único fixture com testes de bootstrap, login, sessões, usuários, papéis e
preferências (linhas 117–163). Não há nenhum teste de controller do desktop
(busca por `Desktop`/`Controller` em `tests/delphi` → 0 ocorrências), contra
o contrato (linha 27).

### 1.3 Defeitos de ownership e ciclo de vida (corrigir independentemente)

| # | Defeito | Evidência | Efeito |
|---|---|---|---|
| O1 | **Controllers de tela nunca liberados** | `FController := T…Controller.Create(AApi)` em `Customers.Frame.pas:72`, `Users.Frame.pas:84`, `Roles.Frame.pas:68`, `Audit.List.pas:45`, `Logs.List.pas:44`, `Dashboard.View.pas:47`, `Settings.View.pas:68`, `Login.pas:64`; nenhum `destructor`/`Free` correspondente nos frames | vazamento a cada navegação, pois `OpenPage` destrói e recria o frame (`Main.pas:237-238`) |
| O2 | Cliente HTTP liberado antes dos formulários | `Desktop.dpr:49` libera `Api` no `finally` após `Application.Run`; o main form e seus frames (com referência crua a `TBlueprintApiClient`) só são destruídos depois, pelo `Application` | ponteiros pendentes no shutdown; hoje não explodem porque não são usados no `Destroy` |
| O3 | Detecção de vazamento desligada | nenhum `ReportMemoryLeaksOnShutdown` em `src/desktop` | O1 passou despercebido |
| O4 | Ownership misto no escopo da API | `TApiScope` guarda `FPersistence` como objeto e como interface (`FKeepAlive`), repositórios guardam referência crua de objeto, a ordem de destruição é manual (194–227) | correto hoje, frágil a qualquer edição |
| O5 | Closure enfileirada captura o form | `Main.pas:221-224` (`TThread.ForceQueue` captura `Self`) | AV se o form for destruído antes da fila rodar (borda) |
| O6 | Ação chamada `Create` em controllers da API | `Api.Controllers.Customers.pas:19` (`function Create(AContext)`), idem Users/Roles | oculta o construtor herdado; bloqueia a migração para injeção por construtor |
| O7 | A verificar: ciclo de vida dos controllers na Dext | Dext documenta que serviços *Transient* de classe “are NOT automatically freed” (`Dext.DI.Interfaces.pas:142-157`); a API registra controllers via `AddControllers` | possível vazamento por requisição; precisa de teste com relatório de vazamento antes de qualquer conclusão |

### 1.4 Inconsistências e duplicações

- **Cinco representações de Customer**: `TCustomer` (domínio), `TCustomerDto`
  (`Domain.Management`), `TCustomerResult` (aplicação), `TCustomerResponse`
  (API), `TCustomerRow` (desktop) — e ainda um segundo `TCustomerRow`, a linha
  Trysil em `Infrastructure.Persistence.pas:63`, com o mesmo nome do record do
  desktop. Quatro são justificadas por fronteira; `TCustomerDto` e a linha
  Trysil não.
- **Duas hierarquias de erro**: `ECustomerNotFound`/`ECustomerVersionConflict`
  (`Domain.Errors`) e `EResourceNotFound`/`EResourceVersion`/`EResourceConflict`
  (`Domain.Management:47-50`). `Api.Errors.MapException` cresce por classe.
- **Trysil usado uma única vez**: só `FindById` de Customer
  (`Persistence.pas:203-211`) faz SELECT do ROWID + `Get` + `Refresh` (três
  viagens ao banco para uma linha); todas as escritas e todos os outros
  repositórios usam SQL FireDAC direto. O contrato diz “Infrastructure
  implements them using Trysil” (linha 9).
- **Regras de Customer duplicadas e divergentes**: o desktop valida
  `Pos('@') = 0` (`Desktop.Customers.Controller.pas:57`); o domínio exige
  `Pos('@') > 1`, sem espaços e sem `@` final
  (`Domain.Entities.Customer.pas:44-46`).
- **Lógica de paginação/modo do grid dentro da view**:
  `Customers.Frame.pas:83-116` decide entre `dmClient`/`dmServer` e chama
  `Reload` recursivamente; o contrato atribui paginação ao controller (linha 25).
- **Binding JSON manual na API** (`ParseBody`/`FieldText`) contra “typed model
  binding … no custom JSON binder unless a verified gap requires one” (linha 18).
  É uma decisão aceitável se houver lacuna verificada; ela não está registrada.
- **Gerador fora do padrão do código real**: `new_module.py` gera
  `Blueprint.Domain.Interfaces.XRepository` (o código usa `Domain.Ports`), não
  gera API, infraestrutura, gateway nem registro, e grava em `src/generated/`
  um esqueleto com checklist — contra o critério “generators produce working
  code” (linha 32).
- **Verificador de arquitetura limitado** (`scripts/check_architecture.py`):
  apenas lista negra de bibliotecas por pasta; não verifica a direção entre
  units do projeto, ignora `infrastructure`, não remove comentários `{ }` e
  `(* *)`, e a lista de agregadores (linhas 16–21) só nomeia os agregadores
  *antigos* — os seis atuais passam.

### 1.5 Pontos fortes a preservar

- Direção de dependências limpa e medida (0 arestas invertidas).
- Uma use case por unit, injeção por construtor com guarda contra `nil`,
  `Execute` tipado, transação definida pela use case, repositórios sem commit.
- Persistência por requisição com verificação de thread (`CheckThread`).
- Concorrência otimista ponta a ponta (versão, `ETag`/`If-Match`, 412/428).
- Uma tela = PAS/DFM + controller dedicado já existe.
- Controllers da API são descobertos por RTTI (só exigem `uses` no `.dpr`).
- Pipeline headless real: compilação, DUnitX, integração com 51 asserções.

---

## 2. Análise comparativa com Dext e book-dext-web

Fontes: cópia fixada da Dext v1.0.1 em `build/deps/dext` (commit `27039a5f`)
e o repositório `dotpas/book-dext-web` (árvore e 7 arquivos lidos). A Dext já é
dependência **somente da API**, por decisão anterior (ADR 000); esta proposta
**não** a estende ao desktop, ao domínio nem à aplicação.

| Tema | Dext / livro (verificado) | Blueprint hoje | Aplicável? |
|---|---|---|---|
| Nomes | Dotted 2–4 níveis (`Dext.Web.Interfaces`); pastas grossas, não espelham o namespace; `*.Interfaces` separados | `Blueprint.<Camada>.<Feature>.<Papel>`; pastas por camada | Sim: manter prefixo e esquema; espelhar pasta ↔ namespace (mais estrito que a Dext, porque o verificador depende disso) |
| Organização | Três estilos nos exemplos: por camada com units agregadoras (`TicketSales.Services.pas` com 5 serviços), **feature slices** (`Web.Dext.Starter.Admin/Features/<X>/X.Dto/Endpoints/Service`) e **feature folders no desktop** (`Desktop.MVVM.CustomerCRUD/Features/Customers/…`) | Por camada; agregadores | Sim: adotar feature folders dentro de cada anel. Não copiar os exemplos agregadores |
| Generics | `IDbSet<T>`, `IList<T>`, `IOptions<T>`, `IValidator<T>`, `TMapper.Map<S,D>`; **nenhum** `IRepository<T>` | 5 records `TXxxListResult` e 5 `TXxxPage` repetidos | Sim: `TPage<T>` e binder de grid genérico. Não: repositório genérico universal |
| DI | `AddScoped/AddTransient/AddSingleton<I,T>` com factory; injeção por construtor em controllers; composição em `IStartup.ConfigureServices` | `TApiScope` manual + `ScopeOf(AContext)` | Sim, em fase posterior e após prova: módulos com `class procedure Add<Feature>(Services)` |
| Registro de módulos | Exemplos usam `class procedure AddServices`/`MapEndpoints` por módulo; o startup central ainda cresce uma linha por módulo; **não** há auto-descoberta de serviços | Startup cresce 4 edições por use case | Sim: uma linha por módulo é o mínimo idiomático. Evitar record helpers por módulo (ocultam os helpers da própria Dext) |
| Responsabilidades | Controller → `I*Service` → DbContext; sem camada repositório; DTO por feature | Controller → use case → porta → repositório | Manter o modelo atual (mais estrito, justificado por RBAC/auditoria/transação) |
| Testes | `Dext.Testing`, `Mock<T>`, `WebApplicationFactory`; **sem** testes de arquitetura; livro testa via PowerShell HTTP | DUnitX + integração PowerShell | Manter DUnitX (já validado); fakes manuais simples; adicionar testes de conformidade (que a Dext não tem) |
| Ownership | Interfaces contadas; Scoped/Singleton de classe liberados pelo container; **Transient de classe não**; `[Weak]` raro; flags `OwnsObjects` | Manual, misto | Regra: use cases como Scoped (liberadas no fim da requisição) ou criadas e liberadas pela action; nunca Transient de classe |
| Desktop | `Dext.UI.*`: binding por atributos, MVU, `INavigator` com guards; exemplos de desktop acessam o ORM **em processo** | Desktop só via HTTP; Rhema VCL | Conceito sim (registro de telas com guard de permissão); dependência não: o desktop continua livre de Dext |

**Conclusão da comparação.** O que a Dext ensina de mais útil aqui é (1)
feature folders com DTO/serviço/endpoint lado a lado, (2) um método de registro
por módulo e (3) lifetimes explícitos. Os próprios exemplos da Dext têm units
agregadoras e startup central crescente — não são o padrão a copiar nesse
ponto. O Blueprint já é mais rigoroso na separação use case/porta; o ganho está
em **descentralizar a composição**, não em trocar o modelo.

---

## 3. Estrutura de diretórios e namespaces proposta

### 3.1 Princípios

1. **Anel primeiro, funcionalidade depois.** O primeiro nível de pasta é o anel
   arquitetural (domain, application, infrastructure, api, desktop). Motivo: há
   dois executáveis, e o desktop não pode ver código de servidor; o limite de
   implantação fica físico e o search path do `.dproj` continua simples.
2. **Dentro de cada anel, uma pasta por funcionalidade + uma pasta `Core`.**
   `Core` é genérico e não conhece nenhuma funcionalidade concreta.
3. **Namespace = caminho.** `src/<anel>/<Feature>/` ⇔
   `Blueprint.<Anel>.<Feature>.<Papel>`. O esquema atual já é esse para a
   aplicação (`Blueprint.Application.Customers.CreateCustomer`), então a maior
   parte do trabalho é dividir agregadores, não renomear.
4. Prefixo `Blueprint.` obrigatório (units Delphi são globais; nomes curtos
   como `Customer.List.View` colidem com bibliotecas).

### 3.2 Árvore

```
src/
  domain/
    Core/        Blueprint.Domain.Core.Errors          hierarquia fechada de erros
                 Blueprint.Domain.Core.Paging          TPageQuery, TPage<T>
                 Blueprint.Domain.Core.UnitOfWork      IUnitOfWork, IIdGenerator
                 Blueprint.Domain.Core.Audit           IAuditWriter
    Identity/    Blueprint.Domain.Identity.Identity    TIdentity
                 Blueprint.Domain.Identity.Sessions    ISessionRepository
                 Blueprint.Domain.Identity.Passwords   IPasswordService
                 Blueprint.Domain.Identity.Permissions catálogo (ponto explícito de registro)
    Customers/   Blueprint.Domain.Customers.Customer   entidade rica
                 Blueprint.Domain.Customers.Repository ICustomerRepository + ICustomerQueries
    Users/       Blueprint.Domain.Users.Account, .Repository
    Roles/       Blueprint.Domain.Roles.Role, .Repository
    Observability/ Blueprint.Domain.Observability.Events, .Repository
    Preferences/ Blueprint.Domain.Preferences.Preferences, .Repository
  application/
    Core/        Blueprint.Application.Core.Authorization, .Transactions
    Customers/   Blueprint.Application.Customers.Types, .CreateCustomer, .UpdateCustomer, ...
    Users/ Roles/ Identity/ Audit/ Logs/ Dashboard/ Preferences/ Bootstrap/
  infrastructure/
    Core/        Blueprint.Infrastructure.Core.Persistence   conexão, UoW, IDs, auditoria (sem entidades)
                 Blueprint.Infrastructure.Core.Repository    base com Page/sort whitelist
    Customers/   Blueprint.Infrastructure.Customers.Repository
    Users/ Roles/ Identity/ Observability/ Preferences/
    Security/    Blueprint.Infrastructure.Security.Passwords
  api/
    Core/        Blueprint.Api.Core.Host, .Middleware, .Transport, .Errors, .Paging, .RequestContext
    Customers/   Blueprint.Api.Customers.Contracts    records de wire + mapeamento
                 Blueprint.Api.Customers.Controller
                 Blueprint.Api.Customers.Module       composição das use cases da feature
    Users/ Roles/ Identity/ Observability/ Preferences/ Health/
    Blueprint.Api.Modules.pas                          PONTO DE REGISTRO (1 linha por feature)
    Blueprint.Api.Server.dpr
  desktop/
    Core/        Blueprint.Desktop.Core.Http           transporte: auth, ETag, erros, JSON
                 Blueprint.Desktop.Core.Session        TSessionInfo
                 Blueprint.Desktop.Core.Grid           TGridBinder<T>, TGridRowMapper<T>
                 Blueprint.Desktop.Core.ListController TListController<T> (paginação/modo)
                 Blueprint.Desktop.Core.Frame          TBlueprintFrame (layout comum)
                 Blueprint.Desktop.Core.Screens        TScreenDescriptor, TScreenRegistry
    Shell/       Blueprint.Desktop.Shell.Main (.pas/.dfm), .Login (.pas/.dfm)
    Customers/   Blueprint.Desktop.Customers.Gateway    ICustomersGateway + impl HTTP
                 Blueprint.Desktop.Customers.Grid       TCustomerGridMapper
                 Blueprint.Desktop.Customers.Controller
                 Blueprint.Desktop.Customers.Frame (.pas/.dfm)
                 Blueprint.Desktop.Customers.Module     descritor da tela
    Users/ Roles/ Audit/ Logs/ Dashboard/ Settings/
    Blueprint.Desktop.Modules.pas                      PONTO DE REGISTRO (1 linha por feature)
    Blueprint.Desktop.dpr
tests/delphi/
  Core/ Customers/ Users/ Roles/ Identity/ Preferences/ Architecture/
```

Sobre a estrutura da imagem enviada (`src/Presentation/Desktop/Features/…`,
nomes curtos `Customer.List.View.pas`): a ideia — infraestrutura genérica em
`Core` e especializações por funcionalidade — é exatamente a adotada. As duas
diferenças são deliberadas: manter o prefixo `Blueprint.` e não introduzir o
nível `Presentation/`, que não acrescenta fronteira (API e desktop já são anéis
distintos com dependências distintas).

### 3.3 O caso do GridAdapter

*Esboço — não compilado:*

```pascal
unit Blueprint.Desktop.Core.Grid;      // não conhece nenhuma entidade

type
  TGridRowMapper<T> = class abstract
  public
    function KeyOf(const ARow: T): string; virtual; abstract;
    procedure Write(const ARow: T; const ATarget: TJSONObject); virtual; abstract;
  end;

  // TComponent: o frame é o Owner, a VCL libera — sem Free manual.
  TGridBinder<T> = class(TComponent)
  private
    FGrid: TRhemDataGrid;
    FMapper: TGridRowMapper<T>;   // owned
    FItems: TArray<T>;            // página atual tipada
  public
    constructor Create(AOwner: TComponent; AGrid: TRhemDataGrid;
      AMapper: TGridRowMapper<T>); reintroduce;
    destructor Destroy; override;
    procedure Show(const APage: TPage<T>);
    function TrySelected(out ARow: T): Boolean;   // procura por KeyOf, sem reler JSON
  end;
```

```pascal
unit Blueprint.Desktop.Customers.Grid;   // só Customer

type
  TCustomerGridMapper = class(TGridRowMapper<TCustomerRow>)
  public
    function KeyOf(const ARow: TCustomerRow): string; override;
    procedure Write(const ARow: TCustomerRow; const ATarget: TJSONObject); override;
  end;
```

Ganhos: `Core.Grid` nunca muda quando surge uma entidade; a seleção devolve o
record original guardado em `FItems` (elimina `RowTextArray` e a reconversão
JSON); a única unit com nomes de campo JSON do Customer é a do próprio Customer.

**RAD preservado:** `TRhemDataGrid` publica `Header` e sobrescreve
`GetColumnClass` para `TRhemGridColumn` (RhemaVCL.DataGrid.pas:219, 289); as
colunas podem portanto ser definidas e editadas **no DFM**, removendo os
`AddColumn` em código de `Bind`. Validar no designer antes de adotar.

### 3.4 Navegação sem tabelas `case`

```pascal
type
  TScreenDescriptor = record
    Id, Title, Icon, Permission: string;
    Order: Integer;
    FrameClass: TBlueprintFrameClass;
  end;
```

Cada `Blueprint.Desktop.<Feature>.Module` expõe
`class procedure Register(const ARegistry: TScreenRegistry)`.
`Blueprint.Desktop.Modules` chama um `Register` por feature (ponto explícito,
sem `initialization` com estado global). O Main consulta o registro para título,
ícone, permissão e criação do frame; `Navigation.pas` e os três `case` deixam de
existir.

**Botões do menu continuam no DFM.** `HelpKeyword` é `published` em `TControl`
(Vcl.Controls.pas:2142): cada botão recebe `HelpKeyword = 'customers'` no
Object Inspector e o Main liga botão → descritor por esse texto, sem `Tag`
numérico. Adicionar uma tela = um botão no designer + uma linha de registro.
(Alternativa: gerar os botões a partir do registro, por ser conteúdo dirigido
por dados e permissões; perde a edição visual do menu. Decisão do responsável.)

---

## 4. Diagrama de dependências

```mermaid
flowchart TB
  subgraph Server["Executável API"]
    direction TB
    APIDPR["Api.Server.dpr + Api.Modules<br/>(composição/registro)"]
    subgraph API["api"]
      APICORE["Api.Core<br/>Host · Middleware · Transport · Errors"]
      APIF["Api.&lt;Feature&gt;<br/>Controller · Contracts · Module"]
    end
    subgraph APP["application"]
      APPCORE["Application.Core<br/>Authorization · Transactions"]
      APPF["Application.&lt;Feature&gt;<br/>Types · use cases"]
    end
    subgraph INF["infrastructure"]
      INFCORE["Infrastructure.Core<br/>Persistence · Repository base"]
      INFF["Infrastructure.&lt;Feature&gt;<br/>Repository"]
    end
    subgraph DOM["domain"]
      DOMCORE["Domain.Core<br/>Errors · Paging · UoW · Audit"]
      DOMF["Domain.&lt;Feature&gt;<br/>Entity · Ports"]
    end
  end
  subgraph Desktop["Executável Desktop"]
    DDPR["Desktop.dpr + Desktop.Modules<br/>(composição/registro)"]
    SHELL["Desktop.Shell<br/>Main · Login"]
    DF["Desktop.&lt;Feature&gt;<br/>Frame · Controller · Grid · Gateway · Module"]
    DCORE["Desktop.Core<br/>Http · Grid&lt;T&gt; · ListController&lt;T&gt; · Screens · Frame"]
  end

  APIDPR --> APIF & APICORE & INFF & INFCORE
  APIF --> APICORE & APPF
  APPF --> APPCORE & DOMF & DOMCORE
  APPCORE --> DOMCORE
  INFF --> INFCORE & DOMF
  INFCORE --> DOMCORE
  DOMF --> DOMCORE
  DDPR --> SHELL & DF
  SHELL --> DCORE
  DF --> DCORE
  DF -. "HTTP/JSON (único acoplamento)" .-> APIF
```

Regras que o diagrama impõe:

| De | Pode usar | Não pode usar |
|---|---|---|
| `*.Core` de qualquer anel | `Core` do mesmo anel ou de anel interno | **qualquer** `<Feature>` |
| `Domain.<F>` | `Domain.Core` | aplicação, infraestrutura, API, desktop, outra feature (salvo lista explícita) |
| `Application.<F>` | `Application.Core`, `Domain.Core`, `Domain.<F>` | infraestrutura, API, desktop |
| `Infrastructure.<F>` | `Infrastructure.Core`, `Domain.*` | aplicação, API, desktop |
| `Api.<F>` | `Api.Core`, `Application.<F>`, `Domain.Core` | infraestrutura (exceto `Api.<F>.Module`), desktop |
| `Desktop.<F>` | `Desktop.Core` | qualquer unit de servidor; outra feature do desktop |
| `Desktop.Shell` | `Desktop.Core` | `Desktop.<F>` (só o registro conhece as features) |
| Pontos de registro (`*.dpr`, `*.Modules`, `Api.<F>.Module`, `Identity.Permissions`) | tudo o que compõem | — |

Dependências entre features permitidas (lista explícita, revisada em PR):
`Users → Roles` (validação de papéis atribuídos), `Dashboard → portas próprias
de contagem` (nunca os repositórios de outras features), todas → `Identity`
(autorização).

---

## 5. Estratégia de refatoração sem regressão

Padrão *strangler*: a unit antiga continua compilando até o último consumidor
migrar; cada passo é um commit pequeno. **Portão de cada passo** (comandos já
existentes):

```
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target All -RhemaVclRoot <rhema>
powershell ... scripts/build.ps1 -Target CoreTests -Run                     # 38/38
powershell ... scripts/build.ps1 -Target PersistenceTests -Run              # 6/6 (banco descartável)
powershell ... scripts/integration.ps1                                       # 51 asserções
python scripts/validate.py fast
```

Mais: revisão visual manual pelo responsável em cada passo que toque um DFM
(nenhuma automação de GUI). Contratos HTTP, ETag/If-Match, RBAC e correlação
não mudam em nenhuma fase.

| Fase | Conteúdo | Risco | Evidência de não-regressão |
|---|---|---|---|
| **0. Rede de segurança** | Corrigir O1 (destrutor libera o controller), O2 (liberar o main form antes do `Api`, ou um objeto de composição dono de ambos), O5; `ReportMemoryLeaksOnShutdown` em DEBUG no desktop e na API; investigar O7 com relatório de vazamento; verificador novo em **modo relatório** (linha de base, não falha) | baixo | build + suítes; relatório de vazamento limpo |
| **1. Núcleo compartilhado** | `TPage<T>`; hierarquia de erros fechada (manter nomes antigos como subclasses durante a transição, para `is` continuar valendo); dividir `Domain.Management` por feature (movimento puro — o compilador prova); `TCustomerDto` → `ICustomerQueries` devolve tipo da própria feature | baixo | compilação é a prova principal; suítes inalteradas |
| **2. Desktop — feature de referência (Customers)** | Antes de mover: testes do controller com gateway falso. Depois: `Core.Http` + `ICustomersGateway`; `TGridBinder<T>` + mapper; `TListController<T>` absorve a decisão client/server da view; colunas no DFM; registro de telas | médio (DFM) | testes novos do controller; integração; revisão visual |
| **3. Desktop — demais features** | Users, Roles, Audit, Logs, Dashboard, Settings, uma por commit; remover `Grid.Adapter`, `Desktop.Api` e `Navigation` quando o último consumidor sair | médio | idem, por feature |
| **4. API** | Contracts por feature; `Api.<F>.Module` com a composição das use cases (a action cria e libera a use case, ou o módulo a fornece); `TApiScope` reduzido a contexto de requisição (persistência, identidade, política) sem getters de use case; renomear ações `Create` (O6). Depois, **spike** de DI Scoped da Dext com teste de vazamento; só migrar se o spike passar | médio | 51 asserções de integração cobrem toda a superfície HTTP |
| **5. Infraestrutura** | Repositórios por feature; separar o repositório de Customer de `TRequestPersistence`; ADR sobre o Trysil (adotar de forma consistente **ou** mantê-lo só como provedor de conexão e remover `TCustomerRow`) | médio (SQL) | suíte de persistência + integração |
| **6. Testes, geradores e regras** | Testes por feature; geradores na nova árvore com compilação de amostra gerada; verificador em **modo bloqueante**; atualizar AGENTS.md, contrato e skill | baixo | `validate.py fast` falha em violações; amostra gerada compila |

Ordem justificada: corrigir o que é bug antes de mover (fase 0); mover primeiro
o que o compilador valida sozinho (fase 1); fazer uma feature de referência
completa antes de replicar (fase 2), como o próprio contrato já exige na seção
*Acceptance*.

---

## 6. Regras arquiteturais permanentes (texto pronto para AGENTS.md / skill)

Em inglês, no idioma do AGENTS.md. Substituem o bullet “grid JSON conversion
belongs to one adapter”, que gerou o agregador.

```markdown
## Feature boundaries (mandatory)

- Folder = namespace: `src/<ring>/<Feature>/Blueprint.<Ring>.<Feature>.<Role>.pas`.
  Rings: domain, application, infrastructure, api, desktop. Each ring has a
  `Core` folder for entity-agnostic code.
- `Core` never references a concrete feature. If a Core unit needs to know an
  entity, the code belongs in that feature.
- A unit that is not a declared registration point must not reference more than
  one feature. Registration points: `*.dpr`, `Blueprint.Api.Modules`,
  `Blueprint.Desktop.Modules`, `Blueprint.Api.<Feature>.Module`,
  `Blueprint.Domain.Identity.Permissions`. Adding a feature edits registration
  points only — one line each.
- Shared behavior is generic (`TPage<T>`, `TGridBinder<T>`, `TListController<T>`);
  specialization lives in the feature (`TCustomerGridMapper`). Never add a
  method named after an entity to a Core class.
- Cross-feature dependencies are allowed only when listed in
  `scripts/architecture_rules.py` with a reason.
- Desktop navigation is data: screens register a `TScreenDescriptor`; menu
  buttons bind by `HelpKeyword`. No `case` over screen numbers, no magic `Tag`.

## Ownership (mandatory)

- Every object created in a constructor/`Bind`/`FormCreate` is freed in the
  matching destructor/`FormDestroy`, or is a `TComponent` with an `Owner`.
- Document who owns every returned object. Interfaces for ports and services;
  objects with explicit owner for VCL and use cases. Do not mix both for the
  same instance.
- Never register class-typed services as Dext Transient (not freed by the
  container). Use cases are created and freed by the caller or are Scoped.
- Debug builds set `ReportMemoryLeaksOnShutdown := True`; a leak report is a
  defect.

## Simplicity (mandatory)

- No interface for use cases, no mediator/event bus, no generic repository for
  every entity, no view interface when the controller can stay view-agnostic.
- An abstraction needs two real consumers or a test seam it enables.
```

Também: a skill `blueprint-module` passa a apontar para o gerador novo e a
listar os pontos de registro; e o verificador (seção 8) vira parte de
`validate.py fast`, para que a regra não dependa de o agente ler a
documentação.

---

## 7. Modelo de scaffolding

`python scripts/new_feature.py --name Products --singular Product --route products`

Gera, sem sobrescrever arquivos existentes:

| Anel | Arquivos |
|---|---|
| domain | `Products/Blueprint.Domain.Products.Product.pas` (entidade com invariantes), `…Products.Repository.pas` (portas) |
| application | `Products/…Types.pas`, `CreateProduct`, `UpdateProduct`, `DeleteProduct`, `GetProduct`, `ListProducts` |
| infrastructure | `Products/Blueprint.Infrastructure.Products.Repository.pas` (sort whitelist explícita) |
| migração | próxima migração numerada (sem COMMIT/ROLLBACK/CONNECT) |
| api | `Products/…Contracts.pas`, `…Controller.pas` (ações `Post/Put/Delete/Get/List`, nunca `Create`), `…Module.pas` |
| desktop | `Products/…Gateway.pas`, `…Grid.pas`, `…Controller.pas`, `…Frame.pas` + `.dfm` (colunas no DFM), `…Module.pas` |
| testes | `tests/delphi/Products/…Domain.Tests.pas`, `…Application.Tests.pas`, `…Controller.Tests.pas` (gateway falso) |

E **edita apenas pontos de registro**, em regiões marcadas
(`// <feature-registrations>`): uma linha em `Blueprint.Api.Modules`, uma em
`Blueprint.Desktop.Modules`, as permissões em `Identity.Permissions`, os
`DCCReference` nos `.dproj` e os `uses` nos `.dpr`. Imprime o que mudou.

Critério de aceite do gerador (no CI): gerar uma feature de amostra numa cópia
temporária, compilar `-Target All`, rodar os testes gerados e descartar a
cópia. Sem TODOs nem esqueletos vazios.

Métrica de sucesso — arquivos existentes editados para adicionar um CRUD:

| | Hoje | Proposto |
|---|---:|---:|
| Units compartilhadas editadas | 11 (`Domain.Management`, `Infrastructure.Management`, `Api.Scope`, `Api.Contracts`, `Api.Errors`, `Desktop.Api`, `Grid.Adapter`, `Main.pas`, `Main.dfm`, `Navigation`, `Management.Tests`) | 0 |
| Pontos de registro editados | 4 (`.dpr`/`.dproj` × 2) | 6 (os 4 + `Api.Modules` + `Desktop.Modules`) + botão no `Main.dfm` |

---

## 8. Testes automatizados de conformidade arquitetural

Substituir a lista negra por um verificador de grafo (Python, sem compilador,
dentro de `validate.py fast`). As regras ficam em `scripts/architecture_rules.py`
(dados), o motor em `scripts/check_architecture.py`.

| Regra | Detecta | Teria detectado hoje |
|---|---|---|
| R1 Direção entre anéis (matriz da seção 4) | camada interna usando externa | — (0 violações, vira regressão) |
| R2 `Core` não referencia feature | agregador genérico | `Grid.Adapter`, `Desktop.Api`, `Domain.Management` |
| R3 Unit não-registro referencia ≤ 1 feature | agregador novo, sem precisar nomeá-lo | `Api.Scope`, `Api.Contracts`, `Main`, `Infrastructure.Management`, `Management.Tests` |
| R4 Dependência entre features só pela lista explícita | acoplamento lateral | — |
| R5 Pasta ⇔ namespace | arquivo fora do lugar | — |
| R6 Lista negra de bibliotecas por anel (atual), incluindo `infrastructure` | FireDAC no domínio etc. | — |
| R7 `.dproj` ⇔ disco (`DCCReference` completo) | unit invisível no IDE | o defeito já corrigido do `Api.Server.dproj` |
| R8 Frame ⇒ DFM + Controller na mesma feature | tela incompleta | — |
| R9 Ownership heurístico: campo atribuído com `T….Create(` sem `Free`/`FreeAndNil`/Owner na mesma unit | vazamento | **O1** (oito controllers) |
| R10 Orçamento: unit > 400 linhas ou classe com > 15 métodos públicos → aviso | crescimento descontrolado | `Desktop.Api` (769), `TBlueprintApiClient` (25) |

Requisitos de implementação:

- Remover comentários `//`, `{ }` e `(* *)` e strings antes de analisar (o
  atual só remove `//`), preservando diretivas `{$...}`.
- Analisar `uses` de interface e implementation separadamente (a fase 4 pode
  exigir regras diferentes por seção).
- **O verificador é testado**: `tests/architecture/fixtures/` com units
  pequenas que violam cada regra; o teste falha se alguma violação não for
  detectada. Sem isso a regra pode passar silenciosamente.
- Saída com arquivo, linha, regra e sugestão; código de saída ≠ 0 em modo
  bloqueante.
- Modo `--report` na fase 0 para registrar a linha de base; a lista de
  exceções só pode diminuir (exceção nova exige justificativa no PR).

Complementos em tempo de execução:

- `ReportMemoryLeaksOnShutdown` em DEBUG; o executor DUnitX com monitor de
  vazamento ligado (verificar qual monitor está linkado hoje: a contagem
  “Tests Leaked: 0” só significa algo se houver monitor).
- Testes de controller do desktop com gateway falso, sem criar janela VCL.
- Uma asserção de integração que gere várias requisições e confira o relatório
  de vazamento da API (fecha O7).

---

## 9. Abstrações desnecessárias e simplificações

**Remover ou não criar:**

| Item | Por quê | Ação |
|---|---|---|
| `TBlueprintNavigationController` | dois `case` com estado de um inteiro | substituído por `TScreenDescriptor` |
| 5 × `TXxxListResult`, 5 × `TXxxPage`, 5 × `XxxPageOf` | mesma forma repetida | `TPage<T>` + um mapeador genérico de página (verificar se o serializador da Dext lida com record genérico instanciado; se não, manter records de wire por feature) |
| `TCustomerDto` | duplica `TCustomerResult` | porta de consulta devolve tipo da feature |
| Linha Trysil `TCustomerRow` + `Get` + `Refresh` | três viagens ao banco para uma leitura; Trysil não é usado em nenhum outro ponto | ADR: adotar Trysil de forma consistente ou mantê-lo só para conexões |
| Duas hierarquias de exceção | mapeamento HTTP cresce por classe | `EValidation`, `ENotFound`, `EStaleVersion`, `EConflict`, `EUnauthenticated`, `EForbidden`; mapear pela base |
| Ida-e-volta JSON na seleção do grid | recria o record a partir do JSON | binder guarda `TArray<T>` e busca por chave |
| Validação do desktop que replica o domínio | regras divergentes | desktop só valida presença; o servidor é a autoridade (422 exibido ao usuário) |
| `CreateCustomer` com transação inline | as demais usam `RunInTransaction` | uniformizar |

**Não introduzir** (custo sem benefício neste projeto): interface por use case;
mediator/command bus; repositório genérico `IRepository<T>` universal (a
própria Dext não tem); interface de view quando o controller pode ser
independente da view; `initialization` com auto-registro global (estado
mutável global e ordem de linkagem); binding por atributos da `Dext.UI` no
desktop (traria a Dext para o desktop e trocaria o padrão Rhema já validado);
record helpers por módulo sobre `TDextServices` (ocultam os helpers da Dext).

**Manter** (simples e corretos): use cases como classes concretas com
`Execute`; `RunInTransaction`; descoberta de controllers por RTTI; o contexto
de persistência por requisição com verificação de thread.

---

## Itens que dependem de verificação antes da implementação

1. O7 — ciclo de vida dos controllers registrados por `AddControllers` (teste de vazamento).
2. Serialização de records genéricos (`TPage<T>`) pelo serializador da Dext.
3. DI Scoped da Dext com o host loopback próprio (spike + integração + vazamento).
4. Colunas do `TRhemDataGrid` editáveis no designer (inspeção manual).
5. Qual monitor de vazamento o executor DUnitX usa hoje.

Nenhum desses itens deve ser assumido; cada um tem um teste ou inspeção
correspondente na fase em que é necessário.
