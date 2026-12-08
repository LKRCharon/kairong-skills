#!/bin/bash

set -euo pipefail

mode="tis-check"
if [[ "${1:-}" == "--post-install" ]]; then
    mode="post-install"
    shift
fi
if [[ $# -gt 1 ]]; then
    echo "usage: $0 [--post-install] [INSTALLED_BUNDLE]" >&2
    exit 2
fi
bundle="${1:-/Library/Input Methods/WeType.app}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
if [[ "$mode" == "post-install" ]]; then
    checker="$script_dir/check_after_color_change.sh"
else
    checker="$script_dir/check_input_source_state.sh"
fi

if check_output=$(/bin/bash "$checker" "$bundle" 2>&1); then
    printf '%s\n' "$check_output"
    if [[ "$mode" == "post-install" ]]; then
        echo "Signature, patch, shortcut-binding and TIS checks passed."
    else
        echo "TIS and shortcut checks passed."
    fi
    exit 0
else
    check_status=$?
fi
printf '%s\n' "$check_output"

tis_mismatch=false
if [[ "$check_output" == *"expected exactly one WeType Pinyin TIS row"* \
    || "$check_output" == *"WeType Pinyin must be enabled and selected after a color change"* \
    || "$check_output" == *"WeType Pinyin selection did not remain stable for 5 seconds"* ]]; then
    tis_mismatch=true
fi

if [[ "$check_output" != *"Control-Space previous input source: enabled"* \
    || "$check_output" != *"Control-Option-Space next input source: enabled"* \
    || "$tis_mismatch" != true ]]; then
    exit "$check_status"
fi

if [[ ! -t 0 ]]; then
    echo "Run wetype-theme tis-check from an interactive Terminal to complete TIS recovery." >&2
    exit "$check_status"
fi

echo "TIS needs a source refresh. Keep ABC available. In System Settings > Keyboard > Text Input > Input Sources > Edit: remove any WeType entries, add Simplified Chinese > WeType once, finish, then select WeType from the input menu."
if ! /usr/bin/open 'x-apple.systempreferences:com.apple.Keyboard-Settings.extension'; then
    /usr/bin/open -b com.apple.systempreferences || true
fi

if [[ "$mode" == "post-install" ]]; then
    confirmation_prompt="Press Return after re-adding and selecting WeType to run the full post-color check again: "
else
    confirmation_prompt="Press Return after re-adding and selecting WeType to verify TIS again: "
fi
if ! IFS= read -r -p "$confirmation_prompt" confirmation; then
    echo "No confirmation received; TIS recovery is incomplete." >&2
    exit 1
fi

if check_output=$(/bin/bash "$checker" "$bundle" 2>&1); then
    printf '%s\n' "$check_output"
    if [[ "$mode" == "post-install" ]]; then
        echo "Signature, patch, shortcut-binding and TIS checks passed."
    else
        echo "TIS recovery and shortcut checks passed."
    fi
    exit 0
else
    check_status=$?
fi

printf '%s\n' "$check_output"
echo "TIS recovery is still incomplete; the theme change has not passed its post-color check." >&2
exit "$check_status"
