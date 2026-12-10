#!/bin/sh
# SPDX-FileCopyrightText: 2026 MakrisJr
# SPDX-License-Identifier: GPL-3.0-only
#
# Installs (or upgrades) Audio Keep-Alive for the current user from this
# checkout: the helper, its systemd user service and the widget.
# Plasma caches widget code, so after an upgrade restart Plasma to see changes:
#   systemctl --user restart plasma-plasmashell

set -eu

cd "$(dirname "$0")"

missing=""
for tool in python3 ffmpeg pw-cat pactl systemctl kpackagetool6; do
    command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
done
if [ -n "$missing" ]; then
    echo "Missing:$missing" >&2
    echo "Install them first (ffmpeg, pipewire, libpulse/pipewire-pulse, plasma)." >&2
    exit 1
fi

bin_dir="$HOME/.local/bin"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"

# Before 1.0 there was one service per output (audio-keepalive@<output>);
# it now follows the default output with a single service. Remove the old ones.
if [ -e "$unit_dir/audio-keepalive@.service" ]; then
    for link in "$unit_dir"/*.wants/audio-keepalive@*.service; do
        [ -e "$link" ] || [ -L "$link" ] || continue
        systemctl --user disable --now "$(basename "$link")" || true
    done
    rm -f "$unit_dir/audio-keepalive@.service"
fi

install -Dm755 bin/audio-keepalive "$bin_dir/audio-keepalive"
install -Dm644 systemd/audio-keepalive.service "$unit_dir/audio-keepalive.service"
systemctl --user daemon-reload
# A running service picks up a new helper on restart.
systemctl --user try-restart audio-keepalive.service || true

if kpackagetool6 -t Plasma/Applet -s io.github.makrisjr.audiokeepalive >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -u package
else
    kpackagetool6 -t Plasma/Applet -i package
fi

echo
echo "Installed. Add \"Audio Keep-Alive\" to your panel or enable it in"
echo "System Tray Settings > Entries, or from a terminal:"
echo "  audio-keepalive enable"
echo "  audio-keepalive status"
