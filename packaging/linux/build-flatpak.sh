#!/usr/bin/env bash
set -euo pipefail

flatpak_arch="${1:?Usage: build-flatpak.sh <flatpak-arch> <output-file>}"
output_file="${2:?Usage: build-flatpak.sh <flatpak-arch> <output-file>}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
manifest="$script_dir/flatpak/com.podflow.podflow.yml"
flatpak_dir="$script_dir/flatpak"
repo_dir="$flatpak_dir/repo"
build_dir="$flatpak_dir/build"

flatpak-builder --force-clean --user --default-branch=stable --install-deps-from=flathub \
  --repo="$repo_dir" "$build_dir" "$manifest"
mkdir -p "$(dirname "$output_file")"
flatpak build-bundle --arch="$flatpak_arch" "$repo_dir" "$output_file" \
  com.podflow.podflow stable
