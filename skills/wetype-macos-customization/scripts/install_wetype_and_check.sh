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

/bin/bash "$script_dir/assist_tis_check.sh" --post-install "$installed_bundle"
