# Brown Dust 2 — Windows PC Client for macOS (Apple Silicon)

Run the **official Windows PC client** of *Brown Dust 2* on Apple Silicon Macs using **Wine Staging 11.21** + **DXVK-macOS**, complete with automatic CDN updates, full audio, ~20 GB high-resolution PC assets, and a local browser bridge so **Sign in with Apple** (and other web logins) work cleanly.

---

## Disclaimers

- **Unofficial community project:** Not affiliated with, endorsed by, or supported by NEOWIZ, GAMFS N, Apple, or Google.
- **No copyrighted game files distributed:** This repository contains setup/launcher scripts only. `install.sh` downloads Wine Staging from [Gcenx/macOS_Wine_builds](https://github.com/Gcenx/macOS_Wine_builds), DXVK-macOS from [Gcenx/DXVK-macOS](https://github.com/Gcenx/DXVK-macOS), and the official PC game client directly from NEOWIZ's public CDN manifest.
- **Reversible client compatibility tweak (`VuplexWebViewWindows.dll`):** On macOS Wine, the game's embedded Chromium plugin (Vuplex 3D WebView) tries to share textures across processes using `ID3D11Device::OpenSharedResource`, which is unimplemented/unsupported across `DXVK-macOS`, `D3DMetal`, and `DXMT`, causing web login popups to appear blank. `scripts/patch_vuplex.py` backs up `VuplexWebViewWindows.dll` to `.orig` and enables software paint (`--vx-accelerated-paint-disabled`) + local Chromium remote debugging (`127.0.0.1:9222`) only when the exact known DLL SHA-256 matches. You can undo it anytime with `python3 scripts/patch_vuplex.py --restore <path>`.
- **Use at your own risk:** Modifying client DLLs or running under Wine is unsupported by the publisher. Use normal official accounts and payment methods.

---

## Tested Environment & Status

Tested on **Apple M1 Pro (16 GB RAM)**, **macOS 26.4.1**, **Rosetta 2**, **Wine Staging 11.21**, and **DXVK-macOS v1.10.3**:

- **Windows PC client (`BrownDust II.exe`)**: Boots smoothly at `1280×720` windowed with full ~20 GB PC assets and full FMOD audio.
- **Auto-updates**: `BrownDust2.app` checks NEOWIZ's `game.json` manifest on launch and pulls new `.tied.dat` client patches automatically.
- **Email login**: Works natively inside the game window.
- **Sign in with Apple / Web logins**: Works via the automatic local WebView viewer (`http://127.0.0.1:9223/`).
- **In-game purchases (Google Play)**: Payment goes through **Google Play** (`play.google.com` opens directly in your macOS browser) and delivered items appear straight in the in-game **Product Mailbox**. *(Standard caveat: verify transactions normally through official Google/provider receipts.)*
- **Known minor limitation**: Pre-rendered video cutscenes using `WindowsVideoMedia` may fail under Wine GStreamer (`0x80070057`), which does not block gameplay, asset downloads, or logins.

---

## Requirements

- Apple Silicon Mac (M1/M2/M3/M4) running macOS 13+
- **Rosetta 2** (installed automatically by `install.sh` if missing)
- **~25 GB free disk space** (~20–21 GB for full PC assets + Wine prefix)
- **Google Chrome** recommended (or default macOS browser) for the local WebView login viewer

---

## Installation

```bash
git clone https://github.com/aivenim/browndust2-macos.git
cd browndust2-macos
chmod +x install.sh uninstall.sh scripts/launcher.sh scripts/webview-server.py scripts/patch_vuplex.py
./install.sh
```

Then open **`/Applications/BrownDust2.app`** (if macOS asks about an app downloaded/built locally, right-click → **Open** the first time, or re-run `codesign --force --deep -s - /Applications/BrownDust2.app`).

### Environment Overrides

| Variable | Default | Description |
| --- | --- | --- |
| `BD2_WIDTH` | `1280` | Game window width |
| `BD2_HEIGHT` | `720` | Game window height |
| `BD2_DEBUG_PORT` | `9222` | Loopback Chromium DevTools port for Vuplex |
| `BD2_VIEWER_PORT` | `9223` | Loopback HTTP port for `webview-viewer.html` |

---

## Signing in with Apple ID (Important!)

### How Web Login Works on macOS
When you click **Sign in with Apple** (or another web-based login) in *Brown Dust 2*, the white popup inside the game window stays blank because macOS Wine's D3D11 layer cannot pass cross-process shared textures from `Vuplex WebView.vuplex` to Unity.

`BrownDust2.app` runs a small loopback-only bridge (`127.0.0.1:9223`) that detects when Vuplex opens a web page on `127.0.0.1:9222` and automatically opens **`http://127.0.0.1:9223/`** in Chrome (or your default browser):

- You see the live Apple ID page inside the browser viewer and can click, scroll, type, **`Cmd+A`** (mapped to Windows `Ctrl+A`), and **`Cmd+V`** paste normally.
- Once you complete sign-in, the OAuth callback finishes directly inside the game and logs your Apple ID account in.

### Disclaimer & Fix: *"This Apple Account has been locked for security reasons"*

Even if your Apple Account / iCloud password works fine on your Mac or iPhone, **Apple's servers may temporarily lock the account on first sign-in** because Vuplex identifies as an unrecognized Windows Chromium browser. You may also notice it repeatedly returning *"locked for security reasons"* even when pasting the exact right password.

**How to solve it:**
1. Click **Unlock Account** inside the viewer.
2. **Refresh the browser page (`http://127.0.0.1:9223/`)** — clicking *Unlock Account* opens Apple's unlock flow (`iforgot.apple.com`) in a new Vuplex tab, so refreshing (or selecting **`Recover Your Apple Account`** in the **tab dropdown** at the top of the viewer) brings up the unlock screen. *(You can also unlock your account directly in Safari or on a trusted iPhone/iPad at `https://iforgot.apple.com`.)*
3. Complete Apple's unlock verification flow (trusted device / 2FA).
4. Close the blank white popup in *Brown Dust 2* (`×`), click **Sign in with Apple** again, click **Reconnect** in the `http://127.0.0.1:9223/` browser tab, and sign back in with your Apple ID.

---

## Purchases (Google Play)

- **Payment goes through Google Play:** When you buy an item in-game, *Brown Dust 2* hands checkout off to **`play.google.com` in your macOS browser** (Safari/Chrome) using your Google Play payment methods, rather than an embedded in-game billing WebView.
- Once completed, your purchase delivers directly to the in-game **Product Mailbox**.
- **Disclaimer / safety note:** Always double-check payment popups, complete any 3DS/bank verification carefully, and confirm receipts directly in your official Google Play order history.

| Google Play checkout in macOS browser | Delivered purchase in Product Mailbox |
| :---: | :---: |
| ![Google Play checkout in macOS browser](docs/images/google-play-checkout.jpg) | ![Delivered purchase in Brown Dust 2 Product Mailbox](docs/images/product-mailbox.jpg) |

---

## Technical Overview

1. **Wine Staging 11.21 (`win64`) + DXVK-macOS v1.10.3**: Provides stable D3D11 rendering and FMOD audio without the Wine 10.0/11.0 `.NET` `DeleteFile`/`RemoveDirectoryRecursive` `GetLastError` regressions or `winecoreaudio.drv` startup hangs seen in some wrapper builds.
2. **Per-app `win7` AppDefault**: `Vuplex WebView.vuplex` runs with `Version=win7` in the Wine registry to avoid a missing `USERENV.dll.DeriveAppContainerSidFromAppContainerName` import crash, while `BrownDust II.exe` stays on `win10`.
3. **Loopback-only bridge (`127.0.0.1`)**: Both Vuplex's DevTools port (`9222`) and `webview-server.py` (`9223`) bind exclusively to `127.0.0.1` and exit when the launcher exits.

---

## Uninstalling

```bash
./uninstall.sh
# Or keep your Wine prefix and ~20 GB of downloaded assets:
./uninstall.sh --keep-data
```
