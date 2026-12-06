# Getting started

The initial repository is **a checked-in architectural reference, not yet a compiled full application**.

## Prepare

```powershell
git clone https://github.com/wilsonsantaluz/delphi-ai-blueprint.git
cd delphi-ai-blueprint
python scripts/validate.py fast
python scripts/new_module.py --name Suppliers --route suppliers --dry-run
```

Install Rhema VCL separately via [upstream installation instructions](https://github.com/wilsonsantaluz/rhema-vcl/blob/v0.1.0/docs/installation.md). Do not copy its sources or register packages over existing RhemAlice installations. Use an isolated IDE profile when appropriate.

## Compiling

Pascal core examples are designed for Delphi 13; they need a Windows Delphi build to verify. There are no compiled `.dproj`, database binaries or executable desktop demo in this initial GitHub scaffold. Before claiming end-to-end functionality, create the project group, pin and build Horse/Trysil, verify Firebird, implement routes and migrations, run DUnitX and execute the Rhema VCL GUI. See [validation](validation.md).

## Module generator

```powershell
python scripts/new_module.py --name Suppliers --route suppliers
python scripts/validate.py fast
```

This creates a bounded module skeleton under `src/generated/` with domain entity, repository interface, use-case contract, controller/view scaffold, route description, and test TODOs. The generated code is **not a finished repository implementation or a registered Delphi IDE project**.

## Existing reference example

`src/domain` and `src/application` provide a Customers entity, repository and transaction interfaces, and a use case exercising validation and optimistic concurrency without binding domain to Horse, Trysil or FireDAC. Adapters are documented in `docs/api` and `docs/architecture/persistence.md`.

## Validate

`fast` performs source/manifest/DFM/static architecture checks. `regression` and `full` never silently pretend to pass absent compiled tests/binaries. Do not run GUI automation or heavy benchmarks for a docs change.
