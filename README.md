# Glyde

Your week, all over your screen.
Glyde is a set of four in one liquid glass style:

| Part | Platforms | Price |
|---|---|---|
| Desktop wallpaper: your iCloud week behind your windows | Mac | $4.99 |
| Screen saver: the floating digit clock | Mac, Windows | $2.99 |
| Widgets: clock, Up next, Today, This week | Mac, Windows | $2.99 |
| Lock screen: 48 pictures and today's date | Every device | Free, in this repo |
| All four | | $7.99 |

The paid parts are sold on Gumroad. This repo holds the Glyde app that installs everything, the free lock screen and the website.

## Folders

- `installer/` – the Glyde app for Mac and Windows: one download that installs the parts. See its README.
- `lockscreen/` – the free lock screen pictures and tools. See its README.
- `docs/` – the website. Turn on GitHub Pages for the `docs` folder to put it online.

## Setting up the website

Near the bottom of `docs/index.html`:

- `REPO` – this repo's address (set to https://github.com/CodeA11/glyde), so the download buttons work.
- `SPONSOR` – your GitHub Sponsors page, if you set one up.
- `GUMROAD` – the link to each Gumroad product (already filled in), so the Buy buttons work.

`.github/FUNDING.yml` adds a Sponsor button to the repo once GitHub Sponsors is set up.

## Releasing

Publish a release (for example v1.0.0). The `Release` workflow then attaches:

- `Glyde-Installer-Mac.dmg` and `Glyde-Installer-Windows.zip` – the Glyde app, which the site's main Download button points to.
- `Glyde-Lockscreen.zip` – the free lock screen.

The private `glyde-pro` repo's Build workflow attaches the paid parts to the same release (`Glyde-Clock-Mac.zip`, `Glyde-Clock-Windows.zip`, `Glyde-Widgets-Windows.zip`), once its `PUBLIC_REPO` and `PUBLIC_REPO_TOKEN` secrets are set. Add `Glyde-Mac.zip` (desktop wallpaper) and `Glyde-Widgets-Mac.zip` (signed Mac widgets) to the release by hand. Until a release exists, the site's download buttons lead to a "not found" page.

## Licence

The lock screen and website are MIT licensed. The wallpaper, screen saver and widgets are not part of this repo.

---

Glyde. Designed and made by Arham Shah. © 2026 Arham Shah.
