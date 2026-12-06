# Pinned dependencies

Reference platform: Delphi 13 Florence, Windows Win32. Horse, Trysil/FireDAC and the Rhema desktop shell have now compiled in this blueprint; exact runtime checks and remaining gaps are in [validation](validation.md). Lockfiles live in `dependencies/`.

| Dependency | Version | Provenance | License |
|---|---|---|---|
| [Rhema VCL](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.0) | v0.1.0 | Public, separately released library; build and IDE install per its own guide | MIT |
| [Horse](https://github.com/HashLoad/horse) | 3.3.16 / `1a4157e0897a0d483ce02da1a15cdeff377e737f` | `dependencies/horse.lock.json` | MIT |
| [Trysil](https://github.com/davidlastrucci/Trysil) | v2.1.0 / `5db6fdbc37dc446a7bf4c364fd7dda2e9083e92a` | `dependencies/trysil.lock.json` | BSD-3-Clause |
| [Firebird Embedded](https://github.com/FirebirdSQL/firebird) | 5.0.4.1812 Win32 | `dependencies/firebird.lock.json`; SHA256 `e46747ee167fb0b305bf2a7cec70964fa2499f58a7e5f89e64ff0ebac8f4768a` | IPL/IDPL |
| Virtual TreeView | v8.5 | Indirect Rhema VCL dependency; managed by its own installer | MPL/LGPL upstream |
| FireDAC | Delphi 13 | Delphi IDE | Embarcadero terms |
| DUnitX | Delphi environment | Delphi IDE | Check local license |
| Python | Python 3 | Static scripts | Python license |

Prepare the **source** dependencies (not the proprietary IDE and not the Firebird binary):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/prepare-deps.ps1 -DryRun
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/prepare-deps.ps1
```

The script clones into ignored `build/deps`, checks exact Git commits and refuses modified tracked files. It does not install packages or modify the global library path. Confirm dependency licenses before shipping binaries.

**Firebird Embedded:** download only the matching official archive, check SHA256 against the lock, extract locally under `build/`, follow upstream runtime layout (`fbclient.dll`, `plugins/engine13.dll`) and deploy the matching license texts. Do not use an unverified third-party zip. No database or certificate is committed.

Rhema VCL is **not cloned by this script**: it has its own installer, Virtual TreeView pin, IDE profile and release process. Do not copy its icon resources into the blueprint.

Boss and Community Edition are not verified or required for the initial source preview. Linux remains a design target only.
