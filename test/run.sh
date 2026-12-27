#!/bin/sh
# SPDX-License-Identifier: LGPL-3.0-or-later
# Copyright (C) 2026 Pranay Kiran
# Draws the test script with the module and looks at the DXF it gives.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
musacad=$(command -v "$1")
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
mkdir "$work/modules"
ln -s "$here" "$work/modules/mechanical"
cp "$here"/test/*.scr "$work"
export MUSACAD_MODULES="$work/modules" QT_QPA_PLATFORM=offscreen XDG_CONFIG_HOME="$work/config"
"$musacad" --script "$work/surface_texture.scr" > "$work/log"
has() { tr -d '\r' < "$work/result.dxf" | grep -qF -- "$1" || { echo "missing: $1"; exit 1; }; }
has "SURFTEXTURE_MRRO"
has "SURFTEXTURE_NMR"
has "SURFTEXTURE_ANY"
has "Ra  0.8"
has "ground"
grep -q "upside down" "$work/log" || { echo "a symbol that reads upside down was let through"; exit 1; }
echo ok
