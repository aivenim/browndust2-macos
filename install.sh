#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_PATH="/Applications/BrownDust2.app"
WINE_APP="/Applications/Wine Staging.app"
WINE_BIN="$WINE_APP/Contents/Resources/wine/bin"

WINE_STAGING_URL="https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.21/wine-staging-11.21-macos-x64.tar.xz"
DXVK_MACOS_URL="https://github.com/Gcenx/DXVK-macOS/releases/download/v1.10.3-20230507-repack/dxvk-macOS-async-v1.10.3-20230507-repack.tar.gz"
MANIFEST_URL="https://pc.bd2.pmang.cloud/browndust2starter/games/10000001/game.json"

BASE_DIR="$HOME/Library/Application Support/BrownDust2"
PREFIX_DIR="$BASE_DIR/wineprefix"
GAME_DIR="$PREFIX_DIR/drive_c/Neowiz/Browndust2/Browndust2_10000001"
VUPLEX_DLL="$GAME_DIR/BrownDust II_Data/Plugins/x86_64/VuplexWebViewWindows.dll"

echo "==> Checking macOS prerequisites..."
if [ "$(uname -s)" != "Darwin" ]; then
    echo "Error: This installer is for macOS only." >&2
    exit 1
fi

for cmd in curl unzip tar python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found." >&2
        exit 1
    fi
done

if [ "$(uname -m)" = "arm64" ] && ! arch -x86_64 /usr/bin/true 2>/dev/null; then
    echo "Rosetta 2 is required for Wine x86_64 builds. Installing Rosetta 2..."
    softwareupdate --install-rosetta --agree-to-license
fi

mkdir -p "$BASE_DIR"

if [ ! -x "$WINE_BIN/wine" ]; then
    echo "==> Downloading Wine Staging 11.21 (Gcenx)..."
    TMP_WINE="$(mktemp -d /tmp/bd2-wine.XXXXXX)"
    curl -fL --retry 3 -o "$TMP_WINE/wine-staging.tar.xz" "$WINE_STAGING_URL"
    tar -xf "$TMP_WINE/wine-staging.tar.xz" -C "$TMP_WINE"
    EXTRACTED_APP="$(find "$TMP_WINE" -maxdepth 2 -name "Wine Staging.app" | head -n 1)"
    if [ -z "$EXTRACTED_APP" ]; then
        echo "Error: Could not find Wine Staging.app inside downloaded archive." >&2
        rm -rf "$TMP_WINE"
        exit 1
    fi
    rm -rf "$WINE_APP"
    mv "$EXTRACTED_APP" "$WINE_APP"
    xattr -dr com.apple.quarantine "$WINE_APP" 2>/dev/null || true
    rm -rf "$TMP_WINE"
else
    echo "==> Wine Staging already installed at $WINE_APP"
fi

echo "==> Initializing Wine prefix at $PREFIX_DIR..."
export WINEPREFIX="$PREFIX_DIR"
export WINEARCH="win64"
if [ ! -f "$PREFIX_DIR/system.reg" ]; then
    WINEDLLOVERRIDES="mscoree=" "$WINE_BIN/wineboot" -i
    "$WINE_BIN/wineserver" -w
fi

echo "==> Installing DXVK-macOS v1.10.3..."
TMP_DXVK="$(mktemp -d /tmp/bd2-dxvk.XXXXXX)"
curl -fL --retry 3 -o "$TMP_DXVK/dxvk.tar.gz" "$DXVK_MACOS_URL"
tar -xzf "$TMP_DXVK/dxvk.tar.gz" -C "$TMP_DXVK"
DXVK_X64="$(dirname "$(find "$TMP_DXVK" -path "*/x64/d3d11.dll" | head -n 1)")"
cp -f "$DXVK_X64/d3d11.dll" "$DXVK_X64/d3d10core.dll" "$PREFIX_DIR/drive_c/windows/system32/"
rm -rf "$TMP_DXVK"

echo "==> Configuring Windows 7 compatibility mode for Vuplex WebView..."
"$WINE_BIN/wine" reg add "HKCU\\Software\\Wine\\AppDefaults\\Vuplex WebView.vuplex" \
    /v Version /t REG_SZ /d win7 /f >/dev/null
"$WINE_BIN/wineserver" -w

echo "==> Checking latest Brown Dust 2 Windows PC client manifest..."
MANIFEST_JSON="$(curl -fsSL --retry 3 "$MANIFEST_URL")"
PARSED="$(python3 -c '
import json, sys
d = json.loads(sys.stdin.read())
print(d["last_version"])
print(d["download_url"].rstrip("/") + d["last_file"]["file"])
' <<< "$MANIFEST_JSON")"
LATEST_VERSION="$(echo "$PARSED" | sed -n '1p')"
CLIENT_URL="$(echo "$PARSED" | sed -n '2p')"

CURRENT_VERSION=""
if [ -f "$GAME_DIR/.installed_version" ]; then
    CURRENT_VERSION="$(tr -d '[:space:]' < "$GAME_DIR/.installed_version")"
fi

if [ "$CURRENT_VERSION" = "$LATEST_VERSION" ] && [ -f "$GAME_DIR/BrownDust II.exe" ]; then
    echo "==> PC client $LATEST_VERSION is already installed."
else
    echo "==> Downloading Brown Dust 2 PC client ($LATEST_VERSION)..."
    mkdir -p "$GAME_DIR"
    TMP_CLIENT="$(mktemp -d /tmp/bd2-client.XXXXXX)"
    curl -fL --retry 3 -o "$TMP_CLIENT/client.tied.dat" "$CLIENT_URL"
    unzip -q -o "$TMP_CLIENT/client.tied.dat" -d "$TMP_CLIENT"
    TIED_FILE="$(find "$TMP_CLIENT" -maxdepth 1 -name "*.tied" | head -n 1)"
    if [ -z "$TIED_FILE" ]; then
        echo "Error: Could not find .tied payload inside downloaded client archive." >&2
        rm -rf "$TMP_CLIENT"
        exit 1
    fi
    echo "==> Extracting PC client to $GAME_DIR..."
    unzip -q -o "$TIED_FILE" -d "$GAME_DIR"
    echo "$LATEST_VERSION" > "$GAME_DIR/.installed_version"
    rm -rf "$TMP_CLIENT"
fi

echo "==> Installing WebView login viewer and Vuplex compatibility patch..."
cp -f "$SCRIPT_DIR/scripts/webview-viewer.html" "$BASE_DIR/webview-viewer.html"
cp -f "$SCRIPT_DIR/scripts/webview-server.py" "$BASE_DIR/webview-server.py"
cp -f "$SCRIPT_DIR/scripts/patch_vuplex.py" "$BASE_DIR/patch_vuplex.py"
chmod +x "$BASE_DIR/webview-server.py" "$BASE_DIR/patch_vuplex.py"

if [ -f "$VUPLEX_DLL" ]; then
    python3 "$BASE_DIR/patch_vuplex.py" --apply "$VUPLEX_DLL"
fi

echo "==> Creating $APP_PATH..."
rm -rf "$APP_PATH"
mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources"
cp -f "$SCRIPT_DIR/scripts/launcher.sh" "$APP_PATH/Contents/MacOS/BrownDust2"
chmod +x "$APP_PATH/Contents/MacOS/BrownDust2"

cat > "$APP_PATH/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>BrownDust2</string>
    <key>CFBundleIdentifier</key>
    <string>com.github.aivenim.browndust2-macos</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>BrownDust2</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

xattr -dr com.apple.quarantine "$APP_PATH" 2>/dev/null || true
codesign --force --deep -s - "$APP_PATH" 2>/dev/null || true

cat << 'DONE'

========================================================================
Installation complete!
========================================================================
Launch BrownDust2 from /Applications/BrownDust2.app (1280x720 windowed).
On first launch, log in to download the full ~20 GB PC assets.

IMPORTANT — Signing in with Apple / Google:
  Because macOS Wine D3D11 translators do not support Vuplex Chromium's
  cross-process shared textures, the in-game webview popup appears blank.
  When you click "Sign in with Apple" (or Google), BrownDust2.app will
  automatically open http://127.0.0.1:9223/ in your browser so you can
  see and complete login cleanly.

  If Apple shows "This Apple Account has been locked for security reasons":
  1. Click "Unlock Account" in the viewer, then REFRESH the browser page
     (or choose "Recover Your Apple Account" from the top tab dropdown,
     or unlock via https://iforgot.apple.com in Safari / iOS).
  2. Complete Apple's unlock steps.
  3. Close the white popup (x) in-game, click "Sign in with Apple" again,
     click "Reconnect" in the browser viewer, and sign back in.
========================================================================
DONE
