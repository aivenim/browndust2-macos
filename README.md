# Brown Dust 2 for macOS (Apple Silicon)

Put this together so I could run the official Windows PC client of Brown Dust 2 on an Apple Silicon Mac. Updates, FMOD audio, the 20 GB PC assets, Sign in with Apple, and Google Play purchases all work. See [Technical details and architecture diagram](docs/TECHNICAL.md).

## Quick start

You need an Apple Silicon Mac on macOS 13 or newer with 25 GB of free disk space, and Rosetta 2 installs automatically if missing.

```bash
git clone https://github.com/aivenim/browndust2-macos.git && cd browndust2-macos && ./install.sh
```

Launch `/Applications/BrownDust2.app` once it finishes. Right-click it and click **Open** on first run if macOS blocks it, or run `./uninstall.sh` to remove it.

## Apple login and Google Play

Sign in with Apple opens in your browser at `http://127.0.0.1:9223/` since the in-game popup stays blank. If Apple locks your account, click **Unlock Account** and refresh that browser page. Finish the unlock steps, then sign in again. Store purchases open Google Play (`play.google.com`) in your Mac browser and drop into your in-game Product Mailbox.

| Google Play checkout in macOS browser | Delivered purchase in Product Mailbox |
| :---: | :---: |
| ![Google Play checkout in macOS browser](docs/images/google-play-checkout.jpg) | ![Delivered purchase in Brown Dust 2 Product Mailbox](docs/images/product-mailbox.jpg) |

## Disclaimers

- Unofficial community project not affiliated with NEOWIZ, GAMFS N, Apple, or Google.
- This repo holds setup scripts only, no game files.
- Use at your own risk since Wine and client DLL tweaks are unsupported by the publisher.
