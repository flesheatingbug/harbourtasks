#!/bin/sh
# Install or upgrade Harbour Tasks from this folder, then reload Plasma.
set -e
cd "$(dirname "$0")"
if kpackagetool6 -t Plasma/Applet -s org.flesheatingbug.harbourtasks >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -u package
else
    kpackagetool6 -t Plasma/Applet -i package
fi
rm -rf "$HOME/.cache/plasmashell/qmlcache"
systemctl --user restart plasma-plasmashell
echo "Done. Right-click your task manager → Show Alternatives → Harbour Tasks."
