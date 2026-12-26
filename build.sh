#!/bin/bash
set -euo pipefail
if [[ $# != 2 || ! -d "$1" || "$2" != *.app || -e "$2" || -L "$2" ]]; then
  echo 'Use: ./build.sh image-directory new-app-path.app (destination must not exist)' >&2
  exit 1
fi
root="$(cd "$(dirname "$0")" && pwd)"
name="$(basename "$2" .app)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
c="$tmp/StillPet.app/Contents"
mkdir -p "$c/MacOS" "$c/Resources/Pages" "$tmp/Pet.iconset"
shopt -s nullglob nocaseglob
files=("$1"/*.png "$1"/*.jpg "$1"/*.jpeg)
[[ ${#files[@]} -gt 0 ]] || { echo 'Provide a PNG or JPEG image.' >&2; exit 1; }
for img in "${files[@]}"; do
  [[ -f "$img" && ! -L "$img" ]] || { echo 'Use regular files.' >&2; exit 1; }
  cp "$img" "$c/Resources/Pages/"
done
swiftc -O "$root/main.swift" -o "$c/MacOS/StillPet"
swift "$root/Icon.swift" "${files[0]}" "$tmp/Pet.iconset"
iconutil -c icns "$tmp/Pet.iconset" -o "$c/Resources/Pet.icns"
p="$c/Info.plist"
plutil -create xml1 "$p"
plutil -insert CFBundleDisplayName -string "$name" "$p"
plutil -insert CFBundleName -string "$name" "$p"
plutil -insert CFBundleIdentifier -string "io.github.michalflowers245-alt.stillpet" "$p"
plutil -insert CFBundleExecutable -string StillPet "$p"
plutil -insert CFBundlePackageType -string APPL "$p"
plutil -insert CFBundleIconFile -string Pet "$p"
plutil -insert CFBundleVersion -string 1 "$p"
plutil -insert CFBundleShortVersionString -string 1.0 "$p"
plutil -insert LSUIElement -bool true "$p"
plutil -insert NSHighResolutionCapable -bool true "$p"
codesign --force --sign - "$tmp/StillPet.app"
codesign --verify --strict "$tmp/StillPet.app"
mv "$tmp/StillPet.app" "$2"
