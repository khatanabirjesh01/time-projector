# Time Projector

A native, local-first macOS time visualizer. It is deliberately small: SwiftUI, no web view, no account, no network calls, and refreshes only as often as the selected display requires.

## What is built

- Goal timers with exact deadlines or duration-based targets
- Per-goal **passed** and **remaining** directions
- Minute, hour, day, week, and automatic visual granularity
- Dot field, progress line, dial, horizon, and time-block visual layouts
- Today, week, and year time views
- Native menu-bar view and a responsive main dashboard
- Local persistence in `UserDefaults`
- Widget extension source, ready to add to an Xcode Widget Extension target

## Run

Open this folder in Xcode and run the `TimeProjector` scheme, or run:

```sh
swift run
```

## Build an app and DMG without Xcode

`build-dmg.sh` compiles the lightweight AppKit edition using the Apple Command Line Tools, then creates `dist/Time-Projector.dmg`. It does not need Xcode or an Apple Developer account for a personal-use build. The resulting app is unsigned, so macOS may require Control-click → Open the first time.

## Widget target

The app code is a Swift package so it can run without an Xcode project file. To enable macOS widgets, open the package in Xcode, add a **Widget Extension** target, then add `WidgetExtension/TimeProjectorWidget.swift`, `Sources/TimeProjector/Models.swift`, `Sources/TimeProjector/Visuals.swift`, and `Sources/TimeProjector/SharedConfig.swift` to that target. Enable an App Group for both targets and replace the identifier in `SharedConfig.swift` with your own. The widget deliberately uses timeline refreshes at the chosen precision instead of a continuously running process.
