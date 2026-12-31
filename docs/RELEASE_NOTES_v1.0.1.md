# Waraq v1.0.1

A small fix release.

## What changed

- **Check now works.** In 1.0.0 the button in Settings > General did nothing and always said Waraq was up to date. It now asks GitHub for the latest release and tells you if there is a newer one. If there is, View release opens the download page in your browser. Waraq does not download or install anything by itself.
- **The disk image window is the right way up.** The background picture in the 1.0.0 DMG was upside down.

If you have 1.0.0, download this version by hand. The old Check now button cannot tell you about it.

## Install

Both ways install to `/Applications/Waraq.app`. Quit Waraq first if it is running. Your wallpapers and settings stay as they are.

- **DMG:** open `Waraq-1.0.1.dmg` and drag Waraq to Applications.
- **PKG:** open `Waraq-1.0.1.pkg` and follow the steps.

Both are signed and notarized. macOS 14 Sonoma or later, on Apple Silicon or Intel.

## Privacy

Check now sends one request to GitHub, only when you click it. It carries no token, cookies or app details. Everything else is unchanged: no telemetry, no analytics.

## Known limitations

- The Update channel setting does nothing yet. Check now always looks at the latest stable release.
- The Launch at login switch in Settings > General does nothing yet. The one in the setup wizard works: open About, then Run Setup Again.

## Reporting bugs

https://github.com/bahamut42/waraq/issues
