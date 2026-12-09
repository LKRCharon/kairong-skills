#!/bin/bash

set -euo pipefail

build="${1:-}"
official="${2:-}"
custom="${3:-}"
theme="${4:-rosePink}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
source "$script_dir/wetype_3_profile.sh"

if [[ -z "$build" || -z "$official" || -z "$custom" ]]; then
    echo "usage: $0 684|689|697 OFFICIAL_BUNDLE NEW_CUSTOM_BUNDLE [macBlue|rosePink|wechatGreen]" >&2
    exit 2
fi
/usr/bin/perl "$script_dir/theme_query.pl" "$theme" connectIcon >/dev/null
if [[ "$custom" == "/Library/Input Methods/WeType.app" ]]; then
    echo "refusing to write the installed input method" >&2
    exit 2
fi
if [[ -e "$custom" ]]; then
    echo "output already exists; choose a new path: $custom" >&2
    exit 2
fi

if [[ ! -d "$official" ]]; then
    echo "missing official bundle: $official" >&2
    exit 1
fi
if [[ -d "/Library/Input Methods/WeType.app" \
    && "$official" -ef "/Library/Input Methods/WeType.app" ]]; then
    echo "refusing to patch the installed input method" >&2
    exit 2
fi

main_source="$official/Contents/MacOS/WeType"
if [[ ! -f "$main_source" ]]; then
    echo "missing official main executable: $main_source" >&2
    exit 1
fi
short_version=$(wetype_3_require_profile "$official" "$build")
arch_info=$(/usr/bin/lipo -info "$main_source")
if [[ "$arch_info" != *arm64* || "$arch_info" != *x86_64* ]]; then
    echo "expected universal arm64/x86_64 main executable: $arch_info" >&2
    exit 1
fi
/usr/bin/codesign --verify --deep --strict "$official"

tmp_root=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/wetype${build}-build.XXXXXX")
trap '/bin/rm -rf "$tmp_root"' EXIT
bundle="$tmp_root/WeType-$build-custom.bundle"
/usr/bin/ditto "$official" "$bundle"

main="$bundle/Contents/MacOS/WeType"
app="$bundle/Contents/MacOS/WeTypeSettings.app"
app_framework="$app/Contents/Frameworks/App.framework/Versions/A/App"
assets_root="$app/Contents/Frameworks/App.framework/Versions/A/Resources/flutter_assets/assets"
connect_icon="$assets_root/modules/setting/icons/icon_button_connect.png"

main_arm="$tmp_root/main-arm64"
main_x86="$tmp_root/main-x86_64"
main_universal="$tmp_root/main-universal"
/usr/bin/lipo -thin arm64 -output "$main_arm" "$main"
/usr/bin/lipo -thin x86_64 -output "$main_x86" "$main"
/usr/bin/perl "$script_dir/patch_wetype_684_main.pl" arm64 "$main_arm" "$build" "$theme"
/usr/bin/perl "$script_dir/patch_wetype_684_main.pl" x86_64 "$main_x86" "$build" "$theme"
/usr/bin/lipo -create "$main_arm" "$main_x86" -output "$main_universal"
/bin/mv "$main_universal" "$main"

icon_patcher="$tmp_root/patch_wetype_684_connect_icon"
/usr/bin/clang -fobjc-arc \
    -framework Foundation -framework CoreGraphics -framework ImageIO \
    "$script_dir/patch_wetype_684_connect_icon.m" -o "$icon_patcher"
icon_color=$(/usr/bin/perl "$script_dir/theme_query.pl" "$theme" connectIcon)
"$icon_patcher" "$connect_icon" "$icon_color"
/usr/bin/perl "$script_dir/patch_wetype_684_svg.pl" "$assets_root" "$theme" "$build"

app_arm="$tmp_root/app-arm64"
app_x86="$tmp_root/app-x86_64"
app_universal="$tmp_root/app-universal"
/usr/bin/lipo -thin arm64 -output "$app_arm" "$app_framework"
/usr/bin/lipo -thin x86_64 -output "$app_x86" "$app_framework"
/usr/bin/perl "$script_dir/aot_snapshot_colors.pl" patch "$build" arm64 "$app_arm" "$theme"
/usr/bin/perl "$script_dir/aot_snapshot_colors.pl" patch "$build" x86_64 "$app_x86" "$theme"
/usr/bin/perl "$script_dir/patch_wetype_684_colors.pl" arm64 "$app_arm" "$build" "$theme"
/usr/bin/perl "$script_dir/patch_wetype_684_colors.pl" x86_64 "$app_x86" "$build" "$theme"
/usr/bin/lipo "$app_framework" \
    -replace arm64 "$app_arm" \
    -replace x86_64 "$app_x86" \
    -output "$app_universal"
/bin/mv "$app_universal" "$app_framework"

/usr/bin/perl "$script_dir/patch_wetype_684_assets.pl" \
    "$bundle/Contents/Resources/Assets.car" "$theme" "$build"
/usr/bin/plutil -insert KairongTheme -string "$theme" "$bundle/Contents/Info.plist"
/usr/bin/plutil -insert KairongThemeVersion -integer 1 "$bundle/Contents/Info.plist"
/usr/bin/sips -g pixelWidth -g pixelHeight -g hasAlpha "$connect_icon" >/dev/null

/bin/mkdir -p "$(dirname "$custom")"
/bin/mv "$bundle" "$custom"
echo "Built unsigned WeType $short_version ($build) theme=$theme: $custom"
