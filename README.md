# TimeBar

A SwiftUI menu bar control for Timewarrior. Build on a Mac with Swift command line tools and Homebrew Timewarrior installed.

```sh
./build.sh
open .build/TimeBar.app
```

Click the timer in the menu bar. Enter an optional name and press Return or Start. The field remembers its last value across launches. Clear it to start without a tag. Continue resumes the last interval with its tags. The power button quits TimeBar and leaves any running interval active. Changes from Terminal appear within about five seconds.

TimeBar looks for timew in /opt/homebrew/bin and /usr/local/bin. It uses the database configured for its launch environment.

Run the integration test against a disposable database after building.

```sh
swiftc -module-cache-path .build/modules Sources/Timewarrior.swift Tests/Integration.swift -o .build/test
.build/test
```
