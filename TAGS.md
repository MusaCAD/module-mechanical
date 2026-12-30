<!-- SPDX-License-Identifier: LGPL-3.0-or-later -->
<!-- Copyright (C) 2026 Pranay Kiran -->

# Blocks and attribute tags

Everything these commands know is in the drawing, in block attributes. Any program that reads
attributes can use it, from the `.musa` or the DXF file. These names stay the same in every 1.x
version of the module; new ones can be added.

Find the blocks by the beginning of their name. What follows it is the size, and can change.

Most blocks also have the hidden attribute `MECHFORM`. It holds the answers the block was drawn with, for
`MECHEDIT`. Its form can change, so read the other tags instead. A program that changes a block and not
this value may find its change undone by the next `MECHEDIT`.

## Balloon: `BALLOON_*`

| Tag | Shown | Value |
|---|---|---|
| `ITEM` | yes | Item number, such as `3` or `3A` |
| `QTY` | hidden | Quantity this balloon adds. Empty adds nothing |
| `NAME` | hidden | Name of the part |
| `MATERIAL` | hidden | Material |
| `STANDARD` | hidden | Standard or part number |
| `BLOCK` | hidden | Name of the part's block. When `QTY` is empty, the number of its references is the quantity |

Two balloons with the same `ITEM` are one item. Its quantity is the sum of their `QTY`, and of the
references to each `BLOCK` counted once. Each other value is the first that is not empty. The leader is a separate line or polyline.

## Parts list: `PARTSLIST_*`

Row 1 is the first item, next to the headings.

| Tag | Shown | Value |
|---|---|---|
| `ITEM_1`, `ITEM_2`, ... | yes | Item number of the row |
| `QTY_1`, ... | yes | Total quantity |
| `NAME_1`, ... | yes | Name |
| `MATERIAL_1`, ... | yes | Material |
| `STANDARD_1`, ... | yes | Standard or part number |
| `ROWS` | hidden | Number of rows |
| `GROWS` | hidden | `Up` or `Down`: which way the rows go from the headings |
| `HEIGHT` | hidden | Text height |

## Surface texture: `SURFTEXTURE_*`

The letters are those of ISO 1302:2002. A value that was not given has no attribute.

| Tag | Shown | Value |
|---|---|---|
| `A` | yes | First requirement, such as `Ra  3.2` |
| `B` | yes | Second requirement |
| `C` | yes | Production method |
| `LAY` | yes | Lay, position d |
| `ALLOWANCE` | yes | Machining allowance, position e |

The next part of the block's name is the symbol: `ANY` for any process, `MRR` when material must be
removed, `NMR` when it must not, with an `O` at the end for all surfaces around the outline.

## Weld symbol: `WELD_*`

A value that was not given has no attribute when it is shown, and is empty when it is hidden. The
leader is a separate polyline. The weld itself is drawn, so changing a hidden value does not
change the symbol.

| Tag | Shown | Value |
|---|---|---|
| `ARROW_SIZE`, `OTHER_SIZE` | yes | Size of the weld on the arrow's side and on the other side, such as `a5` |
| `ARROW_LENGTH`, `OTHER_LENGTH` | yes | Length, or number, length and spacing, such as `6x50(100)` |
| `TAIL` | yes | Process or other note |
| `SYSTEM` | hidden | `A` or `B` of ISO 2553 |
| `ARROW_WELD`, `OTHER_WELD` | hidden | `Fillet`, `Square`, `V`, `Bevel`, `Y`, `HalfY`, `U`, `J`, `Plug`, `Spot`, `Seam` or `Backing` |
| `ARROW_FINISH`, `OTHER_FINISH` | hidden | `Flat`, `Convex` or `Concave` |
| `AROUND` | hidden | `Yes` for a weld all around |
| `SITE` | hidden | `Yes` for a weld made on site |

## Tolerance class as a note: `FIT_*`

A class or fit on a dimension is in the dimension's text, such as `<> H7` or `<> H7 (+0.021/0)`. Placed
without a dimension, it is this block.

| Tag | Shown | Value |
|---|---|---|
| `TEXT` | yes | Size and class, such as `%%c25 H7` |
| `UPPER`, `LOWER` | yes | Upper and lower deviation in mm, or the largest and the smallest size. Not there when only the class is shown |
| `SIZE` | hidden | Nominal size in mm |
| `CLASS` | hidden | Class or fit, such as `H7` or `H7/g6` |

## Fits list: `FITSLIST_*`

| Tag | Shown | Value |
|---|---|---|
| `SIZE_1`, `SIZE_2`, ... | yes | Nominal size of the row |
| `CLASS_1`, ... | yes | Class, such as `H7` |
| `UPPER_1`, `LOWER_1`, ... | yes | Deviations in mm |
| `MAX_1`, `MIN_1`, ... | yes | Largest and smallest size |
| `ROWS`, `HEIGHT` | hidden | Number of rows, text height |

## Tolerance chart: `TOLERANCECHART_*`

| Tag | Shown | Value |
|---|---|---|
| `SIZE_1`, ... | yes | Range of sizes, such as `18 - 30` |
| `HOLE_H7_1`, `SHAFT_G6_1`, ... | yes | Upper and lower deviation of the class in that range, such as `+0.021 / 0`. Tags have no small letters, so a hole's class begins with `HOLE_` and a shaft's with `SHAFT_` |
| `ROWS`, `HEIGHT` | hidden | Number of rows, text height |

## General tolerances: `GENERALTOLERANCE_*`

| Tag | Shown | Value |
|---|---|---|
| `GENERALTOLERANCE` | yes | Note, such as `ISO 2768-mK` |
| `LINEAR_1`, ..., `EDGE_1`, ..., `ANGLE_1`, ... | yes | Tolerances of the tables, in the order of their ranges |
| `FLATNESS_1`, ..., `SQUARE_1`, ..., `SYMMETRY_1`, ..., `RUNOUT_1` | yes | Tolerances of shape and position, when a class of ISO 2768-2 is chosen |

## Standard parts: `PART_*`

The name goes on with the standard, the size and the view: `PART_ISO4014_M8x40_Side_...`. A key is
`PART_ISO773_12x8x50_...`. These blocks are parts: `PARTSLIST` counts them.

| Tag | Shown | Value |
|---|---|---|
| `NAME` | hidden | Name, such as `Hexagon head bolt M8 x 40` |
| `STANDARD` | hidden | Standard and size, such as `ISO 4014 - M8 x 40` |
| `MATERIAL` | hidden | Material |
| `SIZE` | hidden | Thread size, bearing number, shaft or pin diameter, or the hole diameter for a split pin (not on keys) |
| `LENGTH` | hidden | Length of a bolt, screw or pin, empty for the others (not on keys); a countersunk screw's counts from the top of the head, a split pin's from the eye to the end of the shorter leg |
| `GROOVE` | hidden | For a retaining ring: the groove it needs, such as `%%c19 x 1.3 H13` |
| `KEYWAY`, `SPLIT_PIN` | hidden | The keyway a Woodruff key needs, and the split pin a slotted nut or clevis pin takes |
| `SHAFT` | hidden | For a key: the shaft diameter; for a Woodruff key the range of them |

## Hole: `HOLE_*`

The name goes on with the kind, the thread and the view: `HOLE_TAPPED_M6_TOP_...`.

| Tag | Shown | Value |
|---|---|---|
| `HOLE` | hidden | What the hole is, such as `M6 - 6H, 9 deep, drill %%c5 x 13 deep` |
| `SIZE` | hidden | Thread size |
| `KIND` | hidden | `Clearance`, `Tapped`, `Counterbore`, `Countersink` or `Plain` |

## Hole chart: `HOLECHART_*`

| Tag | Shown | Value |
|---|---|---|
| `TAG_1`, ... | yes | Tag of the hole, such as `A1` |
| `X_1`, `Y_1`, ... | yes | Place of the hole from the origin |
| `HOLE_1`, ... | yes | What the hole is |
| `ORIGIN` | hidden | The origin in the drawing, `x,y` |
| `ROWS`, `HEIGHT` | hidden | Number of rows, text height |

The tags beside the holes and the origin's mark are separate texts and lines.

## Keyway: `KEYWAY_*`

`KEYWAY_SHAFT_*`, `KEYWAY_HUB_*` and `KEYWAY_SLOT_*`.

| Tag | Shown | Value |
|---|---|---|
| `KEYWAY` | hidden | Width with its tolerance class and depth, such as `12 N9, depth 5 +0.2` |
| `SHAFT` | hidden | Shaft diameter |

## Shaft: `SHAFT_*`

A part: `PARTSLIST` counts it.

| Tag | Shown | Value |
|---|---|---|
| `NAME`, `MATERIAL` | hidden | Name and material |
| `STEPS` | hidden | Steps as typed, such as `30x40r, 40x60k, 30-40x50, S30x20, M30x35` |
| `BORE` | hidden | Steps of the bore from the left end, such as `20x30, M16x25`; not there without a bore |

## Spur gear: `GEAR_*` and `GEARDATA_*`

`GEAR_M2_Z30_FRONT_...` is the gear, a part that `PARTSLIST` counts. `RINGGEAR_*` is an internal gear and
`RACK_*` a rack, with the same tags. `GEARDATA_*` is the table.

| Tag | Shown | Value |
|---|---|---|
| `NAME`, `MATERIAL` | hidden | Name, such as `Spur gear m2 z30`, and material |
| `MODULE`, `TEETH` | hidden | Module and number of teeth |

In `GEARDATA_*`, `WHAT_1`, `SIGN_1` and `VALUE_1` and so on are the rows: module, number of teeth,
pressure angle, profile shift, the pitch, tip, root and base diameters, and the span over k teeth.

## Drawing frame: `FRAME_*`

`FRAME_A3_LANDSCAPE_...` is the sheet with its title block. It is not a part.

| Tag | Shown | Value |
|---|---|---|
| `TITLE`, `SUBTITLE` | yes | Title of the drawing, and a second line under it |
| `DRAWING_NO`, `REVISION`, `SHEET` | yes | Drawing number, revision and sheet, such as `1/1` |
| `DATE`, `STATUS` | yes | Date of issue and document status, such as `Draft` |
| `SCALE`, `PROJECTION` | yes | Scale, such as `1:2`, and the projection method |
| `CREATED_BY`, `APPROVED_BY`, `OWNER` | yes | Who drew it, who approved it, and who owns it |
| `DOCUMENT_TYPE`, `MATERIAL` | yes | Document type and material |
| `SHEET_SIZE` | hidden | Size and orientation, such as `A3 landscape` |

## Tolerance frame: `TOLERANCEFRAME_*`

The tags end in the number of the line, `_1` or `_2`.

| Tag | Shown | Value |
|---|---|---|
| `SIGN_1` | hidden | The characteristic, such as `Position` or `TotalRunout` |
| `TOLERANCE_1` | yes | The tolerance with the sign of its zone, such as `%%c0.1`. Letters in circles are lines, not values |
| `DATUM1_1`, `DATUM2_1`, `DATUM3_1` | yes | The datums, such as `A` or `A-B` |
| `ABOVE`, `BELOW` | yes | The texts beside the frame, if there are any |

## Datum: `DATUMSYMBOL_*`

| Tag | Shown | Value |
|---|---|---|
| `DATUM` | yes | The datum letter |

## Datum target: `DATUMTARGET_*`

| Tag | Shown | Value |
|---|---|---|
| `TARGET` | yes | Datum letter and target number, such as `A1` |
| `AREA` | yes | Size of a target area, such as `%%c4` or `10x6`; empty for a point or a line |
| `KIND` | hidden | `Point`, `Line` or `Area` |

## Section: `SECTIONLINE_*` and `SECTIONVIEW_*`

`SECTIONLINE_*` is the cutting plane with its arrows, `SECTIONVIEW_*` the name of the section view.

| Tag | Shown | Value |
|---|---|---|
| `LETTER`, `LETTER_END` | yes | The letter at each end of the cutting plane, such as `A` |
| `VIEW` | yes | In `SECTIONVIEW_*`: the name of the view, such as `A-A` |

## Edge: `EDGE_*`

| Tag | Shown | Value |
|---|---|---|
| `SIZE`, `LOWER` | yes | Size, such as `-0.3`, or its upper and lower limit |
| `UP`, `ALONG` | yes | Size for the upright or the level direction only |
| `SIZE_OTHER` | yes | Size of the other edges, in brackets |

## Taper: `TAPER_*`

| Tag | Shown | Value |
|---|---|---|
| `RATIO` | yes | Ratio, such as `1:50` or `3%` |
| `KIND` | hidden | `Taper` or `Slope` |
| `ANGLE` | hidden | Angle in degrees |

## Centre hole: `CENTERHOLE_SIGN_*` and `CENTERHOLE_SECTION_*`

| Tag | Shown | Value |
|---|---|---|
| `CENTERHOLE` | on the sign | Centre hole, such as `ISO 6411-B 2.5/8` |
| `NEED` | hidden | On the finished part it is `Required`, `Allowed` or `Unwanted` |

## Chamfer: `CHAMFER_*`

| Tag | Shown | Value |
|---|---|---|
| `CHAMFER` | yes | Chamfer, such as `2 x 45%%d` or `C2` |

## Weld bead: `WELDBEAD_*`

`WELDBEAD_END_*` is the end of a weld in section, with only `SIZE`.

| Tag | Shown | Value |
|---|---|---|
| `WIDTH`, `LENGTH`, `COUNT` | hidden | Width, length of each weld and number of welds |
| `SIZE` | hidden | Leg length |

## Projection sign: `PROJECTION_*`

| Tag | Shown | Value |
|---|---|---|
| `PROJECTION` | hidden | `First angle` or `Third angle` |

## Revisions: `REVISIONLIST_*` and `REVISION_*`

`REVISIONLIST_*` is the list, `REVISION_*` a mark in the drawing.

| Tag | Shown | Value |
|---|---|---|
| `REV_1`, `CHANGE_1`, `DATE_1`, `BY_1`, ... | yes | Revision, what changed, date and by whom |
| `ROWS`, `HEIGHT` | hidden | Number of rows, text height |
| `REV` | yes | In the mark: the revision |

## Detail: `DETAIL_*` and `DETAILVIEW_*`

`DETAIL_*` is the circle in the drawing, and `DETAILVIEW_Z_1` the enlarged detail.

| Tag | Shown | Value |
|---|---|---|
| `DETAIL` | in `DETAIL_*` | Letter |
| `SCALE` | hidden | Scale, such as `2:1` |
| `VIEW` | yes | In `DETAILVIEW_*`: its name, such as `Z (2:1)` |

## Break: `SHAFTBREAK_*`

| Tag | Shown | Value |
|---|---|---|
| `DIAMETER` | hidden | Diameter or height |
| `KIND` | hidden | `Shaft`, `Tube` or `Bar` |

## Symmetry: `SYMMETRY_*`

| Tag | Shown | Value |
|---|---|---|
| `LENGTH` | hidden | On the sign: length of the axis |

## Hole note and pitch circle: `HOLENOTE_*` and `PITCHCIRCLE_*`

`PITCHCIRCLE_*` is a centre line without tags. The holes of a pattern are `HOLE_*`.

| Tag | Shown | Value |
|---|---|---|
| `NOTE_1`, `NOTE_2`, ... | yes | Texts of the note between its signs |
| `HOLE` | hidden | What the hole is, in words |
| `COUNT` | hidden | How many there are |

## Chain wheels, pulleys, springs and cams

`SPROCKET_*`, `PULLEY_*`, `SPRING_*` and `CAM_*` are parts: `PARTSLIST` counts them.

| Tag | Shown | Value |
|---|---|---|
| `NAME`, `STANDARD`, `MATERIAL` | hidden | Name, standard and material. A cam has no standard |
| `CHAIN`, `TEETH` | hidden | On a chain wheel: chain and strands, such as `08B-1`, and number of teeth |
| `GROOVE` | hidden | On a pulley: belt, angle and depth of the groove |
| `TURNS`, `RATE` | hidden | On a wire spring: active turns and rate |
| `COUNT` | hidden | On disc springs: number of discs |
| `MOTION`, `LAW` | hidden | On a cam: the motion as typed and its law |

`SPROCKETDATA_*` and `SPRINGDATA_*` are the tables, with `WHAT_1`, `SIGN_1` (not for springs) and `VALUE_1` and so on.
`CAMDIAGRAM_*` is the displacement diagram, with `MOTION`.

## Chains and belts: `CHAIN_*` and `BELT_*`

Parts: `PARTSLIST` counts them.

| Tag | Shown | Value |
|---|---|---|
| `NAME`, `STANDARD`, `MATERIAL` | hidden | Name, standard and material, such as `Roller chain 08B-1 x 104`. A flat belt has no standard, and the material is empty |
| `LENGTH` | hidden | Length at the pitch line. For a chain, its links times the pitch |
| `CENTRES` | hidden | Distance between the two wheels, as drawn |

## Steel shape: `PART_*`

`PART_IPE200_Section_...`: the name goes on with the shape and the view. `NAME`, `STANDARD`, `MATERIAL` and
`LENGTH` are as for standard parts.

| Tag | Shown | Value |
|---|---|---|
| `MASS` | hidden | Mass in kg at its length |

## Screw joint: `SCREWJOINT_*`

This block is the holes in the plates. The screw, washers and nut are `PART_*` blocks.

| Tag | Shown | Value |
|---|---|---|
| `SIZE` | hidden | Thread size |
| `CLAMPED` | hidden | Thickness of the first plate |

## Calculations: `BEAM_*` and `BEARINGLIFE_*`

| Tag | Shown | Value |
|---|---|---|
| `LOADS`, `SECTION` | hidden | On a beam: loads as typed, and the section |
| `MOMENT`, `STRESS`, `DEFLECTION` | hidden | On a beam: largest moment in N m, stress in N/mm2 and deflection in mm |
| `WHAT_1`, `VALUE_1`, ... | yes | In `BEARINGLIFE_*`: the rows of the table |

## Fluid power: `FLUID_*`

| Tag | Shown | Value |
|---|---|---|
| `SYMBOL` | hidden | Which sign it is, such as `Valve4/3` |
| `LABEL` | yes | Label, such as `1V1`. Not there when it was left empty |
