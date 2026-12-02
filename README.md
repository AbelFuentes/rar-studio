# RAR Studio

A native macOS application for inspecting, organizing and extracting RAR archives.

RAR Studio is built with SwiftUI and Swift 6 concurrency, following an MVVM
architecture with Clean Architecture boundaries. Archive inspection and
extraction are planned on top of the `unar` and `lsar` command-line tools; the
current build is the application foundation and visual shell.

## Technology stack

| Component | Technology |
|---|---|
| Language | Swift 6 (Swift 6 language mode, strict concurrency) |
| UI | SwiftUI (AppKit only where SwiftUI has no equivalent: `NSOpenPanel`, app delegate) |
| Platform | macOS 15.0 or later |
| Architecture | MVVM + Clean Architecture boundaries |
| Concurrency | Swift Concurrency (`async`/`await`, `@Observable`, actor isolation) |
| Testing | Swift Testing (unit), XCTest (UI) |
| Project | Xcode project, no third-party dependencies |

## Requirements

- macOS 15.0 or later (developed on macOS 27.2).
- Xcode 27.2 or later (Swift 6.4 toolchain).
- Apple Silicon or Intel Mac. The project builds for the active architecture by
  default and archives universal binaries.

No Homebrew packages, accounts or signing team are required. The app is signed
ad-hoc ("Sign to Run Locally") and runs inside the App Sandbox with only the
user-selected read/write file entitlement.

## Open the project

```bash
open RARStudio.xcodeproj
```

Then select the **RARStudio** scheme and press **Run** (⌘R).

## Build and run from the command line

```bash
# Build
xcodebuild -project RARStudio.xcodeproj -scheme RARStudio -configuration Debug \
  -destination 'platform=macOS' build

# Test (Swift Testing unit tests + XCUITest UI tests)
xcodebuild test -project RARStudio.xcodeproj -scheme RARStudio \
  -destination 'platform=macOS'

# Run the built app
open ~/Library/Developer/Xcode/DerivedData/RARStudio-*/Build/Products/Debug/RARStudio.app
```

## Current implementation status

Implemented in this foundation release:

- Native SwiftUI window with a persistent sidebar and five destinations.
- Dark glassmorphism design system (color, spacing, radius and typography
  tokens, glass surfaces, cards, panels, buttons, sidebar rows, empty states).
- Dashboard with welcome header, drag-and-drop import surface, native
  `NSOpenPanel` file picker, session statistics and empty recent activity.
- Session-only archive list: selected `.rar`, `.rev` and `r00`-style split
  volumes are validated and listed. Nothing is read from or written to disk.
- Sidebar navigation with selected and hover states.
- Unit tests for the import use case and the dashboard view model, plus UI tests
  for the dashboard shell and sidebar navigation.
- App Sandbox + `NSOpenPanel` + security-scoped access preparation
  (`SecurityScopedAccess`).

Intentionally **not** implemented yet (the UI says so explicitly):

- Reading, inspecting or extracting archives. No `unar`/`lsar` invocation exists.
- Archive tree visualization, selective extraction, passwords, multipart
  handling, extraction queue, progress, history and persistence.
- Settings. The Settings screen is a read-only placeholder; no preferences are
  stored.

## Architecture

```
RARStudio/
├── App/                 Entry point, app delegate, scene state, composition root
├── Presentation/        SwiftUI screens and view models (no business logic)
├── Domain/              Entities, ports (protocols) and use cases
├── Infrastructure/      Adapters: AppKit file panels, security-scoped access
├── Shared/              Design system, extensions, logging
└── Resources/           Asset catalog (AppIcon, AccentColor)
```

Layers point inward: the presentation layer depends on domain ports and use
cases, never on concrete infrastructure types. `AppDependencies` is the single
composition root and is injected into `AppState`; view models receive their
dependencies through initializers, which is what makes them testable with fakes.

The `Archive`, `ArchiveStatistics`, `ArchiveSelectionProviding` and
`ImportArchivesUseCase` types already model the boundaries the archive engine
will use. `Infrastructure/Archive`, `Infrastructure/Extraction` and
`Infrastructure/Persistence` are deliberately absent: they arrive when those
features are implemented, rather than existing as empty placeholders.

Non-obvious decisions:

- **Dashboard view model lifetime.** `AppState` owns `DashboardViewModel` so
  imported archives survive navigation between sidebar destinations.
- **Dark-only appearance.** The design is built for a dark surface, so the app
  forces `darkAqua` in `AppDelegate` and `.preferredColorScheme(.dark)`.
- **Liquid Glass.** `GlassSurface` uses `glassEffect(_:in:)` on macOS 26+ and
  falls back to `.ultraThinMaterial` with a hairline border on macOS 15.
- **No singletons.** `AppLog` only wraps `os.Logger` instances.

## Project configuration

| Setting | Value |
|---|---|
| Product name | RARStudio |
| Display name | RAR Studio |
| Bundle identifier | `com.abelfuentes.rarstudio` |
| Minimum deployment | macOS 15.0 |
| Swift version | 6.0 language mode, Swift 6.4 toolchain |
| Application category | Utilities (`public.app-category.utilities`) |
| Sandbox | Enabled, `com.apple.security.files.user-selected.read-write` only |
| Signing | Ad-hoc, no Apple Developer account required |
| Persistence | None |

## Roadmap

1. Archive inspection with `lsar` and a tree explorer.
2. Single-archive extraction with `unar`, including password input.
3. Extraction queue with per-archive and global progress, cancellation.
4. Multipart handling, custom output names, batch extraction.
5. Extraction history with persistence and settings.
