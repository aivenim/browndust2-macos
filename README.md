# Brown Dust 2 Windows PC client on Apple Silicon

For context, I put this together to run the official Windows PC client of Brown Dust 2 on my Apple Silicon Mac with Wine Staging 11.21 and DXVK-macOS. Works fine so far. PlayCover is decent for the iOS build, sure, but I wanted the PC client with its updates, full audio, the 20 GB asset pack, and working Sign in with Apple.

## TL;DR

Want the PC client on an Apple Silicon Mac without messing with Wine? You only need macOS 13 or newer and 25 GB of free space.

1. Open **Terminal** (`Cmd+Space`, type `Terminal`, press `Return`).
2. Paste this command and hit `Return`:

```bash
git clone https://github.com/aivenim/browndust2-macos.git && cd browndust2-macos && ./install.sh
```

3. Click **Install** if macOS prompts for Command Line Tools, then run that same command again once it finishes. Wait until Terminal says `Installation complete.`
4. Open **Finder**, head into **Applications**, and launch **BrownDust2**. macOS may block it the first time, so right-click **BrownDust2** and click **Open**.
5. Log in and let the game download its 20 GB PC asset pack.
6. Using **Sign in with Apple**? The white box inside the game stays blank, and your browser pops open `http://127.0.0.1:9223/` where you can sign in normally. If Apple says your account is locked, click **Unlock Account**, refresh that page, finish the unlock check, and try again (full steps in [If Apple locks your account](#if-apple-locks-your-account)).
7. Store purchases open Google Play in your Mac browser, and bought items land in your in-game Product Mailbox.

Done with it later? Run `./uninstall.sh` inside the `browndust2-macos` folder.

## Disclaimers

- Unofficial fan project. NEOWIZ, GAMFS N, Apple, and Google have nothing to do with this repo.
- Only scripts live here, zero game files. `install.sh` fetches Wine Staging from [Gcenx/macOS_Wine_builds](https://github.com/Gcenx/macOS_Wine_builds), DXVK-macOS from [Gcenx/DXVK-macOS](https://github.com/Gcenx/DXVK-macOS), and the official PC client straight from NEOWIZ's public CDN manifest.
- `scripts/patch_vuplex.py` applies a small, reversible patch to `VuplexWebViewWindows.dll`. On macOS Wine, the game's embedded Chromium plugin (Vuplex 3D WebView) tries to share textures across processes using `ID3D11Device::OpenSharedResource`, and neither DXVK-macOS, D3DMetal, nor DXMT implements that API. That is why web login popups stay white. Before touching anything, the script checks the DLL's exact SHA-256 hash, saves a `.orig` backup, and enables software paint (`--vx-accelerated-paint-disabled`) plus local Chromium remote debugging on `127.0.0.1:9222`. Undo it anytime with `python3 scripts/patch_vuplex.py --restore <path>`.
- Use this at your own risk. The publisher does not support Wine or patched DLLs, so stick to your normal official accounts and payment methods.

## What works

Tested on my Apple M1 Pro (16 GB RAM) running macOS 26.4.1, Rosetta 2, Wine Staging 11.21, and DXVK-macOS v1.10.3:

- `BrownDust II.exe` boots in a 1280x720 window with the full 20 GB PC asset pack and FMOD audio.
- `BrownDust2.app` checks NEOWIZ's `game.json` manifest on launch and grabs new `.tied.dat` patches automatically.
- Email login works right inside the game.
- Sign in with Apple and other web logins work through the local viewer at `http://127.0.0.1:9223/`.
- Purchases go through Google Play (`play.google.com`) in your Mac browser and drop into the in-game Product Mailbox. Check receipts in your Google Play order history.
- Pre-rendered video cutscenes using `WindowsVideoMedia` may fail under Wine GStreamer (`0x80070057`). Everything else works fine tho.

## Requirements

- Apple Silicon Mac on macOS 13 or newer.
- Rosetta 2 (`install.sh` grabs it if missing).
- At least 25 GB of free storage (20 to 21 GB goes to PC assets and the Wine prefix).
- Google Chrome or your default Mac browser for the login viewer.

## Installation

```bash
git clone https://github.com/aivenim/browndust2-macos.git
cd browndust2-macos
chmod +x install.sh uninstall.sh scripts/launcher.sh scripts/webview-server.py scripts/patch_vuplex.py
./install.sh
```

Then launch `/Applications/BrownDust2.app`. If macOS blocks the locally built app on first run, right-click it and click **Open**, or run `codesign --force --deep -s - /Applications/BrownDust2.app`.

### Environment overrides

| Variable | Default | Description |
| --- | --- | --- |
| `BD2_WIDTH` | `1280` | Game window width |
| `BD2_HEIGHT` | `720` | Game window height |
| `BD2_DEBUG_PORT` | `9222` | Loopback Chromium DevTools port for Vuplex |
| `BD2_VIEWER_PORT` | `9223` | Loopback HTTP port for `webview-viewer.html` |

## Signing in with Apple

### How the browser bridge works

Clicking **Sign in with Apple** in Brown Dust 2 pops up a blank white box. macOS Wine's D3D11 layer cannot pass cross-process shared textures from `Vuplex WebView.vuplex` to Unity, so nothing renders there.

`BrownDust2.app` works around that with a local bridge on `127.0.0.1:9223`. Whenever Vuplex opens a page on `127.0.0.1:9222`, the bridge opens `http://127.0.0.1:9223/` in Chrome or your default browser:

- The live Apple login page shows up right in your browser, where you can click, scroll, type, press `Cmd+A` (mapped to Windows `Ctrl+A`), and paste with `Cmd+V`.
- Finish signing in and the OAuth callback logs your Apple Account straight into the game.

### If Apple locks your account

Apple may lock your Apple Account on first sign-in even when your password works fine on iCloud. Vuplex identifies as an unrecognized Windows Chromium browser, which trips Apple's security check. Sometimes `"This Apple Account has been locked for security reasons"` even loops after you paste the right password.

Here is how I got past it:

1. Click **Unlock Account** inside the viewer.
2. Refresh `http://127.0.0.1:9223/` in your browser. Clicking **Unlock Account** opens `iforgot.apple.com` in a second Vuplex tab, so refreshing or picking **Recover Your Apple Account** in the top tab dropdown loads that screen. You can also unlock directly in Safari or on a trusted iPhone or iPad at `https://iforgot.apple.com`.
3. Finish Apple's two-factor authentication check on a trusted device.
4. Close the blank white popup in Brown Dust 2, click **Sign in with Apple** again, hit **Reconnect** in the `http://127.0.0.1:9223/` tab, and sign back in.

## Purchases through Google Play

Buying something in Brown Dust 2 opens checkout on `play.google.com` in your Mac browser using your Google Play payment methods. Once payment goes through, the item lands in your in-game Product Mailbox.

Double-check payment popups before confirming, finish any 3-D Secure or bank check, and check receipts in your Google Play order history.

| Google Play checkout in macOS browser | Delivered purchase in Product Mailbox |
| :---: | :---: |
| ![Google Play checkout in macOS browser](docs/images/google-play-checkout.jpg) | ![Delivered purchase in Brown Dust 2 Product Mailbox](docs/images/product-mailbox.jpg) |

## Technical notes

1. Wine Staging 11.21 (64-bit prefix) with DXVK-macOS v1.10.3 runs D3D11 rendering and FMOD audio. It skips the `.NET` `DeleteFile` and `RemoveDirectoryRecursive` `GetLastError` regressions and `winecoreaudio.drv` startup hangs seen in some Wine 10 and 11 wrapper builds.
2. `Vuplex WebView.vuplex` gets a per-app `Version=win7` registry entry so it avoids a missing `USERENV.dll.DeriveAppContainerSidFromAppContainerName` import crash. `BrownDust II.exe` stays on `win10`.
3. Vuplex DevTools (`9222`) and `webview-server.py` (`9223`) bind strictly to `127.0.0.1` and shut down when the launcher exits.

## Uninstalling

```bash
./uninstall.sh
# Or keep your Wine prefix and downloaded game assets:
./uninstall.sh --keep-data
```
