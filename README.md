<!-- SPDX-License-Identifier: LGPL-3.0-or-later -->
<!-- Copyright (C) 2026 Pranay Kiran -->

# Mechanical for Musa CAD

> **This needs a Musa CAD newer than 0.12.0.** It will not install on 0.12.0, the current release,
> because that version has no modules. Until the next release, use a nightly: Musa CAD
> [built from source](https://wiki.musacad.org/developer/building/) from its `main` branch.

Tolerances and fits, standard parts, steel shapes, holes, shafts, gears, springs, symbols, views, small
calculations, balloons and a parts list for mechanical drawings, as a module for
[Musa CAD](https://musacad.org). It is written for Module API 1.0. Contributions are welcome.

## Commands

The commands are on two tabs of the ribbon. **Mechanical** has the parts, holes, shafts, drives, springs,
steel shapes and calculations, and **Mechanical Annotate** the symbols, tolerances, views, balloons and
sheets. The arrow under a button opens its kinds: Spring has Compression, Extension, Torsion and Disc.

The form of a command shows what you get while you type, with its size, and says what is wrong with a
value. The springs, gears, wheels and shapes show their results there too, such as a force or a mass.
You can change the kind in the form as well.

### Changing what you drew

Double-click a part or a symbol, or use `MECHEDIT` (`MED`), and its form opens with the values it was
drawn with. Change them, and it is drawn again in its place. It may have been moved, turned, scaled,
mirrored or copied in between, and it keeps its layer. A balloon on the part takes over the new name,
material and standard. Run `PARTSLIST` again to bring the list up to date.

Parts drawn before version 0.5.0 do not carry these values. A double-click on them opens the attributes
of the block, as it does on a balloon, a list or a drawing frame.

### Tolerances

`FITTOLERANCE` (`FTL`) puts a tolerance class such as `H7`, or a fit such as `H7/g6`, on a dimension.
It shows the class, the class with its limits, only the limits, or the largest and smallest sizes, all
from ISO 286-1 for sizes up to 500 mm. Press Enter instead of picking a dimension to place the size
and class as a note. For a fit, the command line tells you whether it is a clearance, transition or
interference fit, and by how much.

`FITSLIST` (`FTS`) lists the classes used in the open space with their limits. Run it again after a
change, and the list is brought up to date where it stands.

`TOLERANCECHART` (`TCH`) draws the limits of the classes you name, such as `H7,g6,k6`, over a range of
sizes. Size steps where all the classes have the same limits share a row.

`GENERALTOLERANCE` (`GTL`) adds the general tolerances note, such as `ISO 2768-mK`, with the tables of
ISO 2768-1 and -2 for lengths, radii and chamfers, angles, and shape and position if you like.

### Parts

`STANDARDPART` (`SPT`) draws a standard part from the side or from above:

- hexagon head bolts (ISO 4014) and screws (ISO 4017), M3 to M48,
- socket head cap screws (ISO 4762), M3 to M36, and countersunk socket screws (ISO 10642), M3 to M20,
- socket set screws with a flat, cone, dog or cup point (ISO 4026 to 4029), M1.6 to M24,
- slotted cheese head (ISO 1207) and countersunk (ISO 2009) screws, M1.6 to M10,
- hexagon nuts (ISO 4032), M3 to M48, thin nuts (ISO 4035), M1.6 to M48, and slotted nuts (DIN 935),
  M4 to M48, with the split pin they take,
- plain washers (ISO 7089) and spring lock washers (DIN 127), M3 to M36,
- parallel pins (ISO 2338, m6) and hardened dowel pins (ISO 8734), 1 to 20 mm,
- split pins (ISO 1234) for holes of 0.6 to 20 mm, taper pins (ISO 2339), 0.6 to 50 mm, and clevis pins
  with a head (ISO 2341), 3 to 50 mm,
- Woodruff keys (ISO 3912), 1 to 10 mm wide,
- deep groove ball bearings of the 60, 62 and 63 series, bores 10 to 100 mm, cylindrical roller bearings
  NU2 and NU3, angular contact ball bearings 72 and 73, and thrust ball bearings 511 and 512,
- retaining rings for shafts (DIN 471), 3 to 70 mm, and for bores (DIN 472), 8 to 75 mm, with the groove
  they need,
- O-rings of the five ISO 3601 sections, 1.8 to 7 mm.

Each part is a block whose hidden values give its name, standard and material. `BALLOON` fills them
in, and `PARTSLIST` counts the part. Lengths outside the standard's range are refused, and a bolt too
short for ISO 4014 points you to ISO 4017. A countersunk screw is placed at the top of its head, so it
sits flush in a countersink from `SCREWHOLE`, and its length counts from there, as the standard does.

`KEYWAY` (`KWY`) takes a shaft diameter and draws its parallel key from ISO 773, the keyway in the
shaft or the hub in section, or the slot from above. The command line gives the widths and depths.

`SHAFT` (`SHF`) draws a stepped shaft. Type its steps from left to right as diameter x length:
`30x40, 40x60k, M30x35`. `M` makes a step a metric thread, and `k` after it puts a keyway on it. The
ends get a chamfer and the shoulders a fillet. A step can also be a taper, `30-40x50`, a fine thread,
`M30x1.5x35`, a square, `S30x20`, or a hexagon, `H30x20`, both measured across the flats. `r` after a step,
`30x40r`, cuts the groove for its retaining ring (DIN 471) at the free end. Type a bore the same way, from the
left end: `20x30, M16x25`. It is shown with hidden lines, or with the upper half of the shaft cut.

`SPURGEAR` (`SGR`) draws a spur gear, an internal gear or a rack from its module, number of teeth,
pressure angle and profile shift: the involute teeth, a simple view of its circles, or the side view.
Its data table has the diameters, and for an external gear the span over k teeth for checking it. When
the teeth would be undercut, the command line says so; the drawing shows them without it.

`SPROCKET` (`SPK`) draws the chain wheel for a roller chain of ISO 606, 05B to 32B, with one or more
strands: its teeth, a simple view or a section with its hub, and a data table.

`BELTPULLEY` (`BPY`) draws a pulley for classical V-belts, Z to E, in section or from the front. The angle
of the grooves follows from the diameter, and the command line warns when the pulley is small for its
belt.

`SPRING` (`SPR`) draws a compression, extension or torsion spring, or a stack of disc springs of the
series A, B and C, from the side, in section or simplified. It works out the rate, the force and the stress
of the spring, and puts them in a data table if you like.

`BELTDRIVE` (`BDV`) lays a roller chain, a V-belt or a flat belt round two wheels. It works out the length, or
the number of links, the angles of contact and the ratio, and with the turns a minute also the speeds. Belts
come in set lengths: type the length, or the number of links, and the distance between the wheels follows
from it. Idlers are typed as size and place from the first wheel, `17@200:-60`. Each one goes inside or
outside, as it lies. The chain or belt is a part for the parts list.

`CAM` (`CMP`) draws a disc cam with a roller follower. Type its motion as angle and rise:
`120:20, 60:0, 120:-20, 60:0`. The follower moves by a cycloidal, harmonic, polynomial or linear law. The
command line gives the largest pressure angle and warns when the roller is too large for the curve. The
displacement diagram can go beside it.

`STEELSHAPE` (`STS`) draws rolled steel: IPE, HEA and HEB beams, Indian MB beams and MC channels, angles,
square and rectangular tubes, round tubes, and flat, round and square bars. Draw the section, the front or
the top at any length. The mass goes with the part, and the command line gives the area and the second
moments of area.

`SCREWJOINT` (`SJT`) draws what holds two plates together: a bolt with its nut and washers, a screw or a
socket screw in a tapped hole, or a socket screw with its head sunk in. Give the thickness of the plates:
the holes are drawn and the length of the screw is chosen. Each screw, washer and nut is a part of its own
for the parts list.

### Holes

`SCREWHOLE` (`SHL`) draws a hole for a screw from above or in section: a clearance hole (ISO 273,
medium), a tapped hole with its drill, or a counterbore or countersink for socket and countersunk
heads. All diameters and depths can be changed in the form, and the hole keeps a note of what it is.

`HOLECHART` (`HCH`) tags the holes seen from above from an origin you pick and lists where they are.
The same kind of hole gets the same letter: A1, A2, B1.

`HOLENOTE` (`HNT`) writes what a hole is on a leader. Pick a hole made by this module, and the note is
filled in, with how many of them the drawing has. The signs for a counterbore, a countersink and a depth
can be used, or words. For any other hole, type the note.

`HOLEPATTERN` (`HPT`) puts holes on a pitch circle, all round or over a part of it, or in a grid, full or
only round its edge. They are plain holes or holes for screws, and `HOLECHART` lists them.

### Sheet

`DRAWINGFRAME` (`DFR`) draws a sheet from A4 to A0, landscape or portrait, with its frame,
centring marks and grid zones as in ISO 5457. The title block has the fields of ISO 7200 in a
layout of my own: title, drawing number, revision, date of issue, scale, material and so on.
Double-click it to fill it in. At a scale such as 1:50 the sheet is drawn 50 times larger, so
you can draw the part at its real size inside it.
It can hold the sign for first or third angle
projection.

`PROJECTIONSYMBOL` (`PJS`) puts that sign anywhere else.

`REVISIONLIST` (`RVL`) adds a row to the list of revisions: the letter, what changed, the date and who did
it. Then it marks the places that changed with that letter.

`SECTIONLINE` (`SCL`) draws a cutting plane through the points you pick, straight or stepped. The
chain line is wide at its ends and where it turns, and the arrows at its ends show which way the
section is seen, with the letter beside them. It takes the next letter the drawing has not used,
and puts the name of the section view, such as `A-A`, where you pick.

`DETAILVIEW` (`DTV`) puts a circle and a letter round a place in the drawing and draws what is in it
again at a larger scale. The lines are cut at the circle. It does not change when the drawing changes: make it
again then.

`SHAFTBREAK` (`SBK`) breaks a long shaft, tube or bar between two points, draws the curved ends and takes
away the lines between them.

`SYMMETRYLINE` (`SYL`) draws the whole outline of a symmetrical part from one half that you pick point by
point, or puts the two short lines at the ends of an axis that say only half is drawn.

`HIDEBEHIND` (`HBH`) takes a closed outline as the part in front. The lines behind it become hidden lines
there, or go away. Pick the objects behind, or press Enter for all that cross the outline.

### Symbols

`SURFTEXTURE` (`STX`) puts a surface texture symbol on a surface or at the end of a leader, with the
requirements, the production method, the lay and the machining allowance in the places of
ISO 1302:2002.

`WELDSYMBOL` (`WLD`) puts a weld symbol on a joint: fillet, square, V, bevel, Y, half Y, U, J, plug, spot,
seam and backing welds on the arrow's side, the other side or both, with sizes, lengths, finish, weld
all around, weld on site and the process. A spot or seam weld between the sheets has the same weld on both
sides, and its symbol stands on the line. It draws both systems of ISO 2553: A with the dashed line, and B,
where the arrow's side is below the line. Sizes and lengths are written as given: `a5`, `z7`,
`6x50(100)`.

`TOLERANCEFRAME` (`TLF`) puts a geometrical tolerance on a leader, as in ISO 1101: one of the 14
characteristics, the tolerance with its zone, and up to three datums. Letters in brackets, `0.1(M)`, are drawn in
a circle. It can have a second line, a text above and below, such as `4x`, and the sign for all around.

`DATUMSYMBOL` (`DSY`) marks an edge or an extension line as a datum. Pick it, and the triangle stands straight on
it, with the next letter the drawing has not used.

`DATUMTARGET` (`DTG`) marks where a datum touches the part, as in ISO 5459: a target point as a
cross, a target line between two crosses, or a target area, round or rectangular, hatched. The
symbol has the datum letter and target number, such as `A1`, and the size of an area above them.
The number goes up by one for the next target.

`EDGESYMBOL` (`EDG`) marks how much burr or undercut an edge may have, as in ISO 13715: `+0.3` allows a
burr, `-0.3` takes material away. It can hold two limits, a direction, the sign for all around, and the
other edges in brackets.

`TAPERSYMBOL` (`TPS`) puts the sign of a taper or a slope with its ratio. Pick the two lines and the ratio is
measured, or type it: `1:50` or `3%`.

`CENTERHOLE` (`CTH`) marks a centre hole of type A, B or R at the end of a shaft as in ISO 6411: it stays,
it may stay, or it must not. It can also draw the hole in section.

`CHAMFERNOTE` (`CHN`) measures a chamfer you pick and writes `2 x 45°` or `C2` on a leader.

`WELDBEAD` (`WBD`) draws a weld as it looks: its ripples along a line, in one run or in lengths with gaps, or
its filled end in section.

### Calculations

`BEAMCALC` (`BMC`) works out a straight beam with any supports, point loads and spread loads:
`5000@1000` is 5000 N at 1000 mm, `2@0-1000` is 2 N/mm from the start to 1000 mm. The section is a steel
shape such as `IPE100`, or its values as `I171W34.2`. It draws the shear, moment and deflection and gives the
reactions and the bending stress.

`BEARINGLIFE` (`BLF`) works out the life of a rolling bearing from its load ratings, loads and speed as in
ISO 281, and the rating it needs for the hours you want.

Both are an aid while you draw. Check a design that matters by other means too.

### Fluid power

`FLUIDSYMBOL` (`FLS`) puts a sign for a hydraulic or pneumatic diagram after ISO 1219: pumps, motors,
cylinders, directional valves from 2/2 to 5/2 with what operates them, pressure, flow and check valves,
filters, coolers, tanks, accumulators and gauges, 39 in all. The label, such as `1V1`, is an attribute.

### Balloons and the parts list

`BALLOON` (`BLN`) numbers a part: pick the part, then the place of the balloon, and fill in the item
number, name, quantity, material and standard. The next free number is filled in.

When the part is a block, leave the quantity empty: the parts list then counts the block's
references. `NAME`, `MATERIAL` and `STANDARD` are filled in from the block's attributes when it has
them. A second balloon for the same item needs only its number. Leave its quantity empty when it
shows the same part again in another view.

`BALLOONALL` (`BAA`) gives every part that is a block and has no balloon yet its own, in a row where you pick.
`BALLOONALIGN` (`BLA`) puts balloons in a row, evenly spaced, and takes their leaders along.
`BALLOONNUMBER` (`BNR`) gives them new numbers in the order you pick them. Balloons of the same item change
together.

`PARTSLIST` (`PLS`) draws the parts list from the balloons, in the model or on a layout. Balloons of
one item share a row and their quantities are added. Blocks are counted in the model, with the items
of arrays but not blocks inside other blocks, and each block once however many balloons it has. Blocks
that no item counts are named in the command line. Run it again after a change, and the list in
the open space is brought up to date where it stands. Change a value in the balloon, not in the
list: the next update writes the list anew. Balloons inside blocks and external references are not
counted.

What these commands draw is ordinary blocks with attributes, so a drawing never needs this module.
[TAGS.md](TAGS.md) lists the names for other programs.

### About the data

The tolerance limits are calculated from ISO 286-1 and checked against the tables of ISO 286-2. The
sizes of bolts, screws, nuts, washers, keys and retaining rings come from the standards. Two misprints
in the retaining ring table I used are set right: the groove of 34 mm is 32.3, and `a` of 45 mm is 6.7.
The bearing sizes follow ISO 15 as bearing makers list them. Counterbore diameters are common
practice, and you can change them in the form. A countersunk screw's head is drawn to its sharp edge,
as the standard measures it, and its socket about 0.6 times the head height deep, since the standard
gives only the least depth. If a value differs from your standard, please open an issue.

ISO 21920-1:2021 has since replaced ISO 1302. Its own symbol is not drawn yet.

The shapes and places of the weld symbols follow common practice for ISO 2553. If one differs from
the standard, please open an issue.

Datum targets follow ISO 5459 and section lines ISO 128-44 as they are commonly drawn. The size of the
target circle and of the arrows is my own choice, scaled from the text height.

The sizes of roller, angular contact and thrust bearings, and of ball bearings over 50 mm, are typed from
what bearing makers commonly list, and I have not checked each one against a catalogue.

The least pulley diameters are common practice. The spring formulas are the usual ones for round wire and
for disc springs; for disc springs they agree with the loads in the tables to about 2%.

The areas and masses of steel shapes are calculated from the outline as drawn. IPE, HEA and HEB agree with
IS 12778 to 0.6%, the others with their standards to about 1%. IPE 80 and 500 and HEB 280 were not in
the tables I could read.

The factors in `BEARINGLIFE` are those of ISO 281 for normal clearance. It leaves out lubrication and dirt.

## Installing

First run `musacad --module list`. If it does not know `--module`, or Manage > Applications has no
Modules, that Musa CAD is too old. The version number does not tell: a build of `main` still says
0.12.0 until the next release. Download this repository as a zip (Code > Download ZIP) and choose it in
Manage > Applications > Modules > Install from File..., or:

```
musacad --module install <zip or folder>
```

## Contributing

Bug reports, corrections against the standards and new symbols are all welcome. Open an issue
before a larger change. For a bug, give the commit Musa CAD was built from, the output of
`musacad --module list`, and what you typed.

To work on the module, put a link to this folder into a folder of its own and start Musa CAD with it:

```
mkdir ~/my-modules && ln -s "$PWD" ~/my-modules/mechanical
MUSACAD_MODULES=~/my-modules musacad
```

[Writing a module](https://github.com/MusaCAD/MusaCAD/blob/main/docs/MODULES.md) describes the
functions. Run the test before a pull request:

```
test/run.sh path/to/musacad
```

What a command draws must stay ordinary blocks with attributes, and every new tag goes into
[TAGS.md](TAGS.md). Describe standards in your own words; do not copy their text or figures.

## License

LGPL-3.0-or-later. Contributions are under the same license.
