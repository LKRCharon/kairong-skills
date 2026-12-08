#!/bin/bash

set -euo pipefail

bundle="${1:-/Library/Input Methods/WeType.app}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
    echo "run this check as the logged-in user, without sudo" >&2
    exit 77
fi
if [[ ! -d "$bundle" ]]; then
    echo "missing installed bundle: $bundle" >&2
    exit 1
fi

short_version=$(/usr/bin/plutil -extract CFBundleShortVersionString raw -o - "$bundle/Contents/Info.plist")
build=$(/usr/bin/plutil -extract CFBundleVersion raw -o - "$bundle/Contents/Info.plist")
theme=$(/usr/bin/plutil -extract KairongTheme raw -o - "$bundle/Contents/Info.plist")
theme_version=$(/usr/bin/plutil -extract KairongThemeVersion raw -o - "$bundle/Contents/Info.plist")
if [[ "$theme_version" != "1" ]]; then
    echo "unsupported or missing theme manifest version: $theme_version" >&2
    exit 1
fi
/usr/bin/perl "$script_dir/theme_query.pl" "$theme" appearanceSelectedBackground >/dev/null
/usr/bin/codesign --verify --deep --strict "$bundle"
echo "Bundle signature: valid ($short_version, build $build, theme $theme)"

case "$build" in
    657) verifier=("$script_dir/verify_wetype_657.sh" "$bundle") ;;
    684|689|697) verifier=("$script_dir/verify_wetype_3.sh" "$build" "$bundle") ;;
    *)
        echo "no verifier for installed WeType build $build" >&2
        exit 1
        ;;
esac
if ! verifier_output=$(/bin/bash "${verifier[@]}" 2>&1); then
    printf '%s\n' "$verifier_output" >&2
    echo "Installed patch verification failed; shortcut and TIS checks were not run." >&2
    echo "An older recovery bundle may not match the current profile. Run wetype-theme tis-check to diagnose input sources independently." >&2
    exit 1
fi
echo "Patch verification: passed"

if ! input_state_output=$(/bin/bash "$script_dir/check_input_source_state.sh" 2>&1); then
    printf '%s\n' "$input_state_output" >&2
    exit 1
fi
printf '%s\n' "$input_state_output"

echo "Signature, patch, shortcut-binding and TIS checks passed."
echo "This status check did not launch Settings or test visual rendering or physical Control-Space."
