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

if [[ "$check_output" == *"Control-Space previous input source: enabled"* \
    && "$check_output" == *"Control-Option-Space next input source: enabled"* \
    && "$check_output" == *"WeType Pinyin must be enabled and selected after a color change"* ]]; then
    pinyin_rows=$(printf '%s\n' "$check_output" \
        | /usr/bin/grep -F 'id=com.tencent.inputmethod.wetype.pinyin ' || true)
    row_count=$(printf '%s\n' "$pinyin_rows" | /usr/bin/awk 'NF { count++ } END { print count + 0 }')
    if [[ "$row_count" -eq 1 && "$pinyin_rows" == *"enabled=true"* \
        && "$pinyin_rows" == *"selected=false"* ]]; then
        tmp_dir=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/wetype-tis-select.XXXXXX")
        trap '/bin/rm -rf "$tmp_dir"' EXIT
        if /usr/bin/clang -framework Carbon "$script_dir/select_wetype_tis.c" \
            -o "$tmp_dir/select_wetype_tis" && "$tmp_dir/select_wetype_tis"; then
            /bin/bash "$script_dir/check_after_color_change.sh" "$installed_bundle"
            exit 0
        fi
        echo "Automatic TIS selection did not recover WeType." >&2
        echo "Keep ABC, remove and re-add WeType in System Settings, explicitly select it, then rerun check_after_color_change.sh." >&2
    fi
fi

exit "$check_status"
