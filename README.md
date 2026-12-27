<!-- SPDX-License-Identifier: LGPL-3.0-or-later -->
<!-- Copyright (C) 2026 Pranay Kiran -->

# Mechanical for Musa CAD

Symbols for mechanical drawings, as a module for [Musa CAD](https://musacad.org). It needs a
version of Musa CAD with modules, newer than 0.12.0.

## Commands

`SURFTEXTURE` (`STX`) puts a surface texture symbol on a surface or at the end of a leader, with the
requirements, the production method, the lay and the machining allowance in the places of
ISO 1302:2002. The values are block attributes, so a double-click changes them later.

ISO 21920-1:2021 has since replaced ISO 1302. Its own symbol is not drawn yet.

Balloons with a parts list, and welding symbols, are planned.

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
