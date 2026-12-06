# Delphi engineering references

Read on demand; not agent startup context. These are conceptual references, not copied implementations or claims of author endorsement.

- Cesar Romero, [Domain Model e CQRS](https://www.cesarromero.com.br/articles/enterprise-patterns-delphi/): lightweight persistence state, rich domain behavior, isolated tests and separate query/command responsibilities. Adapt to Trysil rather than copying Dext APIs.
- [Dext Framework](https://github.com/dotpas/dext): evaluate typed binding, composition and modern Object Pascal patterns as architectural inspiration.
- Marco Cantù, [Object Pascal Handbook](https://www.marcocantu.com/objectpascalhandbook/): language idioms, RTTI, generics, interfaces and ownership.
- Daniele Teti, [DelphiMVCFramework](https://github.com/danieleteti/delphimvcframework): typed controllers and REST architecture as comparative reference.
- [Spring4D](https://github.com/spring4d/spring4d): DI and collections reference; no mandatory dependency.
- [Horse request/response](https://github.com/HashLoad/horse/blob/master/doc/request-response.md): Body<T> retrieves attached object, not automatic DTO binding.
- [Jhonson](https://hashload.github.io/horse-doc/en/middlewares/jhonson/): JSON middleware.
- [SwagDoc](https://hashload.github.io/horse-doc/en/middlewares/swagdoc/): OpenAPI and Swagger UI/Scalar; verify compatibility against pinned Horse before adoption.

The implementation contract is our own architectural decision. Upstream examples and APIs must be checked at pinned versions before use.
