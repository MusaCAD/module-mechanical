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

# A block under the balloon gives the name, and its references the quantity: 3, then 4.
"$musacad" --script "$work/count.scr" > "$work/log"
cp "$work/count.dxf" "$work/result.dxf"
row() { # an attribute's tag and value: the value (1) comes before the tag (2)
    tr -d '\r' < "$work/result.dxf" | awk -v tag="$1" -v want="$2" '
        NR % 2 { code = $1; next } code == 1 { value = $0 } code == 2 && $0 == tag && value == want { found = 1 }
        END { exit !found }' || { echo "$1 is not $2"; exit 1; }
}
grep -q "Item 1 has 2 balloons, quantity 3 in all" "$work/log" || { echo "the blocks were not counted"; exit 1; }
grep -q "Item 1 has 2 balloons, quantity 4 in all" "$work/log" || { echo "the new block was not counted"; exit 1; }
row QTY_1 4
row QTY_2 2
row NAME_1 "BOLT"

"$musacad" --script "$work/weld.scr" > "$work/log"
cp "$work/weld.dxf" "$work/result.dxf"
for text in "WELD_A_R_3.5_Filletsl_-" "a5" "6x50(100)" "ARROW_WELD" "HalfY" "GMAW" "_S" "Spot" "Seam" "d5"; do has "$text"; done
"$musacad" --script "$work/fit.scr" > "$work/log"
cp "$work/fit.dxf" "$work/result.dxf"
grep -q "25 H7 +0.021 0, from 25.000 to 25.021" "$work/log" || { echo "the limits of 25 H7 are wrong"; exit 1; }
grep -q "Clearance +0.009 to +0.050" "$work/log" || { echo "the fit 40 H7/g6 is wrong"; exit 1; }
for text in "<> H7 (+0.021/0)" "FIT_" "FITSLIST_" "TOLERANCECHART_" "+0.025 / 0" "-0.009 / -0.025" "ISO 2768-mK" "GENERALTOLERANCE_"; do has "$text"; done
row CLASS_1 H7
row SIZE_1 25
row CLASS_3 g6
"$musacad" --script "$work/parts_std.scr" > "$work/log"
cp "$work/std.dxf" "$work/result.dxf"
for text in "PART_DIN471_34_Top_" "DIN 471 - 34 x 1.5" "%%c32.3 x 1.6 H13" "PART_ISO15_6204_Side_" "ISO 15 - 6204" "PART_ISO4014_M8x40_Side_" "PART_ISO4762_M10x30_Top_" "PART_ISO4032_M8_Side_" "PART_ISO7089_M8_Top_" "ISO 4762 - M10 x 30" "PART_ISO10642_M8x30_Side_" "PART_ISO10642_M8x30_Top_" "ISO 10642 - M8 x 30" "PART_ISO2338_6x30_Side_" "ISO 2338 - 6 m6 x 30" "PART_ISO8734_8x40_Side_" "PART_ISO8734_8x40_Top_" "ISO 8734 - 8 x 40" "PART_ISO4026_M8x20_Side_" "PART_ISO4027_M8x8_Side_" "PART_ISO4028_M8x20_Side_" "PART_ISO4029_M2.5x2.5_Side_" "PART_ISO4029_M8x20_Top_" "ISO 4029 - M8 x 20" "Set screw with dog point M8 x 20" "PART_ISO1234_4x40_Side_" "PART_ISO1234_4x40_Top_" "ISO 1234 - 4 x 40" "ISO 1207 - M6 x 30" "ISO 4035 - M10" "DIN 935 - M12" "DIN 127 - " "ISO 2339 - " "ISO 2341 - " "DIN 472 - 40 x 1.75" "ISO 3912 - " "ISO 15 - NU204" "ISO 15 - 7205" "ISO 104 - 51105" "ISO 3601 - "; do has "$text"; done
grep -q "ISO 10642 has M12 from 20 to 100 mm long" "$work/log" || { echo "a countersunk screw too short was let through"; exit 1; }
grep -q "ISO 8734 has 16 from 40 to 100 mm long" "$work/log" || { echo "a dowel pin too short was let through"; exit 1; }
grep -q "ISO 4028 has M6 from 8 to 30 mm long" "$work/log" || { echo "a set screw too short was let through"; exit 1; }
grep -q "ISO 1234 has 5 from 22 to 100 mm long" "$work/log" || { echo "a split pin too short was let through"; exit 1; }
grep -q "a shorter one is a HexScrew, ISO 4017" "$work/log" || { echo "a bolt too short for ISO 4014 was let through"; exit 1; }
row NAME_1 "Hexagon head bolt M8 x 40"
row STANDARD_1 "ISO 4014 - M8 x 40"
row QTY_1 1
"$musacad" --script "$work/holes.scr" > "$work/log"
cp "$work/holes.dxf" "$work/result.dxf"
for text in "HOLE_CLEARANCE_M8_TOP_" "HOLE_TAPPED_M6_SECTION_" "HOLE_COUNTERBORE_M8_SECTION_" "HOLECHART_" "counterbore %%c15 x 8.5 deep"; do has "$text"; done
grep -q "3 holes in the chart" "$work/log" || { echo "the hole chart did not find the holes"; exit 1; }
row TAG_1 A1
row X_2 60.00
row TAG_3 B1
row HOLE_3 "M6 - 6H, 9 deep, drill %%c5 x 13 deep"
"$musacad" --script "$work/keyway.scr" > "$work/log"
cp "$work/key.dxf" "$work/result.dxf"
for text in "KEYWAY_SHAFT_" "KEYWAY_HUB_" "PART_ISO773_12x8x50_" "12 N9, depth 5 +0.2" "12 JS9, depth 3.3 +0.2" "ISO 773 - A 12 x 8 x 50"; do has "$text"; done
grep -q "keys for shafts over 6 mm" "$work/log" || { echo "a shaft too thin for a key was let through"; exit 1; }
"$musacad" --script "$work/shaft.scr" > "$work/log"
cp "$work/shaft.dxf" "$work/result.dxf"
for text in "SHAFT_" "30x40, 40x60k, 50x10, 40x30, M30x35" "Steel C45"; do has "$text"; done
grep -q "5 steps, 175 mm long" "$work/log" || { echo "the shaft is not as long as its steps"; exit 1; }
for text in "30x40, 30-20x30, S16x20, H17x15, M16x1.5x25" "Spindle"; do has "$text"; done
grep -q "5 steps, 130 mm long" "$work/log" || { echo "a shaft with a taper, a square and a hexagon is not 130 mm long"; exit 1; }
grep -q '"2x" is not a step' "$work/log" || { echo "a step without a length was let through"; exit 1; }
for text in "30x40r, 50x60, 40x50, 30x45r, M24x30" "12x100, M16x40" "Hollow shaft"; do has "$text"; done
grep -q "The bore of 35 leaves no wall in the shaft" "$work/log" || { echo "a bore wider than the shaft was let through"; exit 1; }
"$musacad" --script "$work/gear.scr" > "$work/log"
cp "$work/gear.dxf" "$work/result.dxf"
for text in "GEAR_M2_Z30_FRONT_" "GEAR_M2_Z30_SIDE_" "GEARDATA_" "Spur gear m2 z30"; do has "$text"; done
grep -q "span over 4 teeth 21.505" "$work/log" || { echo "the span over 4 teeth of m2 z30 is not 21.505"; exit 1; }
grep -q "With 12 teeth and this profile shift the root is undercut" "$work/log" || { echo "the undercut was not mentioned"; exit 1; }
grep -q "A gear has from 6 to 400 teeth" "$work/log" || { echo "a gear of 4 teeth was let through"; exit 1; }
for text in "RINGGEAR_M2_Z60_FRONT_" "RACK_M2_Z20_FRONT_" "Internal gear"; do has "$text"; done
grep -q "Pitch diameter 120.000, tip 116.000, root 125.000" "$work/log" || { echo "the internal gear is not the size it should be"; exit 1; }
grep -q "The ring must be wider" "$work/log" || { echo "a ring too thin for its teeth was let through"; exit 1; }
row VALUE_9 21.505
row VALUE_6 64.000
"$musacad" --script "$work/frame.scr" > "$work/log"
cp "$work/frame.dxf" "$work/result.dxf"
for text in "FRAME_A3_LANDSCAPE_" "Bearing housing" "MC-1001" "Musa Works" "A3 landscape"; do has "$text"; done
grep -q "A3 landscape at 1:2: 840 x 594 in the drawing" "$work/log" || { echo "the A3 sheet at 1:2 is not twice its size"; exit 1; }
grep -q '"2x" is not a scale' "$work/log" || { echo "a wrong scale was let through"; exit 1; }
grep -q "Revision B is in the list already" "$work/log" || { echo "a revision was let into the list twice"; exit 1; }
for text in "PROJECTION_FIRST_" "PROJECTION_THIRD_" "REVISIONLIST_" "REVISION_" "Third angle"; do has "$text"; done
row SCALE 1:2
row REV_1 A
row REV_2 B
row CHANGE_2 "Thread longer"
"$musacad" --script "$work/datum_section.scr" > "$work/log"
cp "$work/dtsec.dxf" "$work/result.dxf"
for text in "DATUMTARGET_" "SECTIONLINE_" "SECTIONVIEW_" "10x6" "A-A"; do has "$text"; done
row TARGET A1
row TARGET A2
row TARGET B1
row LETTER B
row VIEW A-A
grep -q "A datum is named with capital letters" "$work/log" || { echo "a datum in small letters was let through"; exit 1; }
draw() { # a script that draws NAME.dxf
    "$musacad" --script "$work/$1.scr" > "$work/log" || { cat "$work/log"; exit 1; }
    cp "$work/$1.dxf" "$work/result.dxf"
}
said() { grep -qF -- "$1" "$work/log" || { echo "not said: $1"; exit 1; }; }
draw symbols
for text in "EDGE_" "TAPER_" "CENTERHOLE_SIGN_" "CENTERHOLE_SECTION_" "ISO 6411-B 2.5/8" "CHAMFER_" "2 x 45%%d" "WELDBEAD_" "WELDBEAD_END_"; do has "$text"; done
said "Taper 1:50: 1.146 degrees between the sides."
said "Taper 1:10: 5.725 degrees between the sides."
said "ISO 6411 has type B from 1 to 10 mm."
row COUNT 3
draw views
for text in "DETAIL_" "DETAILVIEW_Z_1" "Z (4:1)" "SHAFTBREAK_" "SYMMETRY_"; do has "$text"; done
said "2 objects go behind the outline."
draw hole_tools
for text in "PITCHCIRCLE_" "HOLE_COUNTERBORE_M8_TOP_" "HOLE_PLAIN_TOP_" "HOLENOTE_" "6x %%c9 through" "%%c12 H7"; do has "$text"; done
said "6 holes. The nearest two are 30.00 apart."
said "10 holes. The nearest two are 15.00 apart."
draw balloons
said "2 balloons are in the row."
said "Item 2 becomes 1."
said "Every part that is a block has a balloon."
said "The parts list is up to date: 2 items."
row NAME_1 BOLT
row NAME_2 PLATE
row QTY_2 2
draw machine
for text in "SPRING_COMPRESSION_" "SPRING_DISC_" "SPRINGDATA_" "SPROCKET_08B_Z19_FRONT_" "SPROCKETDATA_" "PULLEY_A_125_SECTION_" "CAM_" "CAMDIAGRAM_"; do has "$text"; done
said "Rate: 6.632 N/mm."
said "Force at 3/4 of its travel, 3.3 mm: 11976 N."
said "pitch diameter 77.16, tip 82.40"
said "Stroke 20 mm, largest pressure angle 28.4 degrees"
said "5 balloons."
draw drive # 08B, 19 and 57 teeth, 400 mm apart: 2*400/12.7 + 38 + (38/2pi)^2*12.7/400 is 102.15 links
for text in "CHAIN_08B-1_" "BELT_A_" "BELT_FLAT_" "Roller chain 08B-1 x 104" "ISO 606 - 08B-1 x 118"; do has "$text"; done
said "102.16 links at 400 mm."
said "118 links, 1498.6 mm: the wheels are 502.11 mm apart."
said "Angles of contact 166.7 degrees and 195.5 degrees."
said "The idler at 200:-200 does not touch it."
said "Length at the pitch line 2043 mm" # two idlers side by side: neither is gone round twice
said "It is too short to go round these wheels."
draw features
for text in "TOLERANCEFRAME_" "DATUMSYMBOL_" "%%c0.1" "TotalRunout" "4x" "0.07"; do has "$text"; done
row SIGN_1 Position
row SIGN_2 Perpendicularity
row DATUM2_1 B
row TOLERANCE_1 0.3
row DATUM B
said '"a" is not a datum'
said "Runout needs a datum, such as A."
said "A datum is named with capital letters, such as A."
draw joints
for text in "PART_IPE200_Section_" "SCREWJOINT_" "Hexagon head bolt M10 x 45" "ISO 4762 - M8 x 20" "ISO 4032 - M10"; do has "$text"; done
said "IPE 200: area 28.49 cm2, 22.37 kg/m"
said "The wall is too thick for this size."
said "5 balloons."
row QTY_2 2
row NAME_2 "Plain washer M10"
draw calculate
for text in "BEAM_" "BEARINGLIFE_"; do has "$text"; done
said "Largest moment 2500 N m, stress 73.08 N/mm2, deflection -2.32 mm."
said "The beam can move"
said "Equivalent load 2 kN, life 256 million turns, 2845 hours."
draw fluid
for text in "FLUID_VALVE43_" "FLUID_PUMP_" "FLUID_CYLINDERDOUBLE_" "FLUID_TANK_"; do has "$text"; done
row LABEL 1V1
# Turned, moved and then changed: the bolt keeps its place and angle, and its balloon the item.
draw edit
said "Hexagon head bolt M10 x 50, ISO 4014."
said "Rate: 4.974 N/mm."
said "Nothing of this module is there."
row NAME "Hexagon head bolt M10 x 50"
row VALUE_3 8
placed() { # how often a block is placed
    tr -d '\r' < "$work/result.dxf" | awk -v name="$1" '
        NR % 2 { code = $1; next } code == 0 { insert = $0 == "INSERT" } insert && code == 2 && index($0, name) == 1 { n++ }
        END { print n + 0 }'
}
for block in PART_ISO4014_M10x50_Side_ SPRING_COMPRESSION_ SPRINGDATA_ BALLOON_; do
    [ "$(placed "$block")" = 1 ] || { echo "$block is there $(placed "$block") times"; exit 1; }
done
[ "$(placed PART_ISO4014_M8x40_Side_)" = 0 ] || { echo "the old bolt is still there"; exit 1; }
tr -d '\r' < "$work/result.dxf" | awk '
    NR % 2 { code = $1; next } code == 0 { bolt = 0 } code == 2 { bolt = index($0, "PART_ISO4014_M10x50_Side_") == 1 }
    bolt && code == 10 && $0 == 200 { there = 1 } bolt && code == 50 && $0 == 90 { turned = 1 } END { exit !(there && turned) }' ||
    { echo "the bolt did not keep its place and angle"; exit 1; }
echo ok
