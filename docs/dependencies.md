# Dependencies and reproducibility

Target: Delphi 13 Florence, Win32, Windows desktop/API for reference builds. Linux server is a future adapter target, not verified.

| Dependency | Status | Source and licensing |
|---|---|---|
| [Rhema VCL v0.1.0](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0) | Official release | MIT, external checkout/package. Its dependency Virtual TreeView v8.5 has independent licensing |
| Trysil 2.1.0 | Referenced, not yet built in blueprint | [RhemAlice Food decision](https://github.com/wilsonsantaluz/food-system/blob/main/docs/adr/0014-trysil-orm.md): commit `5db6fdbc37dc446a7bf4c364fd7dda2e9083e92a`, BSD-3-Clause. Verify upstream repository URL and corresponding lock before downloading |
| Firebird 5 Embedded | Referenced, not bundled | Firebird 5.0.4.1812 Win32 from official Firebird downloads, under IPL/IDPL; checksum must be checked against a trusted published artifact before use |
| Horse | Planned HTTP transport | Obtain latest compatible vetted release from [HashLoad Horse](https://github.com/HashLoad/horse); pin a specific commit **after** local compilation, not an invented version |
| DUnitX | Tests | Bundled with Delphi / environment; verify IDE distribution |
| FireDAC | Database adapter | Installed with Delphi, subject to Embarcadero terms |
| Python 3 | Static tooling | Standard library only; no pip dependency for scaffold checks |

Do not copy sources from Rhema VCL or the restaurant system. External dependency management must not reconfigure the user's existing IDE or overwrite shared BPLs. Default install/build artifacts under ignored `build/`.

**Not verified:** Boss installation, Community Edition, Horse/Trysil integration, Firebird runtime and Linux target. These are integration checks, not presumed supported platforms.
