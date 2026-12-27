<!-- SPDX-License-Identifier: LGPL-3.0-or-later -->
<!-- Copyright (C) 2026 Pranay Kiran -->

# Mechanical for Musa CAD

Symbols for mechanical drawings, as a module for [Musa CAD](https://musacad.org). It needs a
version of Musa CAD with modules, newer than 0.12.0.

## Commands

`SURFTEXTURE` (`STX`) puts a surface texture symbol on a surface or at the end of a leader, with the
requirements, the production method, the lay and the machining allowance in the places of
ISO 1302:2002. The values are block attributes, so a double-click changes them later.

`BALLOON` (`BLN`) numbers a part: pick the part, then the place of the balloon, and fill in the item
number, name, quantity, material and standard. The next free number is filled in. A second balloon
for the same item needs only its number and a quantity; leave the quantity empty when the balloon
shows the same part again in another view.

`PARTSLIST` (`PLS`) draws the parts list from the balloons, in the model or on a layout. Balloons of
one item share a row and their quantities are added. Run it again after a change, and the list in
the open space is brought up to date where it stands. Change a value in the balloon, not in the
list: the next update writes the list anew. Balloons inside blocks and external references are not
counted.

What these commands draw is ordinary blocks with attributes, so a drawing never needs this module.
[TAGS.md](TAGS.md) lists the names for other programs.

ISO 21920-1:2021 has since replaced ISO 1302. Its own symbol is not drawn yet.

Counting the blocks of a drawing for the parts list, and welding symbols, are planned.

## Installing

Zip this folder, or download a release, then use Manage > Applications > Modules > Install from
File..., or:

```
musacad --module install <zip or folder>
```

## Testing

```
test/run.sh path/to/musacad
```

LGPL-3.0-or-later.
