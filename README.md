# TimeBar

TimeBar is a macOS menu bar app for starting, stopping, and resuming Timewarrior timers. Timewarrior stores the intervals, so you can switch between TimeBar and the `timew` CLI.

## Prerequisites

Build on a Mac with Xcode Command Line Tools installed. If you need the tools, run `xcode-select --install` and finish the installer before building.

The app and integration test also need Timewarrior. If you use Homebrew, install it with `brew install timewarrior`. TimeBar checks `/opt/homebrew/bin/timew` first, then `/usr/local/bin/timew`. It uses the database configured for its launch environment.

## Build, install, and launch

For a first install or an update, run the entire block from the repository root. If TimeBar is running, quit it first using the power button in its menu. Quitting leaves any active Timewarrior interval running.

```sh
(
  set -e
  ./build.sh
  swiftc -module-cache-path .build/modules Sources/Timewarrior.swift Tests/Integration.swift -o .build/test
  .build/test
  cp -R .build/TimeBar.app /Applications/
  codesign --verify --strict /Applications/TimeBar.app
  open /Applications/TimeBar.app
)
```

The commands stop on the first failure. If macOS denies the copy, use an account with permission to write to `/Applications`.

**Verify the installation.** Open TimeBar from the macOS menu bar. It has no Dock icon. Run `timew get dom.active` in Terminal. For `0`, the menu should show **Start tracking**. For `1`, confirm the elapsed time advances and the menu offers **Stop tracking**. Leave the current interval unchanged. The integration test uses a separate database.

### Build without installing

Run `./build.sh` to compile the Swift sources, bundle the clock icon, generate `Info.plist`, and sign the app locally. Use `open .build/TimeBar.app` to preview it. No Xcode project is required.

## Track time

- **Start tracking** — Enter a name and press Return or click Start. TimeBar saves the name as a single Timewarrior tag. The field remembers its last value across launches. Clear it to start without a tag.
- **Stop tracking** — End the active interval.
- **Continue last interval** — Resume the previous interval with its original tags. Editing the name field only affects Start.

## Project structure

| Path | Responsibility |
| --- | --- |
| `Sources/TimeBar.swift` | Defines the SwiftUI menu bar interface and the `Tracker` class. Stores the name field in `@AppStorage` and coordinates commands, refreshes, and error messages. |
| `Sources/Timewarrior.swift` | Defines the `Timewarrior` actor that runs CLI commands, the `Interval` model that decodes exported JSON and formats elapsed time, and `CLIError`. |
| `Tests/Integration.swift` | Exercises the CLI integration against a temporary Timewarrior database. |
| `Resources/TimeBar.icns` | Clock icon bundled with the app. |
| `build.sh` | Compiles and signs `.build/TimeBar.app`. |

### How the timer stays in sync

`Tracker` checks Timewarrior when the menu opens, after an action, and every five seconds. The CLI adapter runs `timew get dom.active` and, when tracking is active, reads the latest interval with `timew export @1`. The display calculates elapsed time locally from the interval's start time every second.

## Run the integration test

After building, run these commands from the repository root.

```sh
swiftc -module-cache-path .build/modules Sources/Timewarrior.swift Tests/Integration.swift -o .build/test
.build/test
```

The test sets `TIMEWARRIORDB` to a temporary directory so it leaves your tracking history untouched. It checks named and unnamed starts, duplicate start prevention, elapsed time formatting, stopping, and resuming with the original tag. A successful run prints `Timewarrior integration passed`. The test does not launch the SwiftUI interface.
