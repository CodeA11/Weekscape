# The Weekscape app (installer)

One small app for Mac and Windows that installs the Weekscape parts.

- The free lock screen installs straight away.
- For the paid parts (desktop wallpaper, screen saver, widgets), **Buy** opens the Gumroad page. After buying, **I have a licence key** asks for the key from the Gumroad receipt and checks it with Gumroad. A key for the part itself or for the Weekscape set unlocks it.
- Once unlocked, **Install** downloads the part from this repo's latest release and puts it in place.

| | Mac (macOS 13 or later) | Windows 10 or 11 |
|---|---|---|
| Source | `macos/WeekscapeInstaller.swift` | `windows/WeekscapeInstaller.cs` |
| Build | `RELEASE_BASE=... bash macos/build.sh` | `set RELEASE_BASE=...` then `windows\build.bat` |
| Output | `Weekscape Installer.app`, `Weekscape-Installer-Mac.zip` | `WeekscapeInstaller.exe` |

`RELEASE_BASE` is where the app downloads parts from: `https://github.com/CodeA11/weekscape/releases/latest/download`. The `Release` workflow sets it.

Where parts go:

- Mac: lock screen → `Pictures/Weekscape Lock Screen`; screen saver → opened so macOS installs it; wallpaper → `/Applications/Weekscape.app`; widgets → `/Applications/Weekscape Widgets.app`.
- Windows: lock screen → `Pictures\Weekscape Lock Screen` (and it offers today's date every morning); screen saver → `%LOCALAPPDATA%\Weekscape\screensaver`, then Screen saver settings opens with it chosen; widgets → `%LOCALAPPDATA%\Weekscape\widgets`, then they start. The desktop wallpaper is Mac only.

## Before launch

- Turn on **Generate a unique license key per sale** for each Gumroad product (Product › Content or Settings). Without it, Gumroad won't send keys and the check fails.
- The licence check is a lock inside the app. The paid zips sit in this public repo's releases so the app can download them, which means someone who finds a file's address can skip the app. A server that hands out files only after a key check would close that gap.

## What's been checked (Dec 27)

- Windows: built with Mono's C# compiler and run on a virtual screen; the licence answer check was tested with Gumroad-style answers. Gumroad itself and the downloads couldn't be reached from here.
- Mac: Swift syntax checked only. Not built or run on a real Mac.

---

Weekscape. Designed and made by Arham Shah. © 2026 Arham Shah.
