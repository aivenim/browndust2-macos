# Technical architecture

```mermaid
flowchart TD
    Launcher["BrownDust2.app launcher (scripts/launcher.sh)"]
    CDN["NEOWIZ CDN manifest (game.json and .tied.dat)"]
    Wine["Wine Staging 11.21 (win64) and DXVK-macOS v1.10.3"]
    Game["BrownDust II.exe (win10)"]
    Vuplex["Vuplex WebView.vuplex (win7, patched DLL)"]
    CDP["127.0.0.1:9222 (Chromium DevTools)"]
    Server["webview-server.py (127.0.0.1:9223)"]
    OAuthBrowser["macOS Browser (Apple OAuth)"]
    PlayBrowser["macOS Browser (play.google.com)"]

    Launcher -->|Check and extract updates| CDN
    Launcher -->|Launch prefix| Wine
    Wine --> Game
    Wine --> Vuplex
    Vuplex -->|Software paint and CDP| CDP
    CDP -->|Proxy targets| Server
    Server -->|Serve webview-viewer.html| OAuthBrowser
    Game -->|Store checkout URL| PlayBrowser
```

## Why the Vuplex patch exists

- `ID3D11Device::OpenSharedResource` is unimplemented on DXVK-macOS, D3DMetal, and DXMT, so Vuplex 3D WebView cannot share cross-process textures to Unity.
- `scripts/patch_vuplex.py` verifies the exact SHA-256 hash of `VuplexWebViewWindows.dll`, saves a `.orig` backup, sets `--vx-accelerated-paint-disabled`, and enables loopback Chromium DevTools on `127.0.0.1:9222`.
- `scripts/webview-server.py` binds strictly to `127.0.0.1:9223` and stops when the launcher exits.
- Revert the DLL patch anytime with `python3 scripts/patch_vuplex.py --restore <path>`.

## Runtime choices

- Wine Staging 11.21 in a 64-bit prefix with DXVK-macOS v1.10.3 avoids `.NET` `DeleteFile` and `RemoveDirectoryRecursive` regressions and `winecoreaudio.drv` startup hangs seen in some Wine 10 and 11 builds.
- A per-app `Version=win7` registry override on `Vuplex WebView.vuplex` prevents a missing `USERENV.dll.DeriveAppContainerSidFromAppContainerName` import crash while `BrownDust II.exe` stays on `win10`.
- Pre-rendered `WindowsVideoMedia` cutscenes may fail under Wine GStreamer with error `0x80070057`.

## Environment overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `BD2_WIDTH` | `1280` | Game window width in pixels |
| `BD2_HEIGHT` | `720` | Game window height in pixels |
| `BD2_DEBUG_PORT` | `9222` | Loopback Chromium DevTools port for Vuplex |
| `BD2_VIEWER_PORT` | `9223` | Loopback HTTP port for `webview-viewer.html` |

## Uninstall commands

```bash
./uninstall.sh
./uninstall.sh --keep-data
```
