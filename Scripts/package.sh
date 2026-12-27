#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash Scripts/build.sh
archive=Moonwake-macOS-arm64.zip
temp=$(mktemp -d "$PWD/.build/package.XXXXXX")
trap 'rm -rf "$temp"' EXIT
(
    cd dist
    /usr/bin/zip -X -q -r "$temp/$archive" "Moonwake Launch.app" "Moonwake Lake.app" -x '*/.DS_Store' '*/._*'
)
unzip -q "$temp/$archive" -d "$temp/verify"
for module in Launch Lake; do
    app="$temp/verify/Moonwake $module.app"
    codesign --verify --strict "$app"
    "$app/Contents/MacOS/$module" --check
done
mv "$temp/$archive" ".build/$archive"
(cd .build && shasum -a 256 "$archive" > "$archive.sha256")
