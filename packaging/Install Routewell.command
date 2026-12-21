#!/bin/bash
# Installs Routewell from this disk image into /Applications, clears the
# download quarantine flag so macOS opens it without the unidentified-developer
# dialog, and launches it.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
source_app="$here/Routewell.app"
target_app="/Applications/Routewell.app"

if [ ! -d "$source_app" ]; then
    echo "Routewell.app is not next to this script." >&2
    exit 1
fi

osascript -e 'tell application "Terminal" to close the front window' >/dev/null 2>&1 || true

rm -rf "$target_app"
/usr/bin/ditto "$source_app" "$target_app"
xattr -dr com.apple.quarantine "$target_app" 2>/dev/null || true

echo "Routewell is installed in /Applications."
open "$target_app"
