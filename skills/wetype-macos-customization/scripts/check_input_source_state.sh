#!/bin/bash

set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
hotkeys="$HOME/Library/Preferences/com.apple.symbolichotkeys.plist"

if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
    echo "run this check as the logged-in user, without sudo" >&2
    exit 77
fi
if [[ ! -f "$hotkeys" ]]; then
    echo "missing current-user keyboard shortcut preferences: $hotkeys" >&2
    exit 1
fi

read_hotkey_value() {
    /usr/libexec/PlistBuddy -c "$1" "$hotkeys" 2>/dev/null || printf 'missing'
}

check_hotkey() {
    local id="$1"
    local expected_modifiers="$2"
    local label="$3"
    local enabled type keycode modifiers
    enabled=$(read_hotkey_value "Print :AppleSymbolicHotKeys:$id:enabled")
    type=$(read_hotkey_value "Print :AppleSymbolicHotKeys:$id:value:type")
    keycode=$(read_hotkey_value "Print :AppleSymbolicHotKeys:$id:value:parameters:1")
    modifiers=$(read_hotkey_value "Print :AppleSymbolicHotKeys:$id:value:parameters:2")
    if [[ "$enabled" == "true" && "$type" == "standard" \
        && "$keycode" == "49" && "$modifiers" == "$expected_modifiers" ]]; then
        echo "$label: enabled"
        return 0
    fi
    echo "$label: mismatch (enabled=$enabled type=$type keycode=$keycode modifiers=$modifiers)" >&2
    return 1
}

checks_failed=0
check_hotkey 60 262144 "Control-Space previous input source" || checks_failed=1
check_hotkey 61 786432 "Control-Option-Space next input source" || checks_failed=1

if ! tis_output=$(/bin/bash "$script_dir/diagnose_tis.sh"); then
    echo "could not read the live TIS input-source list" >&2
    exit 1
fi
printf '%s\n' "$tis_output"
pinyin_rows=$(printf '%s\n' "$tis_output" \
    | /usr/bin/grep -F 'id=com.tencent.inputmethod.wetype.pinyin ' || true)
row_count=$(printf '%s\n' "$pinyin_rows" | /usr/bin/awk 'NF { count++ } END { print count + 0 }')
if [[ "$row_count" -ne 1 ]]; then
    echo "expected exactly one WeType Pinyin TIS row; found $row_count" >&2
    checks_failed=1
elif [[ "$pinyin_rows" != *"enabled=true"* || "$pinyin_rows" != *"selected=true"* ]]; then
    echo "WeType Pinyin must be enabled and selected after a color change" >&2
    checks_failed=1
else
    echo "WeType Pinyin TIS row: enabled and selected"
    /bin/sleep 5
    if ! tis_confirm_output=$(/bin/bash "$script_dir/diagnose_tis.sh"); then
        echo "could not confirm the live TIS input-source list after 5 seconds" >&2
        checks_failed=1
    else
        printf '%s\n' "$tis_confirm_output"
        pinyin_confirm_rows=$(printf '%s\n' "$tis_confirm_output" \
            | /usr/bin/grep -F 'id=com.tencent.inputmethod.wetype.pinyin ' || true)
        confirm_row_count=$(printf '%s\n' "$pinyin_confirm_rows" \
            | /usr/bin/awk 'NF { count++ } END { print count + 0 }')
        if [[ "$confirm_row_count" -ne 1 || "$pinyin_confirm_rows" != *"enabled=true"* \
            || "$pinyin_confirm_rows" != *"selected=true"* ]]; then
            echo "WeType Pinyin selection did not remain stable for 5 seconds" >&2
            checks_failed=1
        else
            echo "WeType Pinyin TIS row remained enabled and selected after 5 seconds"
        fi
    fi
fi

if [[ "$checks_failed" -ne 0 ]]; then
    echo "Check System Settings > Keyboard > Keyboard Shortcuts > Input Sources." >&2
    echo "If the WeType Pinyin row is missing, duplicated, unselected, or unstable, keep ABC, remove WeType entries in Input Sources > Edit, add Simplified Chinese > WeType once, finish, then explicitly select WeType from the input menu." >&2
    echo "Rerun this check after repairing the row and shortcut bindings." >&2
    echo "For guided recovery, run wetype-theme tis-check from an interactive Terminal." >&2
    exit 1
fi

echo "Input-source and shortcut checks passed."
