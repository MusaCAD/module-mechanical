-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

local balloon = require "balloon"
local tools = require "balloon_tools"
local fit = require "fit"
local frame = require "frame"
local gear = require "gear"
local holes = require "holes"
local keyway = require "keyway"
local shaft = require "shaft"
local parts = require "standard_parts"
local tables = require "tolerance_tables"

return {
    SURFTEXTURE = require "surface_texture",
    BALLOON = balloon.command,
    PARTSLIST = require "parts_list",
    WELDSYMBOL = require "weld",
    FITTOLERANCE = fit.command,
    FITSLIST = tables.fits_list,
    TOLERANCECHART = tables.chart,
    GENERALTOLERANCE = tables.general,
    STANDARDPART = parts.command,
    SCREWHOLE = holes.command,
    HOLECHART = holes.chart,
    KEYWAY = keyway.command,
    SHAFT = shaft.command,
    SPURGEAR = gear.command,
    DRAWINGFRAME = frame.command,
    DATUMTARGET = require "datum_target",
    SECTIONLINE = require "section_line",
    EDGESYMBOL = require "edge_symbol",
    TAPERSYMBOL = require "taper_symbol",
    CENTERHOLE = require "center_hole".command,
    CHAMFERNOTE = require "chamfer_note",
    WELDBEAD = require "weld_bead",
    PROJECTIONSYMBOL = require "projection".command,
    REVISIONLIST = require "revisions",
    DETAILVIEW = require "detail",
    SHAFTBREAK = require "shaft_break",
    SYMMETRYLINE = require "symmetry",
    HIDEBEHIND = require "hide_behind",
    HOLENOTE = require "hole_note".command,
    HOLEPATTERN = require "hole_pattern",
    BALLOONALL = tools.every,
    BALLOONALIGN = tools.align,
    BALLOONNUMBER = tools.number,
    SPROCKET = require "sprocket".command,
    BELTPULLEY = require "pulley".command,
    SPRING = require "spring".command,
    CAM = require "cam".command,
    SCREWJOINT = require "screw_joint",
    STEELSHAPE = require "steel_shape".command,
    BEAMCALC = require "beam".command,
    BEARINGLIFE = require "bearing_life".command,
    FLUIDSYMBOL = require "fluid".command,
}
