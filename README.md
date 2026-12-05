# Harbour Tasks

🌐 **Website:** https://flesheatingbug.github.io/harbourtasks/

An icons-only task manager widget for **KDE Plasma 6**, made for the Harbour theme on CachyOS.
Running apps have **no grey box behind them**. You only get a soft highlight on hover and a faint tint on the active app, and both can be adjusted or turned off.

| Appearance | Behavior |
|---|---|
| ![Appearance settings](docs/settings-appearance.png) | ![Behavior settings](docs/settings-behavior.png) |

## Install

Download **[harbourtasks.plasmoid](https://github.com/flesheatingbug/harbourtasks/raw/main/releases/harbourtasks.plasmoid)** (always the latest version) or grab it from [Releases](https://github.com/flesheatingbug/harbourtasks/releases), then:

```sh
kpackagetool6 -t Plasma/Applet -i harbourtasks.plasmoid      # first install
kpackagetool6 -t Plasma/Applet -u harbourtasks.plasmoid      # upgrade an existing install
rm -rf ~/.cache/plasmashell/qmlcache && systemctl --user restart plasma-plasmashell
```

Then right-click your current task manager → **Show Alternatives** → **Harbour Tasks**.
Pinned apps don't carry over from KDE's task manager: drag them in from the start menu, or right-click a running app → **Pin to Task Manager**.

From source: `git clone` this repo and run `sh install.sh`.

## Features

- Transparent task backgrounds, with an optional hover highlight and a tint for the active app and other open apps (strength and corner radius adjustable)
- Optional indicator: pill, full-width line or dot, at the top or bottom, in your accent colour or a custom one (off by default)
- Pulses orange when an app needs attention; bounces while an app is starting
- Grouping by program: click to cycle through its windows, or show a list of them
- Drag to reorder, scroll to switch windows, middle-click for a new window, Shift+click for a new instance
- Right-click menu: Open New Window, Pin/Unpin, Minimize, Maximize, Close
- Filters: current screen, desktop, activity, minimized only
- Works on horizontal and vertical panels

## Updates

Harbour Tasks updates itself. Every 6 hours it checks [`releases/latest.json`](releases/latest.json) in this repo, and if there's a newer version it downloads `releases/harbourtasks.plasmoid` and installs it.

- The new version loads the next time Plasma starts, so your panel never restarts by itself.
- To use it straight away, right-click any task → **Restart Plasma to use version x.y.z**.
- **Configure Harbour Tasks → Updates** shows your version, has **Check now**, and lets you turn automatic checking and installing off.

## Publishing a new version

```sh
sh make-release.sh 1.2.0
```

This bumps the version in `package/metadata.json`, builds `releases/harbourtasks.plasmoid`, updates `releases/latest.json`, commits and pushes.
Installed widgets pick it up from there, and the **Release** GitHub Action publishes a matching `v1.2.0` release with the `.plasmoid` attached.

## Layout

```
package/                 The widget (metadata.json, contents/ui, contents/config, contents/code/update.sh)
releases/                Latest build + latest.json read by the updater
.github/workflows/       Release action
make-release.sh          Bump, build and push a new version
install.sh               Install/upgrade from source
```

## Uninstall

```sh
kpackagetool6 -t Plasma/Applet -r org.flesheatingbug.harbourtasks
```

Licence: GPL-2.0-or-later
