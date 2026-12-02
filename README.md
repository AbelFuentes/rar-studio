# RAR Studio

A native macOS application for inspecting, organizing and extracting RAR archives.

RAR Studio is built with SwiftUI and Swift 6 concurrency, following an MVVM
architecture with Clean Architecture boundaries. Archive inspection runs the
`lsar` tool from The Unarchiver's command-line utilities; the Archive Explorer
displays the real contents of imported archives without extracting them.
Extraction itself (via `unar`) belongs to a later milestone.

## Technology stack

| Component | Technology |
|---|---|
| Language | Swift 6 (Swift 6 language mode, strict concurrency) |
| UI | SwiftUI (AppKit only where SwiftUI has no equivalent: `NSOpenPanel`, app delegate) |
| Platform | macOS 15.0 or later |
| Architecture | MVVM + Clean Architecture boundaries |
| Concurrency | Swift Concurrency (`async`/`await`, `@Observable`, actors) |
| Process execution | `Foundation.Process` with explicit executable URLs and argument arrays |
| Testing | Swift Testing (unit), XCTest (UI) |
| Project | Xcode project, no third-party dependencies |

## Requirements

- macOS 15.0 or later (developed on macOS 27.2).
- Xcode 27.2 or later (Swift 6.4 toolchain).
- Apple Silicon or Intel Mac.
- The Unarchiver command-line tools, which provide `lsar`:

  ```bash
  brew install unar
  ```

  RAR Studio never installs software itself. If `lsar` is missing, the Archive
  Explorer shows an error explaining how to install it.

The app is signed ad-hoc ("Sign to Run Locally"); no signing team is required.

## Open, build and run

```bash
open RARStudio.xcodeproj

# Build
xcodebuild -project RARStudio.xcodeproj -scheme RARStudio -configuration Debug \
  -destination 'platform=macOS' build

# Tests (Swift Testing unit tests + XCUITest UI tests)
xcodebuild test -project RARStudio.xcodeproj -scheme RARStudio \
  -destination 'platform=macOS'

# Run the built app
open ~/Library/Developer/Xcode/DerivedData/RARStudio-*/Build/Products/Debug/RARStudio.app
```

## Archive inspection

Imported archives are inspected automatically, two at a time, on a background
queue. Nothing is extracted, no temporary copies are made and archives are
never modified.

**Executable discovery.** `LSARExecutableLocator` checks the Homebrew prefixes
for Apple Silicon and Intel (`/opt/homebrew/bin`, `/usr/local/bin`), MacPorts
(`/opt/local/bin`) and the system paths, then every directory on `PATH`. The path
is never hard-coded to a single location.

**Invocation.** `LSARArchiveInspector` runs `lsar` with an explicit executable
URL and an argument array:

```
lsar -json [-password <password>] <archive path>
```

No shell, no string concatenation. Standard output and standard error are
drained concurrently to avoid pipe deadlocks; the process is terminated with
`SIGTERM` on cancellation. JSON is decoded off the main actor.

**JSON schema (lsar 1.10.7, verified against real output).**

```jsonc
{
  "lsarFormatVersion": 2,
  "lsarFormatName": "RAR",
  "lsarContents": [
    {
      "XADFileName": "Documents/readme.txt",
      "XADFileSize": 1240,
      "XADCompressedSize": 620,
      "XADIsDirectory": false,
      "XADIsLink": false,
      "XADIsEncrypted": false,
      "XADIsCorrupted": false,
      "XADIndex": 3,
      "XADLastModificationDate": "2011-06-26 21:53:46 +0000"
    }
  ],
  "lsarProperties": {
    "XADVolumes": ["archive.part1.rar", "archive.part2.rar"],
    "XADArchiveName": "archive.part1.rar",
    "XADIsEncrypted": false,
    "XADIsSolid": false,
    "XADIsCorrupted": false
  }
}
```

Errors surface as a non-zero exit code plus either `"lsarError": <n>` in the
JSON or a human-readable message on stderr. Only `lsarFormatName == "RAR"` is
accepted; other formats are reported as unsupported. Malformed or unexpected
JSON becomes `.invalidOutput` rather than a crash.

**Multipart archives.** `ArchiveVolumeResolver` recognises `part1`/`part01`/
`part001` naming, the legacy `.rar` + `.r00`, `.r01`, … set, `.001` sets (only
when the first file carries a real RAR signature) and treats `.rev` files as
recovery volumes, never as inspectable archives. Only the first volume is
inspected; the resulting item reports its volumes and lists missing ones instead
of showing a truncated tree. Unrelated files are never grouped together.

**Passwords.** Header-encrypted archives fail with "This archive requires a
password". The Explorer shows a sheet with a `SecureField`, retries the
inspection with the entered value, and clears it from memory afterwards.
Passwords are never logged, persisted or displayed again.

> **Security limitation.** `lsar` 1.10 supports only `-password <value>`; there
> is no environment variable, stdin or keychain input. While an inspection runs,
> the password is therefore visible to the same user in the process argument
> list (e.g. `ps`). RAR Studio documents this rather than claiming secure
> handling, and never writes the value anywhere.

## Archive Explorer

The Explorer uses the existing glassmorphism design system and has three
regions:

- **Archives** – imported archives with size, entry count, inspection status,
  multipart badge and error marker. Selecting one switches the tree.
- **Contents** – the hierarchy, with disclosure chevrons, indentation, type
  icons, sizes and selection. Folders implied by file paths are synthesised;
  rows are flattened from the tree only when expansion or search changes.
- **Details** – full path, type, uncompressed and compressed size, modification
  date, encryption state and the owning archive, with placeholders when `lsar`
  reports no value.

The toolbar provides refresh, expand all, collapse all and search. Search filters
rows while keeping their ancestors visible, so the hierarchy is never corrupted.
Loading, empty, unsupported and error states are all represented, and the error
state offers a retry where retrying can help.

## Current implementation status

Implemented:

- Native SwiftUI window, persistent sidebar, dark glassmorphism design system.
- Dashboard with drag-and-drop and `NSOpenPanel` import, session statistics and
  the imported archive list; security-scoped access is held for the duration of
  each inspection.
- `lsar` discovery, process execution, JSON parsing, cancellation and typed
  errors (`ArchiveInspectionError`).
- Multipart volume resolution with missing-volume reporting.
- Password prompt, retry and clearing.
- Functional Archive Explorer (selector, tree, details, toolbar, search).
- 64 unit tests and 7 UI tests.

Not implemented yet:

- Extraction (`unar`), destinations, overwrite policies, progress and queue.
- Archive creation, previews, persistence and history.
- Settings (still a read-only placeholder).

## Architecture

```
RARStudio/
├── App/                 Entry point, scene state, session library, composition root
│   ├── AppState.swift           Owns dashboard, explorer and archive library
│   ├── ArchiveLibrary.swift    Session store: items, inspections, tasks
│   ├── InspectionGate.swift    Actor limiting concurrent lsar processes (2)
│   └── AppDependencies.swift   Composition root (live or stub inspector)
├── Presentation/        SwiftUI screens and view models (no business logic)
│   ├── Dashboard/              Import surfaces, statistics, session list
│   └── Explorer/               Explorer view model, tree rows, panels, sheets
├── Domain/              Entities, ports and pure logic
│   ├── Models/                 Archive, ArchiveEntry, ArchiveInspection,
│   │                           ArchiveInspectionStatus, ArchiveVolume, tree
│   ├── Protocols/              ArchiveInspecting
│   └── UseCases/               ImportArchivesUseCase
├── Infrastructure/      Adapters
│   ├── Archive/                LSARExecutableLocator, LSARArchiveInspector,
│   │                           LSAROutputParser, LSARListing
│   ├── Process/                ProcessRunning, FoundationProcessRunner
│   └── FileSystem/             Volume resolution, RAR signature probe, security scope
├── Shared/              Design system, extensions, logging
└── Resources/           Asset catalog
```

Layers point inward: presentation depends on domain ports and use cases, never
on concrete infrastructure. `AppDependencies` is the single composition root, so
tests inject stubs and never touch Homebrew or real archives.

Non-obvious decisions:

- **Inspection ownership.** `ArchiveLibrary` (`@MainActor @Observable`) owns the
  imported items and their tasks, so inspection continues while the user
  navigates away. Views observe it; no `Process` object ever reaches SwiftUI.
- **Bounded concurrency.** `InspectionGate` is an actor semaphore allowing two
  simultaneous `lsar` processes; imports beyond that queue instead of spawning an
  unbounded number of processes.
- **Stable identity.** Entries use `"<XADIndex>|<path>"` identifiers, which keeps
  SwiftUI diffing stable and lets selection survive refreshes.
- **Tree built once.** `ArchiveInspection` builds the hierarchy a single time;
  views only flatten it for the current expansion and search state.
- **Dark-only appearance.** The design targets a dark surface, so the app forces
  `darkAqua` and `.preferredColorScheme(.dark)`.
- **Liquid Glass.** `GlassSurface` uses `glassEffect(_:in:)` on macOS 26+ and
  falls back to `.ultraThinMaterial` with a hairline border on macOS 15.

## Project configuration

| Setting | Value |
|---|---|
| Product name | RARStudio |
| Display name | RAR Studio |
| Bundle identifier | `com.abelfuentes.rarstudio` |
| Minimum deployment | macOS 15.0 |
| Swift version | 6.0 language mode, Swift 6.4 toolchain |
| Application category | Utilities (`public.app-category.utilities`) |
| App Sandbox | Disabled (see below) |
| Hardened runtime | Enabled |
| Signing | Ad-hoc, no Apple Developer account required |
| Persistence | None (session only) |

**Why the sandbox is disabled.** Inspecting an archive requires executing the
user's `lsar`, which lives outside the app bundle. A sandboxed app cannot read or
execute such a binary: Apple requires the `com.apple.security.files.user-selected.executable`
grant plus an explicit user selection for that, and Homebrew's tool also loads
libraries from its Cellar, which the sandbox blocks. Enabling the sandbox
therefore makes every inspection fail with "lsar not found" even when `lsar` is
installed. The trade-off is deliberate: the app still reads only archives the
user selects through `NSOpenPanel` or drag & drop, still holds security-scoped
access while inspecting, and never writes to archives. A future release can add
a "locate lsar…" flow with a security-scoped bookmark for sandboxed distribution.

## Roadmap

1. ~~Archive inspection with `lsar` and a tree explorer.~~ (this release)
2. Single-archive extraction with `unar`, including password input.
3. Extraction queue with per-archive and global progress, cancellation.
4. Multipart extraction, custom output names, batch extraction.
5. Extraction history with persistence and settings.
