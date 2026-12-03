#!/usr/bin/env bash
set -uo pipefail

BASE_DIR="$HOME/Library/Application Support/BrownDust2"
LOG_DIR="$HOME/Library/Logs"
LOG_FILE="$LOG_DIR/BrownDust2-wine.log"
PREFIX_DIR="$BASE_DIR/wineprefix"
GAME_DIR="$PREFIX_DIR/drive_c/Neowiz/Browndust2/Browndust2_10000001"
GAME_EXE="$GAME_DIR/BrownDust II.exe"
VUPLEX_DLL="$GAME_DIR/BrownDust II_Data/Plugins/x86_64/VuplexWebViewWindows.dll"
MANIFEST_URL="https://pc.bd2.pmang.cloud/browndust2starter/games/10000001/game.json"

WIN_WIDTH="${BD2_WIDTH:-1280}"
WIN_HEIGHT="${BD2_HEIGHT:-720}"
DEBUG_PORT="${BD2_DEBUG_PORT:-9222}"
VIEWER_PORT="${BD2_VIEWER_PORT:-9223}"

SERVER_SCRIPT="$BASE_DIR/webview-server.py"
PATCH_SCRIPT="$BASE_DIR/patch_vuplex.py"
SERVER_PID=""
WATCHER_PID=""

mkdir -p "$LOG_DIR" "$BASE_DIR"

cleanup() {
    if [ -n "$WATCHER_PID" ]; then
        kill "$WATCHER_PID" 2>/dev/null || true
    fi
    if [ -n "$SERVER_PID" ]; then
        kill "$SERVER_PID" 2>/dev/null || true
    fi
}
trap cleanup EXIT

show_alert() {
    local msg="$1"
    osascript -e "display alert \"BrownDust2\" message \"$msg\" as critical" >/dev/null 2>&1 || true
}

notify_user() {
    local msg="$1"
    osascript -e "display notification \"$msg\" with title \"BrownDust2\"" >/dev/null 2>&1 || true
}

patch_vuplex_if_known() {
    [ -f "$VUPLEX_DLL" ] && [ -f "$PATCH_SCRIPT" ] || return 0
    python3 "$PATCH_SCRIPT" --apply "$VUPLEX_DLL" >> "$LOG_FILE" 2>&1 || true
}

check_and_update_client() {
    local json_data parsed version file_rel base_url dl_url tmp_dir
    json_data="$(curl -fsSL --connect-timeout 5 --max-time 10 "$MANIFEST_URL" 2>/dev/null)" || return 0
    parsed="$(python3 -c '
import json, sys
try:
    d = json.loads(sys.stdin.read())
    print(d.get("last_version", ""))
    print(d.get("download_url", ""))
    print(d.get("last_file", {}).get("file", ""))
except Exception:
    pass
' <<< "$json_data")"
    version="$(echo "$parsed" | sed -n "1p")"
    base_url="$(echo "$parsed" | sed -n "2p")"
    file_rel="$(echo "$parsed" | sed -n "3p")"
    [ -n "$version" ] && [ -n "$base_url" ] && [ -n "$file_rel" ] || return 0

    local current=""
    [ -f "$GAME_DIR/.installed_version" ] && current="$(tr -d "[:space:]" < "$GAME_DIR/.installed_version")"
    if [ "$current" = "$version" ]; then
        return 0
    fi

    dl_url="${base_url%/}${file_rel}"
    echo "Updating PC client from ${current:-unknown} to $version ($dl_url)" >> "$LOG_FILE"
    notify_user "Updating BrownDust2 PC client to $version..."
    tmp_dir="$(mktemp -d /tmp/bd2-autoupdate.XXXXXX)"
    if curl -fsSL --retry 3 -o "$tmp_dir/pkg.tied.dat" "$dl_url" >> "$LOG_FILE" 2>&1 \
       && unzip -q -o "$tmp_dir/pkg.tied.dat" -d "$tmp_dir" >> "$LOG_FILE" 2>&1; then
        local tied_file
        tied_file="$(find "$tmp_dir" -maxdepth 1 -name "*.tied" | head -n 1)"
        if [ -n "$tied_file" ] && unzip -q -o "$tied_file" -d "$GAME_DIR" >> "$LOG_FILE" 2>&1; then
            echo "$version" > "$GAME_DIR/.installed_version"
            patch_vuplex_if_known
            echo "PC client updated to $version" >> "$LOG_FILE"
            notify_user "BrownDust2 updated to $version"
        else
            echo "Failed to extract .tied archive" >> "$LOG_FILE"
        fi
    else
        echo "Failed to download or unzip .tied.dat" >> "$LOG_FILE"
    fi
    rm -rf "$tmp_dir"
}

open_viewer_browser() {
    local url="http://127.0.0.1:${VIEWER_PORT}/"
    if [ -d "/Applications/Google Chrome.app" ]; then
        open -a "Google Chrome" "$url" >/dev/null 2>&1 || open "$url" >/dev/null 2>&1 || true
    else
        open "$url" >/dev/null 2>&1 || true
    fi
}

start_webview_bridge() {
    [ -f "$SERVER_SCRIPT" ] || return 0
    if ! curl -fsS --max-time 1 "http://127.0.0.1:${VIEWER_PORT}/" >/dev/null 2>&1; then
        BD2_DEBUG_PORT="$DEBUG_PORT" BD2_VIEWER_PORT="$VIEWER_PORT" \
            python3 "$SERVER_SCRIPT" >> "$LOG_FILE" 2>&1 &
        SERVER_PID=$!
    fi

    (
        seen_ids=""
        while true; do
            sleep 1.5
            page_ids="$(curl -fsS --max-time 1 "http://127.0.0.1:${DEBUG_PORT}/json/list" 2>/dev/null | python3 -c '
import json, sys
try:
    for item in json.load(sys.stdin):
        if item.get("type") == "page" and item.get("id"):
            print(item["id"])
except Exception:
    pass
' || true)"
            if [ -z "$page_ids" ]; then
                seen_ids=""
                continue
            fi
            new_found=0
            while IFS= read -r pid; do
                [ -n "$pid" ] || continue
                case " $seen_ids " in
                    *" $pid "*) ;;
                    *)
                        seen_ids="$seen_ids $pid"
                        new_found=1
                        ;;
                esac
            done <<< "$page_ids"
            if [ "$new_found" -eq 1 ]; then
                open_viewer_browser
            fi
        done
    ) &
    WATCHER_PID=$!
}

WINE_STAGING_BIN="/Applications/Wine Staging.app/Contents/Resources/wine/bin"
if [ -x "$WINE_STAGING_BIN/wine" ]; then
    WINE_CMD="$WINE_STAGING_BIN/wine"
    WINESERVER_CMD="$WINE_STAGING_BIN/wineserver"
elif command -v wine >/dev/null 2>&1; then
    WINE_CMD="$(command -v wine)"
    WINE_DIR="$(dirname "$WINE_CMD")"
    WINESERVER_CMD="${WINE_DIR}/wineserver"
else
    show_alert "Wine was not found. Please install Wine Staging or re-run install.sh."
    exit 1
fi

if [ ! -f "$GAME_EXE" ]; then
    show_alert "BrownDust II.exe was not found in wineprefix. Please run install.sh first."
    exit 1
fi

export WINEPREFIX="$PREFIX_DIR"
export WINEARCH="win64"
export WINEDEBUG="-all,err+all"
export WINEDLLOVERRIDES="d3d11,d3d10core,d3d9=n,b"
export DXVK_ASYNC=1
export MVK_CONFIG_LOG_LEVEL=0

{
    echo "========================================"
    echo "Launch: $(date)"
    echo "WINE_CMD: $WINE_CMD"
    echo "WINEPREFIX: $WINEPREFIX"
} >> "$LOG_FILE"

check_and_update_client
patch_vuplex_if_known
start_webview_bridge

cd "$GAME_DIR" || exit 1
"$WINE_CMD" "C:\\Neowiz\\Browndust2\\Browndust2_10000001\\BrownDust II.exe" \
    -screen-fullscreen 0 -screen-width "$WIN_WIDTH" -screen-height "$WIN_HEIGHT" >> "$LOG_FILE" 2>&1
RC=$?
echo "BrownDust II.exe exited with code: $RC" >> "$LOG_FILE"
"$WINESERVER_CMD" -w >> "$LOG_FILE" 2>&1 || true

if [ "$RC" -ne 0 ]; then
    show_alert "BrownDust II.exe exited with code $RC. Check ~/Library/Logs/BrownDust2-wine.log for details."
    exit "$RC"
fi
