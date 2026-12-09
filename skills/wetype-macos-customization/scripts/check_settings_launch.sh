#!/bin/bash
set -euo pipefail

bundle="${1:-}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
if [[ $# -ne 1 || ! -d "$bundle/Contents/MacOS/WeTypeSettings.app" ]]; then
    echo "usage: $0 SIGNED_WETYPE_BUNDLE" >&2
    exit 2
fi
if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
    echo "run the Settings launch check as the logged-in user, without sudo" >&2
    exit 77
fi

settings="$bundle/Contents/MacOS/WeTypeSettings.app"
/usr/bin/codesign --verify --deep --strict "$bundle"
/usr/bin/codesign --verify --deep --strict "$settings"
tmp_dir=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/wetype-settings-probe.XXXXXX")
cleanup() {
    /bin/rm -f "$tmp_dir/check_settings_launch"
    /bin/rmdir "$tmp_dir"
}
trap cleanup EXIT
/usr/bin/clang -fobjc-arc -framework Cocoa \
    "$script_dir/check_settings_launch.m" -o "$tmp_dir/check_settings_launch"
"$tmp_dir/check_settings_launch" "$settings"
