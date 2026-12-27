<!-- SPDX-License-Identifier: LGPL-3.0-or-later -->
<!-- Copyright (C) 2026 Pranay Kiran -->

# Mechanical for Musa CAD

> **This needs a Musa CAD newer than 0.12.0.** It will not install on 0.12.0, the current release,
> because that version has no modules. Until the next release, use a nightly: Musa CAD
> [built from source](https://wiki.musacad.org/developer/building/) from its `main` branch.

Surface texture and weld symbols, balloons and a parts list for mechanical drawings, as a module for
[Musa CAD](https://musacad.org). It is written for Module API 1.0. Contributions are welcome.

## Commands

`SURFTEXTURE` (`STX`) puts a surface texture symbol on a surface or at the end of a leader, with the
requirements, the production method, the lay and the machining allowance in the places of
ISO 1302:2002. The values are block attributes, so a double-click changes them later.

`WELDSYMBOL` (`WLD`) puts a weld symbol on a joint: fillet, square, V, bevel, Y, half Y, U, J, plug and
backing welds on the arrow's side, the other side or both, with sizes, lengths, finish, weld all
around, weld on site and the process. It draws both systems of ISO 2553: A with the dashed line, and B,
where the arrow's side is below the line. Sizes and lengths are written as given: `a5`, `z7`,
`6x50(100)`.

`BALLOON` (`BLN`) numbers a part: pick the part, then the place of the balloon, and fill in the item
number, name, quantity, material and standard. The next free number is filled in.

When the part is a block, leave the quantity empty: the parts list then counts the block's
references. `NAME`, `MATERIAL` and `STANDARD` are filled in from the block's attributes when it has
them. A second balloon for the same item needs only its number. Leave its quantity empty when it
shows the same part again in another view.

`PARTSLIST` (`PLS`) draws the parts list from the balloons, in the model or on a layout. Balloons of
one item share a row and their quantities are added. Blocks are counted in the model, with the items
of arrays but not blocks inside other blocks, and each block once however many balloons it has. Blocks
that no item counts are named in the command line. Run it again after a change, and the list in
the open space is brought up to date where it stands. Change a value in the balloon, not in the
list: the next update writes the list anew. Balloons inside blocks and external references are not
counted.

What these commands draw is ordinary blocks with attributes, so a drawing never needs this module.
[TAGS.md](TAGS.md) lists the names for other programs.

ISO 21920-1:2021 has since replaced ISO 1302. Its own symbol is not drawn yet.

The shapes and places of the weld symbols follow common practice for ISO 2553. If one differs from
the standard, please open an issue. Spot and seam welds are not there yet.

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
