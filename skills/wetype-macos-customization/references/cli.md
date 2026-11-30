# WeType Theme CLI

The CLI wraps the validated local workflow. It never downloads WeType,
modifies the official source bundle, stores credentials, or changes the
installed app without an explicit `apply` command.

## One-time setup

Use an untouched official Tencent-signed bundle whose source fingerprints match
the selected build profile. The CLI checks its bundle ID, version, Tencent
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
wetype-theme apply macBlue
wetype-theme status
wetype-theme doctor
```

`build` creates and verifies a signed candidate without installing it.
`apply` creates a fresh candidate from the untouched configured source, signs
and verifies it, makes a dated backup during installation, and runs the
post-color checker. `sudo` prompts in the terminal; never pass the password as
an argument. A routine color change does not open TextEdit.

After installation, if the shortcuts are correct and the only issue is that
the unique enabled WeType Pinyin TIS row is unselected, the installer tries
selecting it via TIS and checks again. If it remains unselected, retain ABC,
remove and re-add WeType in System Settings, explicitly select it, and run
`wetype-theme status`.
