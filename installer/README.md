# The Glyde app (installer)

One small app for Mac and Windows that installs the Glyde parts.

Every part is packed inside the app, so it downloads nothing. The same source builds two editions:

- **Free edition** (the default, and the one on GitHub): packs only the lock screen, which installs straight away. For the paid parts (desktop wallpaper, screen saver, widgets), **Buy** opens the Gumroad page.
- **Full edition**: the download buyers and testers get from Gumroad. It also packs the paid parts. **I have a licence key** asks for the key from the Gumroad receipt and checks it with Gumroad. A key for the part itself or for the Glyde set unlocks it, then **Install** unpacks the part and puts it in place. The full edition and the paid zips are never put on GitHub.

| | Mac (macOS 13 or later) | Windows 10 or 11 |
|---|---|---|
| Source | `macos/GlydeInstaller.swift` | `windows/GlydeInstaller.cs` |
| Free build | `bash macos/build.sh` | `windows\build.bat` |
| Full build | `EDITION=full PAID_PARTS=<folder> bash macos/build.sh` | `set EDITION=full`, `set PAID_PARTS=<folder>`, then `windows\build.bat` |
| Output | `Glyde-Installer-Mac.dmg`, or `Glyde-Installer-Mac-Full.dmg` (open it and drag Glyde Installer to Applications) | `GlydeInstaller.exe`, or `GlydeInstaller-Full.exe` |

`PAID_PARTS` is a private folder with the paid zips: on a Mac `Glyde-Mac.zip`, `Glyde-Clock-Mac.zip` and `Glyde-Widgets-Mac.zip`; on Windows `Glyde-Clock-Windows.zip` and `Glyde-Widgets-Windows.zip`.

Where parts go:

- Mac: lock screen → `Pictures/Glyde Lock Screen`; screen saver → opened so macOS installs it; wallpaper → `/Applications/Glyde.app`; widgets → `/Applications/Glyde Widgets.app`.
- Windows: lock screen → `Pictures\Glyde Lock Screen` (and it offers today's date every morning); screen saver → `%LOCALAPPDATA%\Glyde\screensaver`, then Screen saver settings opens with it chosen; widgets → `%LOCALAPPDATA%\Glyde\widgets`, then they start. The desktop wallpaper is Mac only.

## Before launch

- Turn on **Generate a unique license key per sale** for each Gumroad product (Product › Content or Settings). Without it, Gumroad won't send keys and the check fails.
- The licence check is a lock inside the full app. Anyone who has the full app could unpack it and skip the check, so share it only through Gumroad and with testers you trust.

## What's been checked (Dec 27)

- Windows: both editions built with Mono's C# compiler and run on a virtual screen. The parts packed inside unpack and install; the tester code unlocks the full edition. Gumroad itself couldn't be reached from here.
- Mac: Swift syntax checked only. Not built or run on a real Mac.

---

Glyde. Designed and made by Arham Shah. © 2026 Arham Shah.
