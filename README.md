# Aristotle

*Write Beyond the Ordinary*

A fast, native macOS menu-bar symbol picker (`Option + Space`) with ranked fuzzy search and zero-clipboard Unicode insertion.

## Features

- **Global Hotkey (`Option + Space`):** Open the floating palette from any app.
- **Ranked Fuzzy Search:** Typo-tolerant search powered by `Fuse-Swift` (e.g., `ome` → `ω`, `teta` → `θ`).
- **Zero-Clipboard Insertion:** Inserts Unicode characters directly at your cursor via `CGEvent` without overwriting your clipboard, plus a quick **Copy** button on every row.
- **Draggable & Snapping Palette:** Remembers its position and snaps cleanly to screen edges and centers.
- **Symbol Library:** Browse built-in Greek, Math, Arrows, and Logic symbols, or add your own custom symbols.
- **Native macOS Design:** Supports Light, Dark, and Tinted macOS appearances.

## Download & Install

1. Download **`Aristotle-v1.0.dmg`** from the [Releases](https://github.com/sheharanayanananda/Aristotle/releases/tag/v1.0) page.
2. Open the `.dmg` and drag **Aristotle.app** into **Applications**.
3. **First launch:** Because the app is not notarized, macOS Gatekeeper may warn on first open — **Right-click `Aristotle.app` → Open** (or run `xattr -cr /Applications/Aristotle.app`).
4. Grant **Accessibility** permission when prompted so `Option + Space` and direct text insertion work everywhere.

## Build from Source

```bash
# Build, install to /Applications, and launch
./scripts/install.sh

# Run tests
xcodebuild test -scheme aristotle -destination 'platform=macOS'

# Package a .dmg release
./scripts/release_dmg.sh v1.0
```

## Author

Engineered by [Thineth Shehara](https://shehara.dayzsolutions.com)

## License

GNU Affero General Public License v3.0 (AGPLv3) — see [LICENSE](LICENSE).
