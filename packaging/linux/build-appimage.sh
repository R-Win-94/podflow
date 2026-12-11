#!/usr/bin/env bash
set -euo pipefail

bundle_dir="${1:?Usage: build-appimage.sh <flutter-bundle> <output-file> <arch> <appimagetool>}"
output_file="${2:?Usage: build-appimage.sh <flutter-bundle> <output-file> <arch> <appimagetool>}"
appimage_arch="${3:?Usage: build-appimage.sh <flutter-bundle> <output-file> <arch> <appimagetool>}"
appimagetool="${4:?Usage: build-appimage.sh <flutter-bundle> <output-file> <arch> <appimagetool>}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
appdir="$(mktemp -d)"
trap 'rm -rf "$appdir"' EXIT

mkdir -p "$appdir/usr/bin" "$appdir/usr/share/icons/hicolor/512x512/apps"
cp -a "$bundle_dir/." "$appdir/usr/bin/"
cp "$script_dir/com.podflow.podflow.svg" "$appdir/com.podflow.podflow.svg"
rsvg-convert -w 512 -h 512 "$script_dir/com.podflow.podflow.svg" \
  -o "$appdir/usr/share/icons/hicolor/512x512/apps/com.podflow.podflow.png"
sed 's/^Exec=podflow$/Exec=AppRun/' "$script_dir/com.podflow.podflow.desktop" \
  > "$appdir/com.podflow.podflow.desktop"
cp "$appdir/usr/share/icons/hicolor/512x512/apps/com.podflow.podflow.png" \
  "$appdir/com.podflow.podflow.png"
cat > "$appdir/AppRun" <<'EOF'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/podflow" "$@"
EOF
chmod +x "$appdir/AppRun"
chmod -R a+rX "$appdir"

mkdir -p "$(dirname "$output_file")"
ARCH="$appimage_arch" "$appimagetool" --appimage-extract-and-run "$appdir" "$output_file"
