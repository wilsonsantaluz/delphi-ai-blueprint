# Delphi engineering references

Read on demand; not agent startup context. These are conceptual references, not copied implementations or claims of author endorsement.

- Cesar Romero, [Domain Model e CQRS](https://www.cesarromero.com.br/articles/enterprise-patterns-delphi/): lightweight persistence state, rich domain behavior, isolated tests and separate query/command responsibilities. Adapt to Trysil rather than copying Dext APIs.
- [Dext Framework](https://github.com/dotpas/dext): the project's sole HTTP framework (pinned v1.0.1). Verify attribute controllers, DI, binding and OpenAPI against the pinned sources.
- Marco Cantù, [Object Pascal Handbook](https://www.marcocantu.com/objectpascalhandbook/): language idioms, RTTI, generics, interfaces and ownership.
- Daniele Teti, [DelphiMVCFramework](https://github.com/danieleteti/delphimvcframework): typed controllers and REST architecture as comparative reference.
- [Spring4D](https://github.com/spring4d/spring4d): DI and collections reference; no mandatory dependency.

The implementation contract is our own architectural decision. Upstream examples and APIs must be checked at pinned versions before use.
