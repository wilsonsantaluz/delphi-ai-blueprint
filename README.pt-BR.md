# Delphi AI Blueprint

**Construa aplicações Delphi melhores. Gastando menos tokens.**

Um projeto open source de referência para **Delphi 13, Clean Architecture, DDD, Horse, Trysil, Firebird Embedded e Rhema VCL**, com geradores determinísticos, contratos de API, documentação enxuta para agentes e validação proporcional.

> **Estado atual: prévia arquitetural.** Os exemplos Pascal, o servidor mínimo Horse, a migração Firebird e os templates VCL ainda precisam de compilação e homologação no Delphi 13. Esta versão não é um ERP pronto para produção.

## Bibliotecas

- [Rhema VCL v0.1.0](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0): componentes visuais, temas, DataGrid e **63 ícones originais**. Utilizado como dependência externa sem duplicar seus fontes ou recursos.
- Horse 3.3.16: API REST (código de health check disponível).
- Trysil v2.1.0 e Firebird 5 Embedded: adaptadores de persistência planejados e dependências fixadas para validação local.

## Organização

```text
Desktop (VCL + Rhema VCL)
    → Horse REST API → Casos de uso → Entidades e interfaces
                       ← Trysil / FireDAC / Firebird Embedded
```

O desktop não acessa diretamente o banco. As regras ficam nas entidades e casos de uso, não nos formulários nem nos handlers HTTP. Cada requisição tem seu próprio escopo de persistência. Autorização, auditoria e controle de versão fazem parte do contrato.

## Exemplos e ferramentas

```powershell
python scripts/validate.py fast
python scripts/new_module.py --name Suppliers --route suppliers --dry-run
python scripts/new_screen.py --name Suppliers --dry-run
powershell -NoProfile -File scripts/prepare-deps.ps1 -DryRun
```

O primeiro módulo de referência é **Clientes**, com entidade, interfaces, casos de uso, erros de domínio e testes DUnitX ainda não executados. Há também contratos para Usuários, Perfis, Auditoria e Logs.

O padrão de tela é grid em tela cheia, editor embutido em Novo/Editar, botões Salvar/Cancelar e ícones Rhema vinculados aos tokens do tema. Os formulários usam controllers.

Leia [README em inglês](README.md), [primeiros passos](docs/getting-started.md), [guia de IA](docs/ai/workflow.md) e [validação](docs/validation.md).

## Licença

MIT — Copyright (c) 2026 Wilson Luz - WS Informatica. Contribuições, sugestões e pull requests são bem-vindos.
