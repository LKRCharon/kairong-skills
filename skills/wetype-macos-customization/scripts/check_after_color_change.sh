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
    684|689) verifier=("$script_dir/verify_wetype_3.sh" "$build" "$bundle") ;;
    *)
        echo "no verifier for installed WeType build $build" >&2
        exit 1
        ;;
esac
if ! verifier_output=$(/bin/bash "${verifier[@]}" 2>&1); then
    printf '%s\n' "$verifier_output" >&2
    exit 1
fi
echo "Patch verification: passed"

hotkeys="$HOME/Library/Preferences/com.apple.symbolichotkeys.plist"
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
    echo "If WeType is not selected or does not stay selected, keep ABC, remove the single WeType row in Input Sources > Edit, add Simplified Chinese > WeType again, finish, then explicitly select WeType from the input menu." >&2
    echo "Rerun this check after repairing the row and shortcut bindings." >&2
    exit 1
fi

echo "Post-color-change check passed. No TextEdit typing test is required for a routine color update."
