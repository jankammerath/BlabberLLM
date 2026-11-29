#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${1:-$REPO_ROOT/dist}"
mkdir -p "$DIST_DIR"
DIST_DIR="$(cd "$DIST_DIR" && pwd)"

MINGW_PREFIX="${MINGW_PREFIX:-}"
if [[ -z "$MINGW_PREFIX" || ! -d "$MINGW_PREFIX" ]]; then
    echo "Error: MINGW_PREFIX is not set (run this script inside an MSYS2 CLANG64 or CLANGARM64 shell)" >&2
    exit 1
fi

case "${MSYSTEM:-}" in
    CLANGARM64)
        WIN_ARCH="arm64"
        ;;
    CLANG64|UCRT64|MINGW64)
        WIN_ARCH="x64"
        ;;
    *)
        case "$(uname -m)" in
            aarch64|arm64) WIN_ARCH="arm64" ;;
            x86_64) WIN_ARCH="x64" ;;
            *)
                echo "Unsupported Windows architecture: ${MSYSTEM:-unknown} / $(uname -m)" >&2
                exit 1
                ;;
        esac
        ;;
esac

BINARY="$REPO_ROOT/target/release/blabber-llm.exe"
if [[ ! -f "$BINARY" ]]; then
    echo "Error: release binary not found at $BINARY (run 'cargo build --release' first)" >&2
    exit 1
fi

ICONS_DIR="$REPO_ROOT/packaging/icons/hicolor"
LICENSE_FILE="$REPO_ROOT/LICENSE"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

BUNDLE_DIR="$WORK_DIR/blabber-llm"
SCHEMAS_DIR="$BUNDLE_DIR/share/glib-2.0/schemas"
ICONS_OUT="$BUNDLE_DIR/share/icons"
LOADERS_DIR="$BUNDLE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders"

mkdir -p "$BUNDLE_DIR" "$SCHEMAS_DIR" "$ICONS_OUT" "$LOADERS_DIR"

# --- 1. Copy executable, GLib spawn helpers, and license ---
cp "$BINARY" "$BUNDLE_DIR/blabber-llm.exe"
for helper in gspawn-win64-helper.exe gspawn-win64-helper-console.exe; do
    if [[ -f "$MINGW_PREFIX/bin/$helper" ]]; then
        cp "$MINGW_PREFIX/bin/$helper" "$BUNDLE_DIR/$helper"
    fi
done
if [[ -f "$LICENSE_FILE" ]]; then
    cp "$LICENSE_FILE" "$BUNDLE_DIR/LICENSE"
fi

# --- 2. Bundle GTK4/Adwaita runtime resources ---
# GSettings schemas
if [[ -d "$MINGW_PREFIX/share/glib-2.0/schemas" ]]; then
    cp "$MINGW_PREFIX/share/glib-2.0/schemas/"*.xml "$SCHEMAS_DIR/" 2>/dev/null || true
    glib-compile-schemas "$SCHEMAS_DIR"
fi

# Icons (hicolor + app icons + Adwaita symbolic icons)
if [[ -d "$MINGW_PREFIX/share/icons/hicolor" ]]; then
    cp -R "$MINGW_PREFIX/share/icons/hicolor" "$ICONS_OUT/hicolor"
else
    mkdir -p "$ICONS_OUT/hicolor"
fi
for size in 48x48 64x64 128x128 256x256 512x512; do
    mkdir -p "$ICONS_OUT/hicolor/${size}/apps"
    cp "$ICONS_DIR/${size}/apps/org.blabberllm.BlabberLLM.png" \
       "$ICONS_OUT/hicolor/${size}/apps/org.blabberllm.BlabberLLM.png"
done
if [[ -d "$MINGW_PREFIX/share/icons/Adwaita" ]]; then
    cp -R "$MINGW_PREFIX/share/icons/Adwaita" "$ICONS_OUT/Adwaita"
fi
if command -v gtk4-update-icon-cache >/dev/null 2>&1; then
    for theme_dir in "$ICONS_OUT/hicolor" "$ICONS_OUT/Adwaita"; do
        if [[ -f "$theme_dir/index.theme" ]]; then
            gtk4-update-icon-cache -f -t "$theme_dir" >/dev/null 2>&1 || true
        fi
    done
fi

# GDK-Pixbuf loaders (PNG, SVG via librsvg, etc.)
PIXBUF_SRC_DIR="$MINGW_PREFIX/lib/gdk-pixbuf-2.0/2.10.0/loaders"
if [[ -d "$PIXBUF_SRC_DIR" ]]; then
    for loader in "$PIXBUF_SRC_DIR"/*.dll; do
        [[ -e "$loader" ]] || continue
        cp "$loader" "$LOADERS_DIR/$(basename "$loader")"
    done
    if [[ -f "$MINGW_PREFIX/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" ]]; then
        cp "$MINGW_PREFIX/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" \
           "$BUNDLE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
    elif command -v gdk-pixbuf-query-loaders >/dev/null 2>&1; then
        gdk-pixbuf-query-loaders "$PIXBUF_SRC_DIR"/*.dll \
            | sed "s|${MINGW_PREFIX}/||g" \
            > "$BUNDLE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
    fi
fi

# --- 3. Collect all required MSYS2 DLLs transitively (static PE inspection) ---
# Use llvm-objdump / objdump instead of ldd, because MSYS2's ldd loads DLLs at
# runtime and can deadlock indefinitely on Windows ARM64 (CLANGARM64).
OBJDUMP_BIN=""
if command -v llvm-objdump >/dev/null 2>&1; then
    OBJDUMP_BIN="llvm-objdump"
elif command -v objdump >/dev/null 2>&1; then
    OBJDUMP_BIN="objdump"
else
    echo "Error: neither llvm-objdump nor objdump found on PATH" >&2
    exit 1
fi

echo "Collecting MSYS2 DLL dependencies using $OBJDUMP_BIN..."

# Pre-index $MINGW_PREFIX/bin DLLs (case-insensitive lookup for PE import names)
DLL_INDEX="$WORK_DIR/dll-index.txt"
find "$MINGW_PREFIX/bin" -maxdepth 1 -iname '*.dll' -printf '%f\n' \
    | awk '{ print tolower($0) "\t" $0 }' > "$DLL_INDEX"

collect_dlls() {
    local target="$1"
    "$OBJDUMP_BIN" -p "$target" 2>/dev/null \
        | awk '/DLL Name:/ { print tolower($3) }' \
        | awk -F'\t' 'NR==FNR { map[$1]=$2; next } ($1 in map) { print map[$1] }' "$DLL_INDEX" -
}

QUEUE=("$BUNDLE_DIR/blabber-llm.exe")
for helper in gspawn-win64-helper.exe gspawn-win64-helper-console.exe; do
    [[ -f "$BUNDLE_DIR/$helper" ]] && QUEUE+=("$BUNDLE_DIR/$helper")
done
for loader in "$LOADERS_DIR"/*.dll; do
    [[ -e "$loader" ]] || continue
    QUEUE+=("$loader")
done

SEEN_FILE="$WORK_DIR/seen.txt"
: > "$SEEN_FILE"

idx=0
while (( idx < ${#QUEUE[@]} )); do
    target="${QUEUE[$idx]}"
    idx=$((idx + 1))
    while IFS= read -r dll_name; do
        [[ -n "$dll_name" ]] || continue
        dll_path="$MINGW_PREFIX/bin/$dll_name"
        [[ -f "$dll_path" ]] || continue
        key="$(printf '%s' "$dll_name" | tr '[:upper:]' '[:lower:]')"
        if ! grep -Fxq "$key" "$SEEN_FILE"; then
            echo "$key" >> "$SEEN_FILE"
            cp "$dll_path" "$BUNDLE_DIR/$dll_name"
            QUEUE+=("$BUNDLE_DIR/$dll_name")
        fi
    done < <(collect_dlls "$target")
done

echo "Bundled $(wc -l < "$SEEN_FILE" | tr -d ' ') DLLs"

# --- 4. Create portable .zip archive ---
ZIP_OUT="$DIST_DIR/blabber-llm-windows-${WIN_ARCH}.zip"
rm -f "$ZIP_OUT"
echo "Creating $ZIP_OUT..."

if command -v zip >/dev/null 2>&1; then
    (cd "$WORK_DIR" && zip -rq "$ZIP_OUT" "blabber-llm")
else
    WIN_BUNDLE="$(cygpath -w "$BUNDLE_DIR")"
    WIN_ZIP="$(cygpath -w "$ZIP_OUT")"
    powershell.exe -NoProfile -Command "Compress-Archive -Path '$WIN_BUNDLE' -DestinationPath '$WIN_ZIP' -Force"
fi

echo "Built $ZIP_OUT"

# --- 5. Build .msi installer via WiX v5 (if installed or BUILD_MSI=1) ---
WIX_BIN=""
if command -v wix >/dev/null 2>&1; then
    WIX_BIN="wix"
elif [[ -n "${USERPROFILE:-}" && -x "$(cygpath -u "$USERPROFILE")/.dotnet/tools/wix.exe" ]]; then
    WIX_BIN="$(cygpath -u "$USERPROFILE")/.dotnet/tools/wix.exe"
fi

if [[ -n "$WIX_BIN" ]]; then
    VERSION="$(sed -n 's/^version = "\([^"]*\)"/\1/p' "$REPO_ROOT/Cargo.toml" | head -n 1)"
    MSI_VERSION="${VERSION%%-*}"
    WXS_FILE="$REPO_ROOT/packaging/windows/BlabberLLM.wxs"
    ICO_FILE="$REPO_ROOT/packaging/icons/blabber-llm.ico"
    MSI_OUT="$DIST_DIR/blabber-llm-windows-${WIN_ARCH}.msi"
    rm -f "$MSI_OUT"
    echo "Building $MSI_OUT..."

    "$WIX_BIN" build \
        -arch "$WIN_ARCH" \
        -d "Version=$MSI_VERSION" \
        -d "SourceDir=$(cygpath -w "$BUNDLE_DIR")" \
        -d "IconPath=$(cygpath -w "$ICO_FILE")" \
        -o "$(cygpath -w "$MSI_OUT")" \
        "$(cygpath -w "$WXS_FILE")"

    echo "Built $MSI_OUT"
elif [[ "${BUILD_MSI:-0}" == "1" ]]; then
    echo "Error: BUILD_MSI=1 was set, but WiX CLI ('wix') was not found on PATH" >&2
    exit 1
fi
