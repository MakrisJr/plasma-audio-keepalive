#!/bin/sh
# SPDX-FileCopyrightText: 2026 MakrisJr
# SPDX-License-Identifier: GPL-3.0-only
#
# Builds dist/audio-keepalive-<version>.plasmoid (the widget only; the helper
# and service come from install.sh).
# A .plasmoid is a zip whose root holds metadata.json and contents/.

set -eu

cd "$(dirname "$0")"

version=$(sed -n 's/.*"Version": *"\([^"]*\)".*/\1/p' package/metadata.json)
out="dist/audio-keepalive-${version}.plasmoid"

mkdir -p dist
rm -f "$out"
(cd package && zip -qr -X "../$out" metadata.json contents)

echo "Built $out"
