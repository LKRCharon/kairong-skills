#!/bin/bash

set -euo pipefail

source_bundle="${1:-}"
installed_bundle="${2:-/Library/Input Methods/WeType.app}"
backup_dir="${3:-}"
script_dir="$(cd "$(dirname "$0")" && pwd)"

if [[ -z "$source_bundle" ]]; then
    echo "usage: $0 SIGNED_BUNDLE [INSTALLED_BUNDLE] [BACKUP_DIR]" >&2
    exit 2
fi
if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
    echo "run this wrapper as the logged-in user, without sudo" >&2
    exit 77
fi
if [[ ! -d "$source_bundle" ]]; then
    echo "missing signed source bundle: $source_bundle" >&2
    exit 1
fi

short_version=$(/usr/bin/plutil -extract CFBundleShortVersionString raw -o - "$source_bundle/Contents/Info.plist")
build=$(/usr/bin/plutil -extract CFBundleVersion raw -o - "$source_bundle/Contents/Info.plist")
case "$short_version:$build" in
    2.2.3:657) verifier=("$script_dir/verify_wetype_657.sh") ;;
    3.0.1:684|3.0.2:689|3.0.3:697) verifier=("$script_dir/verify_wetype_3.sh" "$build") ;;
    *) echo "no install verifier for WeType $short_version ($build)" >&2; exit 1 ;;
esac
if ! verification=$(/bin/bash "${verifier[@]}" "$source_bundle" 2>&1); then
    printf '%s\n' "$verification" >&2
    echo "Candidate verification failed; the installed app was not changed." >&2
    exit 1
fi
echo "Checking the signed candidate's Settings startup before installation."
if ! /bin/bash "$script_dir/check_settings_launch.sh" "$source_bundle"; then
    echo "Candidate Settings failed its startup check; the installed app was not changed." >&2
    exit 1
fi

/usr/bin/sudo /bin/bash "$script_dir/install_wetype.sh" \
    "$source_bundle" "$installed_bundle" "$backup_dir" --from-checked-wrapper

/bin/bash "$script_dir/assist_tis_check.sh" --post-install "$installed_bundle"

echo "Checking the installed Settings startup."
if ! /bin/bash "$script_dir/check_settings_launch.sh" "$installed_bundle"; then
    echo "Installed Settings failed its startup check; do not report the theme change as complete." >&2
    echo "The installer printed the verified rollback backup path above." >&2
    exit 1
fi
