<div align="center">

# Porthole

[porthole CLI](https://github.com/jgalea/porthole) | Porthole for the menu bar

[![License](https://img.shields.io/badge/LICENSE-MIT-5C9E31?style=for-the-badge)](LICENSE)
[![Built by](https://img.shields.io/badge/BUILT%20BY-REBELCODE-8A2BE2?style=for-the-badge)](https://rebelcode.com)

**A macOS menu bar app that shows whether your Reolink cameras are online, with the latest snapshot from each.**

</div>

Porthole drives the [`porthole`](https://github.com/jgalea/porthole) command-line tool, so it works at home over the LAN and abroad over the P2P relay.

![Porthole popover](docs/popover.png)

## Requirements

- macOS 14 or later, Apple Silicon
- The `porthole` CLI with `--json` support, on your `PATH`, in `/opt/homebrew/bin`, `/usr/local/bin` or `~/.cargo/bin`. Set another location under Settings.
- Cameras added and logged in through `porthole add` and `porthole login`. Porthole never sees camera passwords; the CLI reads the Keychain itself.

## Build

```sh
brew install xcodegen
./scripts/build.sh
```

This generates the Xcode project, builds a release app and installs it to `~/Applications/Porthole.app`.

## Use

The menu bar icon is a camera when everything is online, a crossed-out camera when one is offline and a warning triangle when the CLI can't be reached. Open it for a verdict and one card per camera. Statuses refresh every 15 minutes by default; snapshots are taken when you open the popover (if the last one is over five minutes old) or on demand. Click a thumbnail to open the snapshot in Preview. Snapshots are cached in `~/Library/Caches/Porthole/`.

The app icon is rendered by `design/make-icon.py` (needs `rsvg-convert`).

## License

MIT
