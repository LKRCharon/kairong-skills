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

/usr/bin/sudo /bin/bash "$script_dir/install_wetype.sh" \
    "$source_bundle" "$installed_bundle" "$backup_dir"

if check_output=$(/bin/bash "$script_dir/check_after_color_change.sh" "$installed_bundle" 2>&1); then
    printf '%s\n' "$check_output"
    exit 0
else
    check_status=$?
fi
printf '%s\n' "$check_output"

selection_failure=false
if [[ "$check_output" == *"WeType Pinyin must be enabled and selected after a color change"* \
    || "$check_output" == *"WeType Pinyin selection did not remain stable for 5 seconds"* ]]; then
    selection_failure=true
fi

if [[ "$check_output" == *"Control-Space previous input source: enabled"* \
    && "$check_output" == *"Control-Option-Space next input source: enabled"* \
    && "$selection_failure" == true ]]; then
    echo "Post-install TIS verification failed; this theme change is not complete." >&2
    echo "A one-shot TISSelectInputSource result is not accepted as recovery." >&2
    echo "Keep ABC, remove the WeType row in System Settings, add Simplified Chinese > WeType again, finish, explicitly select WeType, then rerun check_after_color_change.sh." >&2
fi

exit "$check_status"
