# MyIPWidget

A lightweight macOS desktop widget that displays your local and public IP address. Built with Swift + SwiftUI — no dependencies, no Electron, no menu bar clutter.

![macOS](https://img.shields.io/badge/macOS-13%2B-blue) ![Swift](https://img.shields.io/badge/Swift-6-orange) ![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Local IP** — detects your active network interface automatically
- **Public IP** — fetches from `api.ipify.org` every 30 seconds
- **Tap to refresh** — click anywhere on the panel (except the IP numbers) to refresh instantly; a spinning indicator shows progress. Clicking an IP number still copies it to the clipboard
- **Draggable** — drag anywhere on screen, position is remembered across restarts
- **No Dock icon** — runs silently in the background
- **Hover effect** — subtle highlight and drag cursor on mouse-over
- **Floating** — stays visible above other windows

## Preview

```
┌─────────────────────────────┐
│ NETWORK INFO           ⠿   │
│ Local   192.168.1.42        │
│ Public  203.74.12.88        │
│ en0 · 14:32:05              │
└─────────────────────────────┘
```

## Requirements

- macOS 13 Ventura or later
- Xcode Command Line Tools (`xcode-select --install`)

## Install

```bash
git clone https://github.com/young310/MyIPWidget.git
cd MyIPWidget
chmod +x build.sh
./build.sh
open MyIPWidget.app
```

The widget appears in the top-right corner. Drag it anywhere — position is saved automatically.

## Auto-start on Login

1. Open **System Settings → General → Login Items**
2. Click **+** and select `MyIPWidget.app`

## Project Structure

```
MyIPWidget/
├── Sources/
│   └── main.swift       # App entry point, IPMonitor, SwiftUI view
├── Info.plist           # App bundle metadata
├── build.sh             # Build script
└── MyIPWidget.widget/   # Übersicht widget (alternative, HTML/JS)
```

## How It Works

| Component | Detail |
|-----------|--------|
| Window level | `.floating` — stays above normal windows |
| Drag | `isMovableByWindowBackground = true` |
| Local IP | `getifaddrs()` syscall, scans `en0 → en1 → utun0` |
| Public IP | `URLSession` → `api.ipify.org`, async |
| Position | Saved to `UserDefaults` on every move |
| Refresh | 30-second `Timer` (silent, no indicator) |
| Manual refresh | Tap the panel → `manualRefresh()`, shows a spinning `arrow.clockwise` until public IP returns (5s safety net) |

## License

MIT
