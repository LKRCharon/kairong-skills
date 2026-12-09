# WeType Theme CLI

The CLI wraps the validated local workflow. It never downloads WeType,
modifies the official source bundle, stores credentials, or changes the
installed app without an explicit `apply` command.

## One-time setup

Use an untouched official Tencent-signed bundle whose source fingerprints match
the selected build profile, including WeType 3.0.3 (697). The CLI checks its bundle ID, version, Tencent
Team ID, and hashes for the main executable, Settings `App.framework`,
`Assets.car`, and connect icon.

```bash
/bin/bash scripts/wetype-theme install-cli
wetype-theme configure --official "/path/to/WeType-official.app"
wetype-theme doctor
```

If more than one valid Apple Development identity exists, choose its SHA-1
from `security find-identity -v -p codesigning`:

```bash
wetype-theme configure --official "/path/to/WeType-official.app" \
  --identity "0123456789ABCDEF0123456789ABCDEF01234567"
```

The Team ID is read from that certificate. The CLI stores only local paths,
the identity SHA-1, and Team ID in
`~/Library/Application Support/WeTypeCustomization/cli-config.plist`; no
private key or password is copied.

## Commands

```text
wetype-theme list
wetype-theme plan macBlue
wetype-theme build macBlue
wetype-theme cache-all
wetype-theme apply macBlue
wetype-theme status
wetype-theme tis-check
wetype-theme settings-check
wetype-theme doctor
```

`build` creates and checks the source, patch bytes, and signature of a signed
candidate without launching Settings or installing it, then caches it.
`cache-all` prepares all three themes. The cache key includes hashes
of the official source files, the patch/build/sign/verify profile, the theme,
and the signing identity. A changed WeType source or patch profile produces a
new cache entry. `apply` revalidates and reuses a matching candidate, checks
the candidate Settings process for six seconds, installs with a dated backup,
then checks the installed signature, TIS, shortcuts, and Settings startup.
The hidden launch checks stop only the new processes they start. `sudo` prompts
in the terminal; never pass the password as an argument. A routine color change
does not open TextEdit. Each cached theme occupies one signed app bundle under
`WORK_DIR/cli-cache`; `cache-all` prepares all three and uses more disk space.

The post-install check requires one enabled and selected WeType Pinyin TIS row
on two reads five seconds apart. A one-shot TIS selection is not treated as
recovery because the selected flag can revert. If this check fails while both
shortcuts are correct, `apply` opens Keyboard settings and waits while you
refresh the source, then reruns the full check. `wetype-theme tis-check` runs
the same guided flow on an existing installation. Retain ABC, remove WeType
entries, add Simplified Chinese > WeType once, finish the editor, and select it
from the input menu. Shortcut-binding failures are reported without changing
those bindings. `tis-check` reads the live input-source state independently of
the installed theme-patch verifier, so it remains useful when a legacy bundle
fails theme verification. `wetype-theme settings-check` independently checks
whether the signed installed Settings process survives startup. Process
survival does not confirm that a window is visible or that its colors render
correctly; physical Control-Space switching is also a separate check.
