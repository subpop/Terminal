# Terminal

A native macOS terminal emulator built with SwiftUI and [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm).

![Terminal](./docs/Terminal.png)

## Features

- Multiple panes with split, maximize, and native tab support.
- SwiftTerm-powered emulation with Metal rendering, including ligatures, 24-bit color, sixel, iTerm2, and Kitty graphics.
- Per-pane working directory and process tracking for title, subtitle, and close-confirmation; new splits and tabs inherit the current directory.
- Clickable hyperlinks (OSC 8, `Cmd`-hover/`Cmd`-click, toggle in Terminal settings) with implicit URL fallback.
- Semantic prompts (OSC 133) — **Previous Prompt** (`Opt+Cmd+Up`), **Next Prompt** (`Opt+Cmd+Down`), and **Clear to Start** (`Ctrl+Cmd+K`) backed by SwiftTerm's scroll-to-prompt.
- Shell integration — `TERM_PROGRAM`, `COLORTERM`, and `TERMINAL_SHELL_INTEGRATION` environment for new sessions plus bundled `zsh`/`bash` OSC 7/133 scripts.
- Bidirectional text, Kitty keyboard protocol, and mouse-reporting support via SwiftTerm.
- Appearance controls — system/light/dark, foreground/background tints, font chooser, and cursor style.
- Window and tab title customization, default geometry, and shell configuration.
- Find interface backed by SwiftTerm's search engine.
- Auto-updates via [Sparkle](https://sparkle-project.org/).

## Requirements

- macOS 26.0 (Tahoe) or later
- Xcode 26.0 or later with Swift 6.0

## Building

Open the project in Xcode:

```sh
open Terminal.xcodeproj
```

Select the **Terminal** scheme and run ( <kbd>Cmd+R</kbd> ). Dependencies resolve via Swift Package Manager on first build:

- [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) — terminal emulation (1.99.x)
- [Sparkle](https://github.com/sparkle-project/Sparkle) — app updates (2.10.x)

### Secrets

The project uses a base configuration file for local secrets, matching the pattern in [`Sift`](../Sift):

```sh
cp Secrets.xcconfig.example Secrets.xcconfig
# Edit DEVELOPMENT_TEAM with your Apple Developer Team ID
```

`Secrets.xcconfig` is gitignored. CI can create an empty one (`touch Secrets.xcconfig`) and pass `CODE_SIGNING_ALLOWED=NO` for unsigned builds, as in the Quack `ci.yml` workflow.

`DEVELOPMENT_TEAM` is read from `Secrets.xcconfig` via `Terminal.xcodeproj/project.xcproj` configurations:

```json
"configurations": [
  { "name": "Debug", "file": "Secrets.xcconfig" },
  { "name": "Release", "file": "Secrets.xcconfig" }
]
```

## Running Tests

From Xcode: <kbd>Cmd+U</kbd>

From the command line:

```sh
xcodebuild test -project Terminal.xcodeproj -scheme Terminal
```

## Performance

PTY read throughput measured with [vtebench](https://github.com/alacritty/vtebench) (`cargo run --release -- --dat results.dat`, 10s per benchmark, default 1 MiB sample). Values are median time per sample in milliseconds — lower is better.

| Benchmark | Terminal | Apple Terminal | Ghostty | Alacritty | Hyper | iTerm2 | kitty | Tabby |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| dense_cells | 5.0 ms | 27.0 ms | 6.0 ms | 5.0 ms | 18.0 ms | 170.0 ms | 8.0 ms | 65.0 ms |
| medium_cells | 5.0 ms | 48.0 ms | 4.0 ms | 7.0 ms | 23.0 ms | 436.0 ms | 8.0 ms | 77.0 ms |
| scrolling | 11.0 ms | 211.0 ms | 17.0 ms | 14.0 ms | 29.0 ms | 29.0 ms | 46.0 ms | 113.0 ms |
| scrolling_bottom_region | 13.0 ms | 177.0 ms | 14.0 ms | 10.0 ms | 27.0 ms | 756.0 ms | 25.0 ms | 112.5 ms |
| scrolling_bottom_small_region | 13.0 ms | 175.0 ms | 14.0 ms | 9.0 ms | 27.0 ms | 747.5 ms | 25.0 ms | 114.0 ms |
| scrolling_fullscreen | 13.0 ms | 217.0 ms | 21.0 ms | 19.0 ms | 34.0 ms | 51.0 ms | 103.0 ms | 152.0 ms |
| scrolling_top_region | 14.0 ms | 16383.0 ms | 14.0 ms | 27.0 ms | 26.0 ms | 3821.0 ms | 24.5 ms | 112.0 ms |
| scrolling_top_small_region | 13.0 ms | 175.0 ms | 14.0 ms | 10.0 ms | 27.0 ms | 753.0 ms | 25.0 ms | 114.0 ms |
| sync_medium_cells | 5.0 ms | 53.0 ms | 5.0 ms | 10.0 ms | 18.0 ms | 407.0 ms | 11.0 ms | 81.0 ms |
| unicode | 3.0 ms | 36.0 ms | 2.0 ms | 6.0 ms | 20.0 ms | 142.0 ms | 6.0 ms | 79.0 ms |

Collected medians use the available numeric samples (underscores are missing results); sample counts range from 1 to 2425. Apple Terminal's `scrolling_top_region` result (16383.0 ms) is based on a single sample and is not a reliable estimate. vtebench stresses only PTY read speed and does not measure frame rate or input latency — see its [disclaimer](https://github.com/alacritty/vtebench#disclaimer).

## License

Licensed under the Apache License, Version 2.0.
