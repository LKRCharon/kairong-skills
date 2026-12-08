---
name: wetype-macos-customization
description: Customize and troubleshoot WeType on macOS, including a cached local CLI for selectable macBlue, rosePink, and wechatGreen themes on builds 657, 684, 689, and 697, guarded patches, signing, installation, post-color TIS checks, input-source recovery, and rollback.
metadata:
  version: "0.3.14"
---

# WeType macOS customization

This skill describes a local-test workflow for WeType on macOS. It keeps the
official bundle untouched, patches a work copy, signs every nested component
from the inside out, verifies the result, and only then installs it as a macOS
input method.

## Compatibility

The skill name stays stable across WeType releases. Compatibility belongs to
the skill version and its bundled patch profiles:

| Skill version | WeType version | Support level |
| --- | --- | --- |
| v0.3.14 | 2.2.3 (657), 3.0.1 (684), 3.0.2 (689), and 3.0.3 (697) | Local CLI caches signed themes, checks Settings startup and stable TIS selection, and guides source recovery. Build 697 also patches decoded Dart snapshot colors. |
| v0.3.14 | Other builds | Workflow is reusable. Derive and validate build-specific offsets and resource counts before patching. |

A later WeType build may retain enough of the same layout for this workflow to
apply, but native offsets, Flutter AOT instructions, asset records, signing
targets, or entitlements can change. Identify the package first. The scripts check the
exact version and source bytes for the selected profile. Re-derive a compatibility profile when they fail, then
record the build under the same skill instead of creating a new skill.

## Ownership and sharing boundary

- Use a legally obtained official WeType package and a machine/account the
  operator is authorized to modify.
- Share this skill, patch source, offset map, and generic scripts. Do not share
  Tencent's app binary, user dictionaries, private keys, exported `.p12`
  files, provisioning profiles, or a signed personal bundle.
- Apple Development signing is for local development/testing. It is not the
  Tencent Developer ID identity and does not grant distribution or notarization
  rights. Full original host trust requires the original signing identity.
- Do not claim that one successful TextEdit or Edge test proves every protected
  host will accept the modified input method.

## Read first

Load the references that match the task:

- `references/657-reverse-engineering.md`: exact 657 binary/resource map,
  offsets, color encodings, and architecture rules.
- `references/684-reverse-engineering.md`: 684 binary/resource map and the
  validation history.
- `references/689-reverse-engineering.md`: 689 fingerprints, offsets, asset
  compatibility, and validation results.
- `references/697-reverse-engineering.md`: 697 fingerprints, thin-file offsets,
  source-color counts, and validation results.
- `references/xcode-signing.md`: Apple Account, Xcode, certificate/private-key
  recovery, entitlements, and signing pitfalls.
- `references/installation-and-troubleshooting.md`: installation, enabling,
  TIS/LaunchServices diagnosis, missing input-menu entries, global switching
  failures, cross-app failures, and rollback.
- `references/deep-customization.md`: how to add a customization or adapt a
  later build while keeping patches guarded and reproducible.
- `references/version-adaptation-and-acceptance.md`: compare prior evidence,
  identify encodings, and record independent startup, rendering, and input gates.
- `references/theme-picker.html`: offline visual comparison of the three
  palettes and their separate surface gradients.
- `references/cli.md`: one-time CLI setup, direct theme commands, and recovery
  behavior.
- `scripts/assist_tis_check.sh`: guided System Settings recovery and a full
  post-color recheck when TIS registration is missing or unstable.
- `scripts/check_input_source_state.sh`: live shortcut and TIS checks independent
  of the installed theme-patch verifier.
- `scripts/aot_snapshot_colors.pl`: patches and verifies six decoded Dart color
  values on build 697 and guards the original values on older builds.
- `scripts/check_settings_launch.sh`: starts and stops its own hidden Settings
  instance to detect immediate startup failures.
- `references/runtime-theme.md`: findings on built-in runtime color controls
  and the limits of changing a running WeType process.
- `Contribution.md`: required color extraction, profile, patch, and validation
  steps for a new theme.

For the Appearance settings preview, use the theme's
`appearanceSelectedBackground` as the selected candidate fill. Keep it tied to
`nativeCandidate`; do not substitute the first, lightest gradient stop.
On build 697, the builder encodes this color and the related settings accents
as Dart signed variable-length integers. Prior raw ARGB writes crashed the
Settings app. Builds 657, 684, and 689 retain the original snapshot fields
until the new encoding has also been validated in those versions.

## Canonical workflow

### 0. Configure the local CLI once

The `wetype-theme` CLI automates the validated build, signing, installation,
and post-color check. Verify an untouched official bundle, configure it once,
and install the short command:

```bash
/bin/bash scripts/wetype-theme install-cli
wetype-theme configure --official "/path/to/WeType-official.app"
wetype-theme doctor
```

After configuration, a theme change is one command:

```bash
wetype-theme apply macBlue
```

The command reuses a verified signed cache when available. On a cache miss, it
builds from the verified official source, signs and verifies the candidate,
then stores it for later switches. Before installation the wrapper checks the
signed candidate's Settings startup; afterward it checks the installed
signature, shortcut bindings, TIS state, and Settings startup. Installation
requests administrator authentication. If TIS registration needs refreshing, the CLI opens Keyboard settings,
waits for the source refresh, and reruns the full check. It does not open
TextEdit. Read `references/cli.md` for options and behavior.

### 1. Prepare and identify the package

Set paths in the operator's shell. Keep the work directory on a local path
outside iCloud Drive or another FileProvider-synced folder. FileProvider may
attach Finder metadata to nested bundles, which strict code-signature checks
reject. Never point a patcher at the installed app:

```bash
ROOT="/path/to/wetype-work"
OFFICIAL="$ROOT/WeType-official.disabled"
BUILD=$(/usr/bin/plutil -extract CFBundleVersion raw -o - "$OFFICIAL/Contents/Info.plist")
CUSTOM="$ROOT/WeType-$BUILD-custom.bundle"
ENTITLEMENTS="$ROOT/signing-entitlements"
BACKUPS="$ROOT/backups"
```

Check the version and bundle shape before any patch:

```bash
/usr/bin/plutil -extract CFBundleShortVersionString raw -o - \
  "$OFFICIAL/Contents/Info.plist"
/usr/bin/plutil -extract CFBundleVersion raw -o - \
  "$OFFICIAL/Contents/Info.plist"
/usr/bin/file "$OFFICIAL/Contents/MacOS/WeType"
/usr/bin/lipo -info "$OFFICIAL/Contents/MacOS/WeType"
/usr/bin/codesign --verify --deep --strict "$OFFICIAL"
```

The 3.x scripts select build 684 for `3.0.1`, build 689 for `3.0.2`, and
build 697 for `3.0.3`. All profiles expect universal `arm64 x86_64` main and
Flutter AOT executables.
Keep a separate untouched official copy and compare its hashes with the
reference for that build. For an unlisted build, derive and validate a
profile before patching.

For WeType `2.2.3 (657)`, use `references/657-reverse-engineering.md` and the
matching `*_657` scripts instead.

### 2. Build from the official copy

The builder applies a selected palette (`macBlue`, `rosePink`, or
`wechatGreen`; default `rosePink`) to a fresh copy of the official WeType
bundle. It checks for the expected source bytes before patching:

```bash
/bin/bash scripts/build_wetype_3.sh "$BUILD" "$OFFICIAL" "$CUSTOM"
```

The build phase needs the macOS Command Line Tools (`lipo`, Perl, and clang),
not a working Swift toolchain. The PNG patcher is compiled from Objective-C.
Full Xcode is needed only when the operator must create or recover an Apple
Development signing identity.

The builder does the following in order:

1. Check the version and reject `/Library/Input Methods/WeType.app` as input.
2. Copy the official bundle to a temporary build directory.
3. Thin the universal `WeType` executable into arm64 and x86_64 files.
4. Patch native V-menu and voice constants in each thin file, then rebuild the
   universal executable.
5. Patch the Flutter AOT `App.framework` arm64 and x86_64 slices separately.
6. Patch SVG and PNG settings assets.
7. Patch named colors in `Assets.car`.
8. Run resource/version checks and emit the custom bundle only at the end.

Do not use broad `sed`, `perl -pi`, or string replacement across a Mach-O file.
Every binary patch must assert the expected old bytes, accept the exact target
bytes when rerun, and identify the architecture and thin-file offset.

### 3. Create or recover a local signing identity

Check the identity and its private key:

```bash
/usr/bin/security find-identity -v -p codesigning
/usr/bin/security find-certificate -a -p -c "Apple Development" \
  | /usr/bin/openssl x509 -noout -subject -nameopt RFC2253 \
  2>/dev/null || true
```

If `/Applications/Xcode.app` is absent, install Xcode and sign in under Xcode >
Settings > Accounts before attempting identity recovery. Point `xcode-select`
at the full Xcode developer directory after installation; Command Line Tools
alone cannot perform the automatic-signing recovery build.

Use the full identity name or SHA-1 printed by `find-identity`, not the short
code in parentheses in the certificate display. Read the Team ID from Xcode's
team selector or the `TeamIdentifier` of an automatically signed sample app.
If the certificate appears in Keychain but `find-identity` reports zero valid
identities, the private key is missing or not paired. Follow
`references/xcode-signing.md`; the verified recovery path is a minimal
automatically signed macOS Xcode project built with
`xcodebuild -allowProvisioningUpdates`.

Create generic entitlements using the operator's Team ID:

```bash
/bin/bash scripts/create_entitlements.sh "$ENTITLEMENTS" "$TEAM_ID"
```

Do not copy another person's Team ID into a new signature. Do not sign with
`codesign --sign -`; ad-hoc signatures commonly make input work in one host but
fail in another and discard the original trust boundary.

### 4. Sign inside out

Sign with the operator's identity:

```bash
/bin/bash scripts/sign_wetype_3.sh "$BUILD" \
  "$CUSTOM" "$IDENTITY" "$ENTITLEMENTS"
```

The script signs Settings and Feedback subtrees, Sparkle leaves and framework,
root frameworks, `BinaryDelta`, helper executables and apps, FinderSync, and
the top-level WeType app last. Use `--timestamp=none` for local testing and
preserve the appropriate entitlements for each nested target.

### 5. Verify before installation

```bash
/bin/bash scripts/verify_wetype_3.sh "$BUILD" "$CUSTOM"
/usr/bin/codesign --verify --deep --strict --verbose=2 "$CUSTOM"
/usr/bin/codesign -d --verbose=4 "$CUSTOM" 2>&1 \
  | /usr/bin/grep -E 'Authority|TeamIdentifier|Identifier'
```

Verification must cover version, both main architectures, native voice/V-menu
bytes, both Flutter slices, `Assets.car`, the connect icon, FinderSync, and a
valid deep signature. A successful build is not yet an installed result.
When adding a new build or changing the Settings AOT patch, launch the signed
candidate's Settings app and inspect the affected controls and Appearance
preview. Compare the previous profile's source **and target** bytes and the
actual encoding before reusing a mapping. Follow
`references/version-adaptation-and-acceptance.md`; a signature, byte checks,
and a live process do not prove that the window renders correctly.

### 6. Install and enable from Terminal

Install only the verified custom bundle, using the user's Terminal:

```bash
/bin/bash scripts/install_wetype_and_check.sh \
  "$CUSTOM" "/Library/Input Methods/WeType.app" "$BACKUPS"
```

The wrapper checks candidate Settings startup, requests administrator
authentication for the install, then runs `check_after_color_change.sh` and a
separate installed Settings startup check as the logged-in user. The installer creates and
verifies a dated backup, stages and verifies the new bundle, restores
`root:wheel`, replaces the app, and restarts input-method processes. It does
not require a full computer reboot. Use this wrapper for every color change.

The wrapper runs the required check automatically. If the shortcuts are
correct but WeType is unselected, duplicated, missing, or drops during the
5-second confirmation, `assist_tis_check.sh` opens Keyboard settings and guides
the source refresh. It waits for you to remove and re-add WeType, select it,
then reruns the full check. A one-shot `TISSelectInputSource` result is not
accepted as recovery. To recheck an existing installation, run it directly as
the logged-in user:

```bash
/bin/bash scripts/check_after_color_change.sh
```

To run the guided TIS recovery on an existing installation:

```bash
wetype-theme tis-check
```

This command checks shortcut bindings and live TIS independently of the
installed theme-patch verifier. Use `wetype-theme status` for the bundle,
signature, patch, and input-source check. Use `wetype-theme settings-check`
to check Settings startup separately. Neither command verifies visible colors
or physical Control-Space switching.

It verifies the installed signature and theme, Control-Space/Control-Option-Space
bindings, and exactly one WeType Pinyin TIS row with `enabled=true` and
`selected=true` on two reads five seconds apart. If it fails, inspect the
bindings in System Settings. When the bindings are correct but WeType is not
selected or does not stay selected, keep ABC, remove and re-add the single
WeType row, finish the editor, explicitly select WeType, then rerun the check.
Do not report the theme change as complete until this check and the wrapper's
installed Settings startup check pass. For a new build or changed Settings
patch, report the actual observed colors separately. TIS and process survival
do not prove physical Control-Space switching; for a new installed build, ask
the user to confirm both switch directions in their current context. Do not
open TextEdit just to confirm a routine color change.

### 7. Optional input compatibility check

Use TextEdit, Edge, or the user's real target host only when input switching or
typing is reported to fail, or when host compatibility is specifically being
tested. Record the host, input source, process, signature, and failing surface.
Do not infer global compatibility from one successful host.

## Deep customization routing

Start with the surface map rather than guessing where a green pixel came from:

| Surface | Layer | Correct method |
| --- | --- | --- |
| Candidate selected background | native ARM64/x86_64 plus `Assets.car` | patch main thin slices and named color records |
| Native voice ripple | `Contents/MacOS/WeType` | patch normalized floating-point channel constants in both slices |
| Appearance `ExampleBox` | Flutter `App.framework` AOT | patch four instruction groups per architecture |
| Settings selected controls and Appearance candidate fill (697) | Flutter `App.framework` serialized Dart colors | use `aot_snapshot_colors.pl` and preserve each record's byte width |
| Common/multi-device/phone buttons | Flutter `App.framework` AOT | patch their separate start/end groups |
| Settings SVG icon | Flutter assets | guarded literal replacement |
| Settings connect computer/phone icon | Flutter PNG asset | preserve alpha, recolor non-transparent pixels |
| Other settings pages | inspect owning Flutter/native layer first | do not inherit an older build's offsets or verification claims |

Flutter AOT gradient instructions and the decoded 697 snapshot colors have
separate per-build guards. The snapshot is serialized data, not a raw ARGB
table. Use the Dart 3.3.4 signed integer encoding and preserve the following
byte; a raw ARGB replacement can crash Settings. Launch and inspect Settings
when validating any new build or snapshot profile.

For any new surface:

1. Capture the exact screen and identify which child app/window owns it.
2. Search text/color strings in resources first.
3. Inspect both architectures with `otool`, `strings`, `xxd`, and the available
   disassembler.
4. Thin the relevant universal file before using virtual addresses or offsets.
5. Confirm the old bytes or literal occur at the intended count.
6. Patch one layer at a time and preserve gradient hierarchy.
7. Build from a separate official copy, then sign, verify, and test the actual
   host before claiming end-to-end support.
8. Add the finding to the reference before sharing the skill.

The rosePink profile keeps separate gradient stops for each surface:

```text
ExampleBox:       #FFA9CA -> #F46D9C -> #D92D70 -> #B71D56
Buttons:          #F46D9C -> #A91650
Native voice:     #FF6D9C -> #A91650
Solid icon/accent:#D92D70
Pale background:  #FFF0F5
```

For AOT channels, ARM64 values are often `MOVZ` fragments and x86_64 values
may be immediates or ASCII. For native voice and `Assets.car`, colors are
normalized `channel / 255` IEEE-754 little-endian doubles. Do not convert a
fat-file virtual address directly into a file offset.

The original macBlue profile was built, signed, installed, and checked visually
on build 684. Follow the layered tests above to verify the selected theme in
your host applications.

## Bug triage

Use `references/installation-and-troubleshooting.md` and follow this split:

- Build fails with an unexpected byte: likely wrong version, wrong slice, or
  an already patched/unrelated package. Stop; do not force the patch.
- `codesign` reports `resource fork, Finder information, or similar detritus`
  for a copied official bundle: check whether FileProvider added
  `com.apple.FinderInfo` to the work copy. Recopy to a local, non-synced path
  and verify it there. Do not strip metadata from the installed app.
- Signature fails: inspect the first failing nested path, check the identity has
  a private key, restore entitlements, and sign inside out. Never add `--deep`
  to the signing operation as a shortcut.
- Settings preview and candidate colors differ: candidate rendering is native
  or `Assets.car`; patching Flutter alone cannot fix it.
- Control-Space fails in every app and WeType is missing from the input menu:
  compare the actual menu with System Settings and TIS. Follow the input-source
  recovery section in `references/installation-and-troubleshooting.md`; a
  running process and `enabled=true` alone do not establish working switching.
- Candidate colors appear in TextEdit but another app cannot type: first inspect TIS
  duplicates, the process paths reported by `diagnose_tis.sh`, LaunchServices
  paths, and host trust. Do not delete dictionaries or caches first.
- WeType is absent from `pgrep`: it may be lazy-started. Absence alone is not
  evidence of a stale process.
- Voice color differs from the selected profile: the native `VoiceRippleView`
  constants were missed; App.framework changes do not reach that view.
- A gradient becomes a flat block: several stops were flattened;
  restore the four-stop or two-stop hierarchy above.
- A post-reboot failure appears: verify TIS registration, enabled/selected
  input sources, installed version, and signature before changing data.

Rollback only to a dated backup that was verified before replacement:

```bash
sudo /bin/rm -rf "/Library/Input Methods/WeType.app"
sudo /usr/bin/ditto "/path/to/verified-backup.bundle" \
  "/Library/Input Methods/WeType.app"
sudo /usr/sbin/chown -R root:wheel "/Library/Input Methods/WeType.app"
sudo /usr/bin/codesign --verify --deep --strict \
  "/Library/Input Methods/WeType.app"
```

## What the shareable package excludes

The package must not contain `WeType.app`, `.bundle` outputs, dictionaries,
Application Support data, Keychain exports, private keys, personal Team IDs,
or machine-specific absolute paths. Before sharing, run a search for email
addresses, SHA-1 identities, `/Users/`, `/Library/Input Methods/`, and private
certificate material; only generic examples should remain.
