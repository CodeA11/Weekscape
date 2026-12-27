# Weekscape lock screen (free)

Lock screen pictures in the Weekscape waves and digits, designed and made by Arham Shah.

## The pictures

`images/` has 48 pictures: 12 screen sizes in Grey, Candy, Ocean and Sunset. File names say the colour, device and size, for example `weekscape-lockscreen-ocean-iphone-1179x2556.jpg`.

| Device | Sizes |
|---|---|
| Mac | 2560×1600, 2880×1864, 3024×1964, 3456×2234 |
| Windows | 1920×1080, 2560×1440, 3840×2160 |
| iPhone | 1170×2532, 1179×2556, 1290×2796 |
| iPad | 1640×2360, 2048×2732 |

- **iPhone or iPad:** open the picture in Photos, tap Share, then Use as Wallpaper.
- **Mac:** System Settings › Wallpaper › Add Photo. The Mac lock screen uses your desktop picture.
- **Windows:** Settings › Personalisation › Lock screen › Picture › Browse photos.

## Today's date

- `today.html` draws today's date in the Weekscape digits for iPhone, iPad, Mac or Windows. Open it in any browser, pick the device and colour, and save the picture. Nothing is uploaded.
- `set-windows-lockscreen.ps1` sets today's date as the Windows lock screen. Run it once with
  `powershell -ExecutionPolicy Bypass -File set-windows-lockscreen.ps1 -Colour Ocean`,
  or add `-Install` to update it every day at midnight and when you sign in. `-Uninstall` stops the daily update.

## Making the pictures again

`render_stills.py` draws all 48 (needs Python 3 with `resvg_py` and `Pillow`): `python3 render_stills.py images`.

## What's been checked (Dec 27)

- The pictures, `today.html` and the drawing part of the Windows script were rendered and looked at.
- The part of the Windows script that sets the lock screen uses the Windows lock screen API and hasn't been run on a real PC yet.

---

Weekscape. Designed and made by Arham Shah. © 2026 Arham Shah.
