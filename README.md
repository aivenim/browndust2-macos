# Brown Dust 2 Windows PC client for macOS on Apple Silicon

Run the official Windows PC client of Brown Dust 2 on Apple Silicon Macs with Wine Staging 11.21 and DXVK-macOS. The launcher downloads client updates from the NEOWIZ CDN, plays full audio, loads the full 20 GB PC asset pack, and opens a local browser bridge for Sign in with Apple and other web logins.

## TL;DR for non-technical users

This installer sets up the Windows PC version of Brown Dust 2 on an Apple Silicon Mac. You need macOS 13 or newer and at least 25 GB of free storage.

1. Open the **Terminal** app (`Cmd+Space`, type `Terminal`, press `Return`).
2. Paste this command into Terminal and press `Return`:

```bash
git clone https://github.com/aivenim/browndust2-macos.git && cd browndust2-macos && ./install.sh
```

3. Click **Install** if macOS prompts for Command Line Tools, then run the command again after it finishes. Wait until Terminal prints `Installation complete.`
4. Open **Finder** and launch **BrownDust2** inside **Applications**. If macOS blocks the app the first time, right-click **BrownDust2** and click **Open**.
5. Sign in and let the game download the 20 GB PC asset pack.
6. If you use **Sign in with Apple**, the white box inside the game stays blank while your browser opens `http://127.0.0.1:9223/`. Sign in inside that browser tab instead. If Apple says your account is locked, click **Unlock Account**, refresh the browser page, finish the unlock check, and try **Sign in with Apple** again. See [If Apple locks your account](#if-apple-locks-your-account) for the full steps.
7. If you buy anything in the store, checkout opens on Google Play in your Mac browser, and the item goes to your in-game Product Mailbox.

To remove the app later, run `./uninstall.sh` inside the `browndust2-macos` folder. Read the sections below for disclaimers and troubleshooting.

## Disclaimers

- This is an unofficial community project. NEOWIZ, GAMFS N, Apple, and Google do not endorse or support it.
- This repository contains setup and launcher scripts only and distributes no game files. `install.sh` downloads Wine Staging from [Gcenx/macOS_Wine_builds](https://github.com/Gcenx/macOS_Wine_builds), DXVK-macOS from [Gcenx/DXVK-macOS](https://github.com/Gcenx/DXVK-macOS), and the official PC client from NEOWIZ's public CDN manifest.
- `scripts/patch_vuplex.py` applies a reversible compatibility tweak to `VuplexWebViewWindows.dll`. On macOS Wine, the game's embedded Chromium plugin, Vuplex 3D WebView, shares textures across processes using `ID3D11Device::OpenSharedResource`. Neither DXVK-macOS, D3DMetal, nor DXMT implements that API, so web login popups stay blank. The script checks that the DLL matches the exact known SHA-256 hash and backs it up to `.orig`. It then enables software paint with `--vx-accelerated-paint-disabled` and local Chromium remote debugging on `127.0.0.1:9222`. Run `python3 scripts/patch_vuplex.py --restore <path>` to revert the file at any time.
- Use this setup at your own risk. The publisher does not support running the Windows client under Wine or modifying client DLLs. Use your normal official accounts and payment methods.

## Tested environment and status

Tested on an Apple M1 Pro with 16 GB RAM, macOS 26.4.1, Rosetta 2, Wine Staging 11.21, and DXVK-macOS v1.10.3:

- `BrownDust II.exe` boots in a 1280x720 window with the full 20 GB PC asset pack and FMOD audio.
- `BrownDust2.app` checks NEOWIZ's `game.json` manifest on launch and downloads new `.tied.dat` client patches.
- Email login works inside the game window.
- Sign in with Apple and other web logins work through the local WebView viewer at `http://127.0.0.1:9223/`.
- In-game payments go through Google Play at `play.google.com` in your macOS browser, and purchased items arrive in the in-game Product Mailbox. Check receipts in your official Google Play order history.
- Pre-rendered video cutscenes using `WindowsVideoMedia` may fail under Wine GStreamer with error `0x80070057`. That error does not block gameplay, asset downloads, or logins.

## Requirements

- An Apple Silicon Mac running macOS 13 or newer.
- Rosetta 2. `install.sh` installs it if it is missing.
- At least 25 GB of free disk space for the Wine prefix and the 20 to 21 GB of PC assets.
- Google Chrome or your default macOS browser for the local WebView login viewer.

## Installation

```bash
git clone https://github.com/aivenim/browndust2-macos.git
cd browndust2-macos
chmod +x install.sh uninstall.sh scripts/launcher.sh scripts/webview-server.py scripts/patch_vuplex.py
./install.sh
```

Open `/Applications/BrownDust2.app`. If macOS blocks the locally built app on the first run, right-click it and select Open, or run `codesign --force --deep -s - /Applications/BrownDust2.app`.

### Environment overrides

| Variable | Default | Description |
| --- | --- | --- |
| `BD2_WIDTH` | `1280` | Game window width |
| `BD2_HEIGHT` | `720` | Game window height |
| `BD2_DEBUG_PORT` | `9222` | Loopback Chromium DevTools port for Vuplex |
| `BD2_VIEWER_PORT` | `9223` | Loopback HTTP port for `webview-viewer.html` |

## Signing in with Apple

### How web login works on macOS

When you click **Sign in with Apple** or another web login option in Brown Dust 2, the white popup inside the game stays blank. macOS Wine's D3D11 layer cannot pass cross-process shared textures from `Vuplex WebView.vuplex` to Unity.

`BrownDust2.app` runs a loopback bridge on `127.0.0.1:9223` that polls `127.0.0.1:9222` for new Vuplex pages and opens `http://127.0.0.1:9223/` in Chrome or your default browser:

- The browser viewer shows the live Apple login page. You can click, scroll, type, press `Cmd+A` mapped to Windows `Ctrl+A`, and paste with `Cmd+V`.
- After you finish signing in, the OAuth callback completes inside the game and logs in your Apple Account.

### If Apple locks your account

Apple's servers may lock your Apple Account on the first sign-in even when your password works on your Mac or iPhone, because Vuplex identifies itself as an unrecognized Windows Chromium browser. The sign-in dialog can also keep showing `"This Apple Account has been locked for security reasons"` even when you paste the right password.

Follow these steps to unlock and sign in:

1. Click **Unlock Account** inside the viewer.
2. Refresh `http://127.0.0.1:9223/` in your browser. Clicking **Unlock Account** opens `iforgot.apple.com` in a second Vuplex tab, so refreshing or picking **Recover Your Apple Account** in the top tab dropdown loads the unlock screen. You can also unlock your account in Safari or on a trusted iPhone or iPad at `https://iforgot.apple.com`.
3. Complete Apple's unlock verification using two-factor authentication on a trusted device.
4. Close the blank white popup in Brown Dust 2, click **Sign in with Apple** again, click **Reconnect** in the `http://127.0.0.1:9223/` browser tab, and sign in with your Apple Account.

## Purchases through Google Play

When you buy an item in Brown Dust 2, checkout opens on `play.google.com` in your macOS browser using your Google Play payment methods instead of an embedded billing WebView. Once payment finishes, the item appears in your in-game Product Mailbox.

Check payment popups before confirming, complete any 3-D Secure or bank verification, and verify receipts in your Google Play order history.

| Google Play checkout in macOS browser | Delivered purchase in Product Mailbox |
| :---: | :---: |
| ![Google Play checkout in macOS browser](docs/images/google-play-checkout.jpg) | ![Delivered purchase in Brown Dust 2 Product Mailbox](docs/images/product-mailbox.jpg) |

## Technical overview

1. Wine Staging 11.21 in a 64-bit prefix with DXVK-macOS v1.10.3 runs D3D11 rendering and FMOD audio. This pairing avoids the `.NET` `DeleteFile` and `RemoveDirectoryRecursive` `GetLastError` regressions and `winecoreaudio.drv` startup hangs seen in some Wine 10 and 11 wrapper builds.
2. `Vuplex WebView.vuplex` uses a per-app `Version=win7` registry entry so it does not crash on a missing `USERENV.dll.DeriveAppContainerSidFromAppContainerName` import, while `BrownDust II.exe` stays on `win10`.
3. Both Vuplex's DevTools port `9222` and `webview-server.py` on port `9223` bind only to `127.0.0.1` and exit when the launcher exits.

## Uninstalling

```bash
./uninstall.sh
# Or keep your Wine prefix and downloaded game assets:
./uninstall.sh --keep-data
```
