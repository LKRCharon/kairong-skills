#!/bin/bash

set -euo pipefail

bundle="${1:-}"
if [[ -z "$bundle" || ! -d "$bundle" ]]; then
    echo "usage: $0 OFFICIAL_WETYPE_APP" >&2
    exit 2
fi

installed_bundle="/Library/Input Methods/WeType.app"
if [[ -d "$installed_bundle" && "$bundle" -ef "$installed_bundle" ]]; then
    echo "refusing to use the installed input method as the official source" >&2
    exit 2
fi

info="$bundle/Contents/Info.plist"
bundle_id=$(/usr/bin/plutil -extract CFBundleIdentifier raw -o - "$info")
short_version=$(/usr/bin/plutil -extract CFBundleShortVersionString raw -o - "$info")
build=$(/usr/bin/plutil -extract CFBundleVersion raw -o - "$info")
if [[ "$bundle_id" != "com.tencent.inputmethod.wetype" ]]; then
    echo "unexpected WeType bundle identifier: $bundle_id" >&2
    exit 1
fi

case "$short_version:$build" in
    2.2.3:657)
        expected_main="a68a92300cc38e5941f59832c516a37eb098c10c6bbe47ab3dcbe812705cf5ee"
        expected_app="d0dabee3104b6d2ebc9588e10f9f8eb155da7ef31a8657b8b7353e64f8f36581"
        expected_assets="e0193be9725e4b6e39994a2079aeb3592de36f3f6fc3928936770fb6001d6f12"
        expected_icon="1bc6ae887c792b3357e133804c6adbe844f47d8b2bdafde76780c1c0b006c34c"
        ;;
    3.0.1:684)
        expected_main="91cb8e4bf84f68d9aa81c777ed3ec3fbc0a2fec9664ad189f007d3ed6460ffa3"
        expected_app="3ce7f1dea1549971a4a9c650b5bd8e62e88168cc1399b25f315650504a1036d1"
        expected_assets="e2795fb098fa0b8a19c942099de6c1b20802a45158803feb80ff370b26c04c6c"
        expected_icon="1bc6ae887c792b3357e133804c6adbe844f47d8b2bdafde76780c1c0b006c34c"
        ;;
    3.0.2:689)
        expected_main="14677637ee51acda609ec94d66b84a2705bad4c1a5ee09c952ac53159d2b1234"
        expected_app="8239ee2cf3a5c8444e30dea287aadb0f2d5b436059ff1593cafd1fc63ad86ec5"
        expected_assets="d891ca33f0e8ef204d971e8c4e08c9fbf761c04a9d6596e43ef3fa45c8fee8f5"
        expected_icon="1bc6ae887c792b3357e133804c6adbe844f47d8b2bdafde76780c1c0b006c34c"
        ;;
    3.0.3:697)
        expected_main="2d900d066604b60ebe7b31897b6ef79d29d6ad581c6a6684d3ffa706442ee37e"
        expected_app="31a94f799a0a311d20d046d109da17978b22e6945a63fe7c3f7944d9db7e9b56"
        expected_assets="471fe77b9c25290257c6d969738c38292b443706bb1099107af96865de80a147"
        expected_icon="1bc6ae887c792b3357e133804c6adbe844f47d8b2bdafde76780c1c0b006c34c"
        ;;
    *)
        echo "no official source fingerprint for WeType $short_version ($build)" >&2
        exit 1
        ;;
esac

app_framework="$bundle/Contents/MacOS/WeTypeSettings.app/Contents/Frameworks/App.framework/Versions/A/App"
assets="$bundle/Contents/Resources/Assets.car"
icon="$bundle/Contents/MacOS/WeTypeSettings.app/Contents/Frameworks/App.framework/Versions/A/Resources/flutter_assets/assets/modules/setting/icons/icon_button_connect.png"

check_hash() {
    local path="$1"
    local expected="$2"
    local label="$3"
    local actual
    [[ -f "$path" ]] || { echo "missing official source file: $path" >&2; exit 1; }
    actual=$(/usr/bin/shasum -a 256 "$path" | /usr/bin/awk '{print $1}')
    if [[ "$actual" != "$expected" ]]; then
        echo "official source fingerprint mismatch for $label: $actual" >&2
        exit 1
    fi
}

check_hash "$bundle/Contents/MacOS/WeType" "$expected_main" "main executable"
check_hash "$app_framework" "$expected_app" "Settings App.framework"
check_hash "$assets" "$expected_assets" "Assets.car"
check_hash "$icon" "$expected_icon" "connect icon"
/usr/bin/codesign --verify --deep --strict "$bundle"
signature_details=$(/usr/bin/codesign -d --verbose=4 "$bundle" 2>&1)
/usr/bin/grep -q '^TeamIdentifier=88L2Q4487U$' <<<"$signature_details" || {
    echo "official bundle is not signed by the expected Tencent team" >&2
    exit 1
}

echo "Verified official WeType source $short_version ($build): $bundle"
