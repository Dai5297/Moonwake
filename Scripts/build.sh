#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export COPYFILE_DISABLE=1
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    echo "Build on an Apple Silicon Mac using a native terminal." >&2
    exit 1
fi
for tool in swiftc clang clang++ swift codesign sips ffmpeg; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
version=0.1.0
target=arm64-apple-macosx13.0
mkdir -p .build/cache .build/Moonwake.iconset dist
bash Scripts/test.sh
needs_render() {
    local output="$1"
    shift
    [[ ! -s "$output" ]] || [[ -n "$(find "$@" -type f -newer "$output" -print)" ]]
}
if needs_render .build/Intro.mp4 Scripts/render.sh Render/Opening Assets/Ivory.png Assets/Greeting.m4a; then
    echo "Rendering opening..."
    bash Scripts/render.sh opening
fi
if needs_render .build/Aurora.frames Scripts/render.sh Render/Lake Assets/Ivory.png; then
    echo "Rendering lake..."
    bash Scripts/render.sh lake
fi
for size in 16 32 128 256 512; do
    for factor in 1 2; do
        suffix=""
        if [[ $factor == 2 ]]; then suffix="@2x"; fi
        pixels=$((size*factor))
        sips -z "$pixels" "$pixels" Assets/Moonwake.png --out ".build/Moonwake.iconset/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
swift -module-cache-path .build/cache Scripts/Icon.swift

for module in Launch Lake; do
    echo "Building Moonwake $module..."
    id=$(echo "$module" | tr '[:upper:]' '[:lower:]')
    app="dist/Moonwake $module.app"
    contents="$app/Contents"
    res="$contents/Resources"
    bin="$contents/MacOS/$module"
    mkdir -p "$res" "$contents/MacOS"
    cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Moonwake $module</string>
    <key>CFBundleDisplayName</key><string>Moonwake $module</string>
    <key>CFBundleIdentifier</key><string>app.moonwake.$id</string>
    <key>CFBundleExecutable</key><string>$module</string>
    <key>CFBundleIconFile</key><string>Moonwake.icns</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>LSUIElement</key><true/>
    <key>LSMultipleInstancesProhibited</key><true/>
</dict>
</plist>
PLIST
    plutil -lint "$contents/Info.plist"
    cp .build/Moonwake.icns LICENSE "$res/"
    cp Assets/LICENSE.md "$res/ASSETS.md"
    extra=(-O)
    if [[ "$module" = Launch ]]; then
        cp .build/Intro.mp4 Assets/Moonwake.png "$res/"
    else
        cp .build/Aurora.frames Assets/Lake.png "$res/"
        clang -target "$target" -O3 -c Sources/Lake/Frames.c -o .build/Frames.o
        extra+=(".build/Frames.o" -lz)
    fi
    swiftc -target "$target" -module-cache-path .build/cache Sources/"$module"/*.swift "${extra[@]}" -o "$bin"
    codesign --force --sign - --timestamp=none "$app"
    codesign --verify --strict "$app"
    "$bin" --check
done
echo "Built and checked both apps in dist/"
