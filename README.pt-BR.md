# Delphi AI Blueprint

**Construa aplicações Delphi melhores. Gastando menos tokens.**

Um projeto open source de referência para **Delphi 13 VCL + Horse + Trysil + Firebird 5 Embedded + Rhema VCL**, com arquitetura modular, escopo de persistência por requisição, casos de uso, controllers REST, MVC no desktop, RBAC, auditoria, logs técnicos, migrações versionadas, concorrência otimista e fluxo de trabalho enxuto para agentes de IA.

> **Estado atual: demonstração funcional em Windows, não um ERP de produção.** Compila no Delphi 13 Release/Win32; **38** testes DUnitX de núcleo, **6** testes reais de persistência Firebird, **5** cenários de migração e **52** asserções de integração HTTP passam no host registrado, e `python scripts/validate.py full` termina com código 0. A evidência visual (Designer, paletas, claro/escuro) é o portão final separado. Veja [evidências e limites](docs/validation.md). Nenhuma release definitiva foi publicada.

## O que a demonstração faz

- Login seguro com senha derivada por hash, sessões com expiração/revogação e limitação de tentativas. **Sem credenciais fixas**: o primeiro administrador é criado localmente com segredo informado pelo operador.
- RBAC com negação por padrão para clientes, usuários, perfis, auditoria, logs técnicos e dashboard; a base fictícia inclui o perfil somente-leitura `readers`.
- CRUD de Clientes pelo desktop e pela API, com concorrência otimista via ETag/If-Match (`428`/`412`), detecção de duplicidade (`409`), paginação, busca e ordenação com lista branca.
- Administração de usuários e perfis, trilha de auditoria somente-anexação, log técnico com correlation ID e contadores do dashboard.
- Tema claro/escuro e paleta por usuário, persistidos pela API (cinco paletas Rhema).
- Geradores determinísticos de módulos e telas que nunca sobrescrevem arquivos em silêncio.

## Início rápido

Pré-requisitos: Delphi 13, PowerShell 5.1, Python 3.9+ e um checkout separado do [Rhema VCL v0.1.0](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0).

```powershell
powershell -NoProfile -File scripts/prepare-deps.ps1
powershell -NoProfile -File scripts/build.ps1 -Target All -RhemaVclRoot C:\Work\rhema-vcl
powershell -NoProfile -File scripts/bootstrap-demo.ps1   # solicita login/senha do administrador
powershell -NoProfile -File scripts/run-demo.ps1
```

O `bootstrap-demo.ps1` cria `build\demo\blueprint-demo.fdb`, aplica as migrações versionadas, insere dados fictícios e grava o hash da senha escolhida. O `run-demo.ps1` sobe a API em loopback, abre o desktop e encerra a API quando o desktop fecha. Detalhes em [primeiros passos](docs/getting-started.md).

Validação:

```powershell
python scripts/validate.py fast
$env:BLUEPRINT_TEST_EXE = (Resolve-Path build\Win32\bin\Blueprint.Tests.exe)
python scripts/validate.py full
```

## Arquitetura

```text
Desktop VCL + Rhema VCL   (sem acesso ao banco)
     | HTTP/JSON, ETag/If-Match
Horse API  (rotas, DTOs, middleware, correlation IDs)
     |
Application  (casos de uso, autorização, limites de transação)
     |
Domain  (entidades, invariantes, interfaces de repositório)
     ^
Infrastructure  (Trysil + FireDAC + Firebird 5 Embedded)
     ^
Bootstrap / escopo de requisição  (uma conexão e uma transação por requisição)
```

As dependências de código apontam para dentro. Repositórios não fazem commit; os casos de uso definem os limites de transação. Nenhuma conexão FireDAC é compartilhada entre threads de trabalho.

## Módulos

| Módulo | Demonstra |
|---|---|
| Clientes | Identidade UUID, validação, CRUD, versões ETag, paginação/busca/ordenação |
| Usuários | Ciclo de vida, hash de senha, atribuição de perfis, proteção contra auto-bloqueio |
| Perfis | RBAC com catálogo explícito de permissões, negação por padrão |
| Auth | Sessões, expiração/revogação, throttling, `/me`, catálogo de permissões |
| Auditoria | Eventos de negócio somente-anexação com ator e correlation ID |
| Logs | Diagnóstico técnico separado da auditoria; erros 500 inesperados registrados |
| Dashboard | Contadores somente leitura |
| Configurações | Tema e paleta por usuário |

## Documentação

- [Primeiros passos](docs/getting-started.md), [dependências](docs/dependencies.md), [validação](docs/validation.md)
- [Visão de arquitetura](docs/architecture/overview.md), [persistência](docs/architecture/persistence.md), [ADRs](docs/adr/README.md)
- [Contratos da API](docs/api/contracts.md), [OpenAPI](docs/api/openapi.yaml), [exemplos](docs/api/examples.md)
- [Ciclo CRUD do desktop](docs/standards/desktop-crud-lifecycle.md), [design system](docs/standards/desktop-design-system.md)
- [Criar um projeto a partir do blueprint](docs/guides/new-project.md), [fluxo de IA](docs/ai/workflow.md)

## Desenvolvimento assistido por IA

Um único [AGENTS.md](AGENTS.md) canônico; [CLAUDE.md](CLAUDE.md) o importa. Documentos são lidos apenas quando relevantes, geradores são determinísticos, o perfil `fast` é barato e os perfis `regression`/`full` são proporcionais à mudança. **Sem loops de screenshots, harnesses gráficos ou benchmarks para uma alteração visual de uma linha.**

## Limites

A API escuta apenas `127.0.0.1` e é uma demonstração: TLS, política de cookie/CSRF e endurecimento para rede externa não estão implementados. Linux e compiladores diferentes do Delphi 13 não foram verificados. Binários do Firebird e artefatos de build nunca são versionados. A aceitação visual/Designer continua sendo um portão separado e explícito.

## Licença

MIT — Copyright (c) 2026 Wilson Luz - WS Informatica. Contribuições, sugestões e pull requests são bem-vindos.
