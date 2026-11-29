#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${1:-$REPO_ROOT/dist}"
mkdir -p "$DIST_DIR"

VERSION="$(sed -n 's/^version = "\([^"]*\)"/\1/p' "$REPO_ROOT/Cargo.toml" | head -n 1)"
if [[ -z "$VERSION" ]]; then
    echo "Error: could not read version from Cargo.toml" >&2
    exit 1
fi

UNAME_ARCH="$(uname -m)"
case "$UNAME_ARCH" in
    arm64|aarch64)
        MACOS_ARCH="arm64"
        ;;
    x86_64)
        MACOS_ARCH="x86_64"
        ;;
    *)
        echo "Unsupported macOS architecture: $UNAME_ARCH" >&2
        exit 1
        ;;
esac

BINARY="$REPO_ROOT/target/release/blabber-llm"
if [[ ! -x "$BINARY" ]]; then
    echo "Error: release binary not found at $BINARY (run 'cargo build --release' first)" >&2
    exit 1
fi

BREW_PREFIX="$(brew --prefix)"
ICONS_DIR="$REPO_ROOT/packaging/icons/hicolor"
ICON_512="$ICONS_DIR/512x512/apps/org.blabberllm.BlabberLLM.png"
if [[ ! -f "$ICON_512" ]]; then
    echo "Error: 512x512 icon not found at $ICON_512" >&2
    exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

APP_NAME="BlabberLLM"
APP_BUNDLE="$WORK_DIR/${APP_NAME}.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
FRAMEWORKS_DIR="$CONTENTS/Frameworks"
RESOURCES_DIR="$CONTENTS/Resources"
LOADERS_DIR="$RESOURCES_DIR/lib/gdk-pixbuf-2.0/loaders"
SCHEMAS_DIR="$RESOURCES_DIR/share/glib-2.0/schemas"
ICONS_OUT="$RESOURCES_DIR/share/icons"

mkdir -p "$MACOS_DIR" "$FRAMEWORKS_DIR" "$LOADERS_DIR" "$SCHEMAS_DIR" "$ICONS_OUT"

# --- 1. Generate macOS .icns icon from packaging/icons ---
ICONSET="$WORK_DIR/AppIcon.iconset"
mkdir -p "$ICONSET"
sips -z 16 16     "$ICON_512" --out "$ICONSET/icon_16x16.png"      >/dev/null
sips -z 32 32     "$ICON_512" --out "$ICONSET/icon_16x16@2x.png"   >/dev/null
sips -z 32 32     "$ICON_512" --out "$ICONSET/icon_32x32.png"      >/dev/null
cp "$ICONS_DIR/64x64/apps/org.blabberllm.BlabberLLM.png"   "$ICONSET/icon_32x32@2x.png"
cp "$ICONS_DIR/128x128/apps/org.blabberllm.BlabberLLM.png" "$ICONSET/icon_128x128.png"
cp "$ICONS_DIR/256x256/apps/org.blabberllm.BlabberLLM.png" "$ICONSET/icon_128x128@2x.png"
cp "$ICONS_DIR/256x256/apps/org.blabberllm.BlabberLLM.png" "$ICONSET/icon_256x256.png"
cp "$ICON_512"                                             "$ICONSET/icon_256x256@2x.png"
cp "$ICON_512"                                             "$ICONSET/icon_512x512.png"
sips -z 1024 1024 "$ICON_512" --out "$ICONSET/icon_512x512@2x.png" >/dev/null
iconutil -c icns "$ICONSET" -o "$RESOURCES_DIR/AppIcon.icns"

# --- 2. Install binary, launcher, and Info.plist ---
install -m 0755 "$BINARY" "$MACOS_DIR/blabber-llm"

cat > "$MACOS_DIR/blabber-llm-launcher" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

MACOS_DIR="$(cd "$(dirname "$0")" && pwd)"
RESOURCES="$(cd "$MACOS_DIR/../Resources" && pwd)"

export XDG_DATA_DIRS="$RESOURCES/share${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
export GSETTINGS_SCHEMA_DIR="$RESOURCES/share/glib-2.0/schemas"
export GTK_DATA_PREFIX="$RESOURCES"
export GTK_EXE_PREFIX="$RESOURCES"
export PANGOCAIRO_BACKEND="coretext"

CACHE_DIR="${HOME}/Library/Caches/org.blabberllm.BlabberLLM"
LOADERS_TEMPLATE="$RESOURCES/lib/gdk-pixbuf-2.0/loaders.cache.in"
if [[ -f "$LOADERS_TEMPLATE" ]]; then
    mkdir -p "$CACHE_DIR"
    LOADERS_CACHE="$CACHE_DIR/loaders.cache"
    sed "s|__RESOURCES__|${RESOURCES}|g" "$LOADERS_TEMPLATE" > "$LOADERS_CACHE"
    export GDK_PIXBUF_MODULE_FILE="$LOADERS_CACHE"
fi

exec "$MACOS_DIR/blabber-llm" "$@"
EOF
chmod 0755 "$MACOS_DIR/blabber-llm-launcher"

cat > "$CONTENTS/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>BlabberLLM</string>
    <key>CFBundleExecutable</key>
    <string>blabber-llm-launcher</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>org.blabberllm.BlabberLLM</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>BlabberLLM</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>CGFontRenderingFontSmoothingDisabled</key>
    <false/>
</dict>
</plist>
EOF

# --- 3. Bundle GTK/Adwaita runtime resources (icons, schemas, pixbuf loaders) ---
# App hicolor icons + system hicolor index.theme
if [[ -d "$BREW_PREFIX/share/icons/hicolor" ]]; then
    cp -R "$BREW_PREFIX/share/icons/hicolor" "$ICONS_OUT/hicolor"
else
    mkdir -p "$ICONS_OUT/hicolor"
fi
for size in 48x48 64x64 128x128 256x256 512x512; do
    mkdir -p "$ICONS_OUT/hicolor/${size}/apps"
    install -m 0644 \
        "$ICONS_DIR/${size}/apps/org.blabberllm.BlabberLLM.png" \
        "$ICONS_OUT/hicolor/${size}/apps/org.blabberllm.BlabberLLM.png"
done

# Adwaita icon theme (symbolic UI icons)
if [[ -d "$BREW_PREFIX/share/icons/Adwaita" ]]; then
    cp -RL "$BREW_PREFIX/share/icons/Adwaita" "$ICONS_OUT/Adwaita"
fi

if command -v gtk4-update-icon-cache >/dev/null 2>&1; then
    for theme_dir in "$ICONS_OUT/hicolor" "$ICONS_OUT/Adwaita"; do
        if [[ -f "$theme_dir/index.theme" ]]; then
            gtk4-update-icon-cache -f -t "$theme_dir" >/dev/null 2>&1 || true
        fi
    done
fi

# GSettings schemas
if [[ -d "$BREW_PREFIX/share/glib-2.0/schemas" ]]; then
    cp -L "$BREW_PREFIX/share/glib-2.0/schemas/"*.xml "$SCHEMAS_DIR/" 2>/dev/null || true
    glib-compile-schemas "$SCHEMAS_DIR"
fi

# GDK-Pixbuf loaders (PNG, SVG via librsvg, etc.)
PIXBUF_SRC_DIR="$(pkg-config --variable=gdk_pixbuf_moduledir gdk-pixbuf-2.0)"
if [[ -d "$PIXBUF_SRC_DIR" ]]; then
    for loader in "$PIXBUF_SRC_DIR"/*.so; do
        [[ -e "$loader" ]] || continue
        cp -L "$loader" "$LOADERS_DIR/$(basename "$loader")"
        chmod 0755 "$LOADERS_DIR/$(basename "$loader")"
    done
fi

# --- 4. Recursively bundle all non-system dylibs into Contents/Frameworks ---
is_system_dep() {
    local dep="$1"
    case "$dep" in
        /System/*|/usr/lib/*)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

resolve_dep_path() {
    local dep="$1"
    if [[ "$dep" == /* && -f "$dep" ]]; then
        echo "$dep"
        return 0
    fi
    local base
    base="$(basename "$dep")"
    if [[ -f "$BREW_PREFIX/lib/$base" ]]; then
        echo "$BREW_PREFIX/lib/$base"
        return 0
    fi
    local found
    found="$(find "$BREW_PREFIX/opt" -maxdepth 3 -name "$base" \( -type f -o -type l \) 2>/dev/null | head -n 1 || true)"
    if [[ -n "$found" ]]; then
        echo "$found"
        return 0
    fi
    return 1
}

list_deps() {
    otool -L "$1" | tail -n +2 | awk '{print $1}'
}

QUEUE=("$MACOS_DIR/blabber-llm")
for loader in "$LOADERS_DIR"/*.so; do
    [[ -e "$loader" ]] || continue
    QUEUE+=("$loader")
done

SEEN_FILE="$WORK_DIR/seen.txt"
: > "$SEEN_FILE"

idx=0
while (( idx < ${#QUEUE[@]} )); do
    target="${QUEUE[$idx]}"
    idx=$((idx + 1))
    target_base="$(basename "$target")"
    while IFS= read -r dep; do
        [[ -n "$dep" ]] || continue
        if is_system_dep "$dep"; then
            continue
        fi
        base="$(basename "$dep")"
        if [[ "$base" == "$target_base" ]]; then
            continue
        fi
        dest="$FRAMEWORKS_DIR/$base"
        if ! grep -Fxq "$base" "$SEEN_FILE"; then
            echo "$base" >> "$SEEN_FILE"
            if resolved="$(resolve_dep_path "$dep")"; then
                cp -L "$resolved" "$dest"
                chmod 0755 "$dest"
                QUEUE+=("$dest")
            else
                echo "Warning: dependency not found on disk: $dep" >&2
            fi
        fi
    done < <(list_deps "$target")
done

# Strip any Homebrew rpaths and rewrite all non-system install names to @rpath/<basename>
rewrite_macho() {
    local file="$1"
    local is_dylib="$2"
    local file_base
    file_base="$(basename "$file")"

    if [[ "$is_dylib" == "1" ]]; then
        install_name_tool -id "@rpath/$file_base" "$file" 2>/dev/null
    fi

    # Remove any non-@ rpaths (e.g., /opt/homebrew/...)
    while IFS= read -r rpath; do
        [[ -n "$rpath" ]] || continue
        case "$rpath" in
            @*) ;;
            *)
                install_name_tool -delete_rpath "$rpath" "$file" 2>/dev/null || true
                ;;
        esac
    done < <(otool -l "$file" | awk '/cmd LC_RPATH/{getline; getline; print $2}')

    while IFS= read -r dep; do
        [[ -n "$dep" ]] || continue
        if is_system_dep "$dep"; then
            continue
        fi
        local dep_base
        dep_base="$(basename "$dep")"
        if [[ "$dep_base" == "$file_base" ]]; then
            continue
        fi
        if [[ "$dep" != "@rpath/$dep_base" ]]; then
            install_name_tool -change "$dep" "@rpath/$dep_base" "$file" 2>/dev/null
        fi
    done < <(list_deps "$file")
}

rewrite_macho "$MACOS_DIR/blabber-llm" 0
install_name_tool -add_rpath "@executable_path/../Frameworks" "$MACOS_DIR/blabber-llm" 2>/dev/null || true

for dylib in "$FRAMEWORKS_DIR"/*.dylib; do
    [[ -e "$dylib" ]] || continue
    rewrite_macho "$dylib" 1
    install_name_tool -add_rpath "@loader_path" "$dylib" 2>/dev/null || true
done

for loader in "$LOADERS_DIR"/*.so; do
    [[ -e "$loader" ]] || continue
    rewrite_macho "$loader" 1
    install_name_tool -add_rpath "@loader_path/../../../../Frameworks" "$loader" 2>/dev/null || true
done

# --- 5. Ad-hoc code sign Mach-O libraries before querying loaders (required on Apple Silicon) ---
for dylib in "$FRAMEWORKS_DIR"/*.dylib; do
    [[ -e "$dylib" ]] || continue
    codesign --force --sign - "$dylib" >/dev/null 2>&1
done
for loader in "$LOADERS_DIR"/*.so; do
    [[ -e "$loader" ]] || continue
    codesign --force --sign - "$loader" >/dev/null 2>&1
done

# Generate loaders.cache.in from Homebrew's loaders with placeholder __RESOURCES__
if [[ -d "$PIXBUF_SRC_DIR" ]] && command -v gdk-pixbuf-query-loaders >/dev/null 2>&1; then
    gdk-pixbuf-query-loaders "$PIXBUF_SRC_DIR"/*.so \
        | sed "s|${PIXBUF_SRC_DIR}|__RESOURCES__/lib/gdk-pixbuf-2.0/loaders|g" \
        > "$RESOURCES_DIR/lib/gdk-pixbuf-2.0/loaders.cache.in"
fi

codesign --force --sign - "$MACOS_DIR/blabber-llm" >/dev/null 2>&1
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1

# --- 6. Build .dmg with Applications symlink ---
DMG_STAGE="$WORK_DIR/dmg-stage"
mkdir -p "$DMG_STAGE"
cp -R "$APP_BUNDLE" "$DMG_STAGE/${APP_NAME}.app"
ln -s /Applications "$DMG_STAGE/Applications"

DMG_OUT="$DIST_DIR/blabber-llm-macos-${MACOS_ARCH}.dmg"
rm -f "$DMG_OUT"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$DMG_STAGE" \
    -ov \
    -format UDZO \
    "$DMG_OUT" >/dev/null

echo "Built $DMG_OUT"
