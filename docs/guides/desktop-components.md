# Desktop design-time components

The shell's menu buttons are `TBlueprintNavButton`
(`src/desktop/Core/Blueprint.Desktop.Core.NavButton.pas`). It is a
`TRhemButton` with one extra published property, `Route`, which is the
identifier of the screen the button opens. Screens declare their route in
`class function Descriptor`. `Blueprint.Desktop.Modules` registers them, and
the shell opens `Modules.TryFind(Button.Route)`. Navigation never uses `Tag`,
`HelpKeyword` or captions.

## Packages

| Package | Kind | Contains | Requires |
|---|---|---|---|
| `packages/BlueprintDesktopR` | runtime only | `Blueprint.Desktop.Core.NavButton` | `rtl`, `vcl`, `RhemaVCLR` |
| `packages/BlueprintDesktopD` | design only | `Blueprint.Desktop.Register` (palette page *Delphi AI Blueprint*) | `rtl`, `vcl`, `designide`, `BlueprintDesktopR` |

The application does **not** link these packages. It compiles the unit from
source, and `Blueprint.Desktop.dpr` calls `RegisterClasses` so that the DFM
streamer can create the button at runtime.

## Installing in the IDE (manual, once per machine)

1. Install Rhema VCL v0.1.2 first (`RhemaVCLR370.bpl` / `RhemaVCLD370.bpl`).
2. Open `Blueprint.groupproj`, then build `BlueprintDesktopR` and then `BlueprintDesktopD`. By default the IDE writes the BPL and DCP to its public `Bpl`/`Dcp` folders, so the design package finds its runtime package.
3. Right-click `BlueprintDesktopD` and choose **Install**.
4. Open `Shell/Blueprint.Desktop.Shell.Main.dfm`. The menu buttons should show a **Route** property in the Object Inspector.

Without the design package, the IDE cannot open `Shell.Main.dfm` as a form: it reports that the class `TBlueprintNavButton` is not found. The headless build is not affected.

## Headless build

```
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1 -Target Packages
```

This build sends the BPL/DCP output to `build\Win32\{bpl,dcp}` and never writes
to the IDE folders. It needs `RhemaVCLR.dcp` from an installed Rhema v0.1.2.
`-Target All` includes it.

## Adding a menu entry

1. Make the screen's `Descriptor` return a new, unique route, and register the frame class in `Blueprint.Desktop.Modules`.
2. In the IDE, drop a `TBlueprintNavButton` in the shell's menu panel, set `Route` to the same value, and assign `OnClick = NavigateClick`.
3. `TNavigationTests` fails if a button's route has no registered screen, or if a registered screen has no button.
