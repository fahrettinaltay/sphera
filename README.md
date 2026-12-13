<p align="left">
  <img src="assets/icon.png" alt="Sphera app icon" width="76" />
</p>

# Sphera

<p align="left">
  <strong>English</strong> · <a href="README.tr.md">Türkçe</a>
</p>

[![macOS](https://img.shields.io/badge/macOS-13.0%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white)](https://swift.org/)
[![CI](https://github.com/fahrettinaltay/sphera/actions/workflows/ci.yml/badge.svg)](https://github.com/fahrettinaltay/sphera/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E.svg)](LICENSE)
[![GitHub Sponsors](https://img.shields.io/badge/Sponsor-GitHub-EA4AAA?logo=github-sponsors&logoColor=white)](https://github.com/sponsors/fahrettinaltay)
[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-Support-FFDD00?logo=buy-me-a-coffee&logoColor=000000)](https://buymeacoffee.com/fahrettinaltay)

**Sphera** is a lightweight, native macOS desktop wallpaper widget that renders your live **GitHub contribution graph**, streaks, and daily activity directly onto your desktop wallpaper—sitting cleanly behind your desktop icons across all Spaces with near-zero idle CPU usage.

<p align="center">
  <img src="assets/preview.png" alt="Sphera desktop wallpaper preview" width="880" />
</p>

---

## Features

- **Native Wallpaper Layer:** Runs silently as a macOS menu bar agent (`LSUIElement`), pinned directly above your wallpaper and below desktop icons across all Spaces and Mission Control.
- **Zero-Lag Metal Rendering:** Tight-fitting borderless `NSWindow` + single-pass SwiftUI `Canvas` grid (~371 cells drawn in one GPU pass) for buttery desktop selection and 0.0% idle CPU.
- **Free Drag & Multi-Monitor Support:** Unlock with `⌘M` (**Move Widget**) to drag anywhere across single or multiple displays with automatic outer-edge clamping—or smoothly glide between 7 snap presets.
- **Customizable Aesthetics:**
  - **5 Built-in Themes:** GitHub Emerald, Ocean Cyan, Sunset Amber, Orchid Purple, Monochrome Ice
  - **3 Card Styles:** Frosted Glass (`NSVisualEffectView`), Dark Matte, Minimal Floating
  - **3 Time Windows:** Last 12 Months, Last 6 Months, Last 3 Months
- **Live Stats & Instant Startup:** Displays total contributions, active streak, longest streak, and today's commits. Caches your last snapshot locally so the widget appears immediately at login—even before Wi-Fi connects.
- **100% Local & Private:** No backend servers, no analytics, no telemetry. Your read-only GitHub token stays locally on your Mac with `0600` (user-only) file permissions.

---

## Installation

### Requirements
- macOS 13.0 (Ventura) or newer
- Swift 5.9+ (Xcode Command Line Tools: `xcode-select --install`)

### One-Command Install (Recommended)

```bash
git clone https://github.com/fahrettinaltay/sphera.git
cd sphera
./install.sh
```

This builds a release `Sphera.app` into `~/Applications/Sphera.app`, registers a `LaunchAgent` so it starts automatically on every Mac login, and launches it immediately.

### Preview Without Installing (Demo Mode)

Want to try themes, styles, and dragging over your own wallpaper before connecting GitHub?

```bash
swift run Sphera --demo
```

---

## Connecting GitHub (15 Seconds)

On first launch, **Sphera** automatically opens a guided setup dialog:

1. Click **"Open GitHub Token Page ↗"** inside the dialog (or open this [pre-filled GitHub token link](https://github.com/settings/tokens/new?description=Sphera&scopes=read:user)).
2. Click **"Generate token"** *(only `read:user` is needed for public contributions; optionally also check `repo` to include private repository contributions)*.
3. Paste your GitHub username and `ghp_…` token into Sphera and click **Save**.

Your credentials are stored locally at `~/Library/Application Support/Sphera/config.json` with `0600` permissions and can be updated anytime via the menu bar icon (`⊞` → **GitHub Settings…**).

---

## Menu Bar Controls

Click the grid icon (`⊞`) in the macOS menu bar:

| Action | Shortcut | Description |
| --- | --- | --- |
| **Refresh Now** | `⌘R` | Fetch latest contributions immediately (also syncs every 30 min & on wake) |
| **Move Widget (Drag Freely)** | `⌘M` | Unlock to drag anywhere across displays; click **Done** or press `Esc` to lock |
| **Time Range** | — | Switch between 12 Months, 6 Months, or 3 Months |
| **Snap Position** | — | Glide smoothly to Bottom/Top Center, Corners, or Center |
| **Theme** | — | Switch between 5 color palettes |
| **Card Style** | — | Choose Frosted Glass, Dark Matte, or Minimal Floating |
| **Launch at Login** | — | Toggle automatic startup via `LaunchAgent` |
| **GitHub Settings…** | `⌘,` | Update username or Personal Access Token |
| **Quit Sphera** | `⌘Q` | Stop the agent (reopen anytime via Spotlight) |

---

## Architecture

Sphera is structured as a modular **Swift Package** following **SOLID** principles and Clean Architecture boundaries:

```text
Sources/
├── Sphera/
│   └── SpheraApp.swift                  # Composition root (Dependency Injection)
└── SpheraCore/
    ├── Domain/
    │   ├── Models.swift                 # Pure domain models & streak analytics
    │   ├── Preferences.swift            # Theme, TimeRange, Position, CardStyle enums
    │   └── Protocols.swift              # Segregated abstractions (ISP & DIP)
    ├── Data/
    │   ├── GitHubGraphQLFetcher.swift   # GitHub GraphQL API client
    │   ├── DemoContributionFetcher.swift# Preview generator & in-memory doubles (LSP)
    │   ├── LocalFileStorage.swift       # 0600 credentials store & offline snapshot cache
    │   └── UserDefaultsPreferencesStore.swift
    ├── System/
    │   ├── LaunchAgentManager.swift     # macOS LaunchAgent lifecycle
    │   ├── ScreenBoundsHelper.swift     # Pure testable multi-monitor drag clamping
    │   └── DraggableDesktopWindow.swift # Tight-fitting borderless desktop NSWindow
    └── Presentation/
        ├── Themes.swift                 # Open/Closed color palettes (OCP)
        ├── CalendarFormatter.swift      # Non-overlapping month labels & formatters
        ├── ContributionViewModel.swift  # Protocol-driven state & polling
        ├── GlassBackgroundView.swift    # Native NSVisualEffectView wrapper
        ├── DesktopHeatmapView.swift     # Single-pass Metal Canvas heatmap card
        ├── StatusBarController.swift    # Menu bar controller
        ├── CredentialsDialog.swift      # Guided first-launch onboarding dialog
        └── AppDelegate.swift            # Window animations & wake/display observers
Tests/
└── SpheraTests/
    └── SpheraCoreTests.swift            # Swift Testing unit test suite
```

### Running Tests

```bash
swift test --enable-swift-testing --disable-xctest
```

---

## Uninstall

```bash
./uninstall.sh          # Stops LaunchAgent and removes ~/Applications/Sphera.app
./uninstall.sh --purge  # Also removes local config, cache, and logs
```

---

## Support

If **Sphera** brightens your desktop and you'd like to support independent open-source macOS tools:

[![GitHub Sponsors](https://img.shields.io/badge/💖%20Sponsor%20on%20GitHub-fahrettinaltay-EA4AAA?style=for-the-badge&logo=github-sponsors&logoColor=white)](https://github.com/sponsors/fahrettinaltay)
[![Buy Me a Coffee](https://img.shields.io/badge/☕%20Buy%20Me%20a%20Coffee-fahrettinaltay-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=000000)](https://buymeacoffee.com/fahrettinaltay)

---

## License

MIT © 2026 [Fahrettin Altay](https://github.com/fahrettinaltay)
