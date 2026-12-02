# Runtime Theme Feasibility

## Findings

Read-only inspection of the local WeType 3.0.2 (689) package found no
preference key for the brand accent or candidate palette. The Flutter AOT
framework contains standard Flutter `ThemeData`, `colorScheme`, and
`themeMode` symbols; the persisted `themeMode` path appears to control the
ordinary light/dark interface, not WeType's brand palette. The customized
palette is otherwise stored across native executable constants, Flutter AOT,
`Assets.car`, and SVG/PNG assets.

The installed app is signed with the hardened runtime, and macOS System
Integrity Protection is enabled on the inspected host. Changing a running
process without replacing its bundle would require a supported WeType theme
hook or code injection. No supported hook was found in the inspected package;
injection would be an unsupported path that could weaken the input method's
security and stability.

## Current Improvement

The CLI caches a signed candidate by hashes of the official source files, the
build/patch/sign/verify scripts, the palette data, the selected theme, and the
signing identity. Switching among already-built themes still installs the
selected bundle and restarts input-method processes, but it skips rebuilding
and re-signing. A WeType source or patch-profile change creates a new cache
entry and still requires a fresh validated build.

This is not live recoloring of an already-running WeType process. Revisit that
only if Tencent exposes a supported runtime theme API or a future package
contains a user-configurable brand-color resource.
