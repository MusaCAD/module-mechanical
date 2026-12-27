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

"$musacad" --script "$work/parts.scr" > "$work/log"
cp "$work/parts.dxf" "$work/result.dxf"
for text in "BALLOON_3.5_160" "PARTSLIST_UP_3.5_4_" "Hexagon screw M8 x 25" "ISO 7089" "MATERIAL_4"; do has "$text"; done
grep -q "Item 2 has 2 balloons, quantity 6 in all" "$work/log" || { echo "the quantities were not added"; exit 1; }
grep -q "up to date: 4 items" "$work/log" || { echo "the list was not brought up to date"; exit 1; }
# The drawing alone is enough: read back from DXF, the list is found and drawn the same.
"$musacad" --script "$work/again.scr" "$work/parts.dxf" > "$work/log"
grep -q "up to date: 4 items" "$work/log" || { echo "the DXF file lost the list or the balloons"; exit 1; }
lists() { tr -d '\r' < "$1" | grep -A1 '^  *2$' | grep -c '^PARTSLIST_UP_3.5_4_'; }
[ "$(lists "$work/parts.dxf")" = "$(lists "$work/again.dxf")" ] || { echo "the list is there twice"; exit 1; }
echo ok
