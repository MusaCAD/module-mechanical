<!-- SPDX-License-Identifier: LGPL-3.0-or-later -->
<!-- Copyright (C) 2026 Pranay Kiran -->

# Blocks and attribute tags

Everything these commands know is in the drawing, in block attributes. Any program that reads
attributes can use it, from the `.musa` or the DXF file. These names stay the same in every 1.x
version of the module; new ones can be added.

Find the blocks by the beginning of their name. What follows it is the size, and can change.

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
| `ARROW_WELD`, `OTHER_WELD` | hidden | `Fillet`, `Square`, `V`, `Bevel`, `Y`, `HalfY`, `U`, `J`, `Plug` or `Backing` |
| `ARROW_FINISH`, `OTHER_FINISH` | hidden | `Flat`, `Convex` or `Concave` |
| `AROUND` | hidden | `Yes` for a weld all around |
| `SITE` | hidden | `Yes` for a weld made on site |
