# Pinned dependencies

Reference platform: Delphi 13 Florence, Windows Win32. The authoritative dependency state and host evidence are in [validation](validation.md). Lockfiles live in `dependencies/`.

| Dependency | Version | Provenance | License |
|---|---|---|---|
| [Rhema VCL](https://github.com/wilsonsantaluz/rhema-vcl/releases/tag/v0.1.2) | v0.1.2 | Public, separately released library; build and IDE install per its own guide | MIT |
| [Dext](https://github.com/dotpas/dext) | v1.0.1 / `27039a5f5d796f2ee86876f5ae81c0459ae17673` | `dependencies/dext.lock.json` | Apache-2.0 |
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

## Project files (.dproj)

- `<ProjectVersion>` in every `.dproj` must match the installed IDE. **Delphi 13 Florence (Studio 37.0) writes `20.4`.** A project declaring another generation (for example `20.3`, written by Delphi 12.3) makes the IDE access-violate in `Xml.XMLIniFile.FindXmlNodeOrAdd` when it saves the project as the first step of Compile All — the blueprint projects are not at fault, the project metadata is.
- Keep the IDE-native skeleton: `ProjectExtensions` with `Borland.Personality`, `Borland.ProjectType` and `BorlandProject/Delphi.Personality`, the `Base`/`Debug`/`Release` `BuildConfiguration` items and `DCCReference` entries for every unit of the project. Minimal hand-written MSBuild files compile from `msbuild` but are not what the IDE expects to save.
- Do not hand-edit version or personality nodes to "fix" an IDE load/save error; open the project once in the matching IDE and save it, or adopt the structure the IDE writes.
- `scripts/build.ps1` and the group project keep working with the native form; build settings (`DCC_UnitSearchPath`, `DCC_DcuOutput`, `DCC_ExeOutput`) live in the `Base` property group.
- The same defect existed in the owner's local `C:\Work\rhema-vcl` checkout (five owned project files at 20.3) and was corrected there on 2026-12-06. The fix was published in Rhema VCL **v0.1.1** (tag `v0.1.1`); `v0.1.2` is a sample-only patch adding the ComponentGallery toolbar behaviour, so either tag is valid for the blueprint. v0.1.0 still carries the 20.3 project files and will trigger the access violation. Use v0.1.1 or later for any checkout opened in Delphi 13.
