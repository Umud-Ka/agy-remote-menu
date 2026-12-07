# AGy Remote Menu

A tiny, zero-dependency native macOS menu bar app (`AppKit` / Swift) for starting, stopping, and monitoring the [Google Antigravity CLI (`agy`)](https://antigravity.google) `remote-control` background daemon.

Features a vector cow icon drawn directly with CoreGraphics (`isTemplate = true`, adapts automatically to Light and Dark menu bars):
- **Running:** solid black (white on Dark Mode) cow with wide surprised eyes.
- **Stopped:** pale gray sleeping cow with closed eyes.

## Controls

- **Left-click:** opens a minimal menu (`Start` / `Stop` and `Quit`).
- **Right-click** (or `Ctrl` + click): toggles the daemon immediately without opening the menu.
- **Auto-sync:** checks `agy remote-control status` on launch, on wake from sleep, on click, and every 12 seconds in the background — manual `agy remote-control start/stop` changes in Terminal are reflected automatically.

## Requirements

- macOS 12.0 (Monterey) or later (Intel `x86_64` or Apple Silicon `arm64`)
- Xcode Command Line Tools (`xcode-select --install`)
- `agy` CLI installed (`~/.local/bin/agy`, `/usr/local/bin/agy`, or `/opt/homebrew/bin/agy`)

## Install (with Login Autostart)

Builds `AGyRemoteMenu.app`, installs it into `/Applications`, and registers a user `LaunchAgent` (`~/Library/LaunchAgents/com.umud.agy-remote-menu.plist`) so the icon launches automatically on login:

```bash
./install.sh
```

## Build Only

Builds `build/AGyRemoteMenu.app` (~140 KB native binary, ~9 MB RAM footprint, no Dock icon):

```bash
./build.sh
```

## Uninstall

Stops the app, removes the `LaunchAgent`, and deletes `/Applications/AGyRemoteMenu.app`:

```bash
./uninstall.sh
```

## Note

Built with AI assistance (vibe-coded with Antigravity) for personal use on a 2015 Mac running macOS Monterey. The entire app is ~500 lines of dependency-free Swift, so it's easy to audit before running.

## License

MIT
