#!/usr/bin/env bash
set -euo pipefail

APP_PATH="/Applications/BrownDust2.app"
BASE_DIR="$HOME/Library/Application Support/BrownDust2"
LOG_FILE="$HOME/Library/Logs/BrownDust2-wine.log"
KEEP_DATA=0

for arg in "$@"; do
    case "$arg" in
        --keep-data)
            KEEP_DATA=1
            ;;
        -h|--help)
            echo "Usage: $0 [--keep-data]"
            echo "  --keep-data  Remove BrownDust2.app but keep wineprefix and ~20 GB downloaded game assets."
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

pkill -f "webview-server.py" 2>/dev/null || true

if [ -d "$APP_PATH" ]; then
    echo "Removing $APP_PATH..."
    rm -rf "$APP_PATH"
fi

if [ "$KEEP_DATA" -eq 0 ] && [ -d "$BASE_DIR" ]; then
    read -r -p "Also delete $BASE_DIR (~20 GB game assets & Wine prefix)? [y/N] " reply
    case "$reply" in
        [yY]|[yY][eE][sS])
            echo "Removing $BASE_DIR..."
            rm -rf "$BASE_DIR"
            ;;
        *)
            echo "Keeping $BASE_DIR."
            ;;
    esac
elif [ "$KEEP_DATA" -eq 1 ]; then
    echo "Keeping $BASE_DIR (--keep-data)."
fi

rm -f "$LOG_FILE"
echo "Uninstall complete."
