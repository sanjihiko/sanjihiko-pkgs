#!/usr/bin/env bash
# Updates version.json from the app's own updater manifest (current.lua).
# The GitHub tag does not change between builds (the asset is re-uploaded to
# the same tag), so version and build come from the manifest and the hash is
# recomputed every time.
# Run from this package's directory (the flake's update app does that).
# Requires: curl jq tar sed nix.
set -euo pipefail

manifest_url="https://github.com/umousoft/umoupen-releases/releases/latest/download/current.lua"
manifest=$(curl -fsSL "$manifest_url")

# reads `key = "value",` or `key = 123,` from the Lua manifest
field() {
  printf '%s\n' "$manifest" | sed -nE "s/^[[:space:]]*$1 = \"?([^\",]*)\"?,?\$/\1/p" | head -n1
}

version=$(field version)
build=$(field build)
url=$(field linux_x86)

if [ -z "$version" ] || [ -z "$build" ] || [ -z "$url" ]; then
  echo "error: could not parse version/build/linux_x86 from $manifest_url" >&2
  exit 1
fi

prefetched=$(nix --extra-experimental-features nix-command \
  store prefetch-file --hash-type sha256 --json "$url")
hash=$(jq -r .hash <<<"$prefetched")
store_path=$(jq -r .storePath <<<"$prefetched")

# the tarball's own build number must match the manifest's
# (guards against half-finished uploads / manifest and asset out of sync)
tarball_build=$(tar -xzOf "$store_path" --wildcards '*/buildmeta.txt' | sed -n 's/^build=//p')
if [ "$tarball_build" != "$build" ]; then
  echo "error: manifest says build $build but tarball says '$tarball_build'; try again later" >&2
  exit 1
fi

jq -n \
  --arg version "$version" \
  --argjson build "$build" \
  --arg url "$url" \
  --arg hash "$hash" \
  '{version: $version, build: $build, url: $url, hash: $hash}' >version.json.new

if cmp -s version.json version.json.new; then
  rm version.json.new
  echo "up to date: $version build $build"
  exit 0
fi

mv version.json.new version.json
echo "updated to $version build $build ($hash)"
