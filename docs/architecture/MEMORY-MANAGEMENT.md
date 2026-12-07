# Memory management and ownership

Normative. Delphi Win32 has no garbage collector: every object has exactly one
owner, and that owner is visible in the code.

## The rules

1. **One owner per instance.** An instance is owned by exactly one of the
   following: a field freed in the destructor, a local freed in `try/finally`,
   a VCL `Owner`, interface reference counting, or a container with
   `OwnsObjects`. Never by two.
2. **Do not mix object and interface references to the same instance.** If a
   class implements an interface through `TInterfacedObject`, keep only
   interface references to it, or derive from a non-counted base and free it
   explicitly. Holding both an object field and an interface "keep-alive" field
   is legacy debt (`TApiScope`), not a pattern.
3. **Free in reverse order of creation**, consumers before what they consume.
4. **Whoever creates, frees**, unless the creation function documents a
   transfer: `// Caller owns the returned object.` in the interface section.
   Borrowed parameters are never freed by the callee.
5. **Everything created in `Create`, `Bind` or `FormCreate` is released in
   `Destroy` or `FormDestroy`**, or is a `TComponent` created with `Self` as
   Owner.
6. **Records and dynamic arrays for data.** DTOs, inputs, results, rows and
   pages are records or `TArray<T>`: managed, copied, never freed. Use classes
   only for behavior or identity (entities, services, controllers, views).
7. **Debug builds report leaks.** Every executable and test runner sets
   `ReportMemoryLeaksOnShutdown := True` under `{$IFDEF DEBUG}`. A leak report
   is a defect, not noise.

## Patterns

| Situation | Pattern |
|---|---|
| Temporary object (`TJSONObject`, `TFDQuery`, `TStringList`) | local + `try/finally Free` |
| Object returned to the caller | document "caller owns"; caller uses `try/finally` |
| Port or service (repository, gateway, UoW, policy) | interface, reference counted; no `Free` |
| Use case in the API | created and freed by the caller (`try/finally`), or registered **Scoped** in Dext; never Transient |
| Screen controller | field of the frame, freed in the frame's destructor; or created with the frame as Owner if it is a `TComponent` |
| Generic helper attached to a view (`TGridBinder<T>`) | `TComponent` descendant with the frame as Owner |
| VCL control created at runtime (data-driven content only) | `Owner` = form/frame and `Parent` set |
| Collection of objects | `TObjectList<T>.Create(True)` or `TCollections.CreateObjectList<T>(True)`; state `OwnsObjects` explicitly |
| Domain entity from a repository | `FindById` transfers ownership; the use case frees it in `finally` |
| Trysil-tracked rows | owned by the Trysil context identity map; never freed manually |
| Back reference that would form a cycle | `[Weak]` interface reference, or a plain object pointer documented as borrowed |
| Anonymous method queued with `TThread.ForceQueue`/`Queue` | must not capture an object that can be destroyed first; check a guard or cancel on destroy |

## Lifetimes

| Scope | Lives | Examples |
|---|---|---|
| Process (API) | from start to stop | configuration, connection definition, dummy password hash |
| Request (API) | one HTTP request, one worker thread | persistence context (one FireDAC connection), identity, policy, repositories, use cases |
| Session (desktop) | sign-in to sign-out | HTTP client, session info |
| Screen (desktop) | while the frame is shown | frame, controller, grid binder |

A request-scope object never escapes its request. A FireDAC connection never
crosses threads (`TRequestPersistence.CheckThread` enforces it).

Long-lived objects outlive their users. The desktop HTTP client must be freed
**after** the main form and its frames, not before them.

## Dext lifetimes (API only, verified in `Dext.DI.Interfaces.pas`)

- Interface registrations are reference counted.
- Class registrations: Singleton and Scoped instances are freed by the
  container; **Transient class instances are not freed**. Never register a
  class-typed service as Transient.
- A request's scope is released at the end of the request: never keep a scoped
  service in a singleton.
- Not yet verified: how controllers registered by `AddControllers` are
  released. Verify with a leak report before relying on it.

## Known debt (audit 2026-12, §1.3)

| Id | Defect | Status |
|---|---|---|
| O1 | eight desktop screen controllers created in `Bind`/`Create` are never freed (leak on every navigation) | open |
| O2 | `Blueprint.Desktop.dpr` frees the HTTP client before the main form and its frames | open |
| O3 | no `ReportMemoryLeaksOnShutdown` in debug builds | open |
| O4 | `TApiScope` mixes object and interface references and frees manually in order | open |
| O5 | `ForceQueue` closure in `Main` captures the form | open |
| O6 | API controller actions named `Create` hide the constructor | open |
| O7 | lifetime of Dext-activated controllers not verified | open |

Fix these before moving any file (refactoring phase 0).
