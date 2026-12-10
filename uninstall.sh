#!/bin/sh
# SPDX-FileCopyrightText: 2026 MakrisJr
# SPDX-License-Identifier: GPL-3.0-only
#
# Stops and removes everything install.sh put in place. Your saved level in
# ~/.config/audio-keepalive.json is kept; delete that file too for a clean slate.

set -eu

unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"

systemctl --user disable --now audio-keepalive.service 2>/dev/null || true

rm -f "$unit_dir/audio-keepalive.service" "$HOME/.local/bin/audio-keepalive"
systemctl --user daemon-reload

if command -v kpackagetool6 >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -r io.github.makrisjr.audiokeepalive 2>/dev/null || true
    echo "Uninstalled. Restart Plasma to drop the widget from memory:"
    echo "  systemctl --user restart plasma-plasmashell"
else
    echo "Uninstalled."
fi
