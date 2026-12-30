-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

local balloon = require "balloon"
local tools = require "balloon_tools"
local features = require "feature_frame"
local fit = require "fit"
local frame = require "frame"
local gear = require "gear"
local holes = require "holes"
local keyway = require "keyway"
local session = require "session"
local shaft = require "shaft"
local parts = require "standard_parts"
local tables = require "tolerance_tables"

-- What these draw can be changed later with MECHEDIT.
local lasting = {
    SURFTEXTURE = require "surface_texture",
    WELDSYMBOL = require "weld",
    STANDARDPART = parts.command,
    SCREWHOLE = holes.command,
    KEYWAY = keyway.command,
    SHAFT = shaft.command,
    SPURGEAR = gear.command,
    DATUMTARGET = require "datum_target",
    SECTIONLINE = require "section_line",
    EDGESYMBOL = require "edge_symbol",
    TAPERSYMBOL = require "taper_symbol",
    CENTERHOLE = require "center_hole".command,
    CHAMFERNOTE = require "chamfer_note",
    WELDBEAD = require "weld_bead",
    PROJECTIONSYMBOL = require "projection".command,
    SHAFTBREAK = require "shaft_break",
    HOLENOTE = require "hole_note".command,
    HOLEPATTERN = require "hole_pattern",
    SPROCKET = require "sprocket".command,
    BELTPULLEY = require "pulley".command,
    SPRING = require "spring".command,
    CAM = require "cam".command,
    SCREWJOINT = require "screw_joint",
    STEELSHAPE = require "steel_shape".command,
    BEAMCALC = require "beam".command,
    BEARINGLIFE = require "bearing_life".command,
    FLUIDSYMBOL = require "fluid".command,
    BELTDRIVE = require "drive".command,
    TOLERANCEFRAME = features.command,
    DATUMSYMBOL = features.datum_command,
}
-- These read the drawing, or keep their values in attributes that can be edited.
local others = {
    BALLOON = balloon.command,
    PARTSLIST = require "parts_list",
    FITTOLERANCE = fit.command,
    FITSLIST = tables.fits_list,
    TOLERANCECHART = tables.chart,
    GENERALTOLERANCE = tables.general,
    HOLECHART = holes.chart,
    DRAWINGFRAME = frame.command,
    REVISIONLIST = require "revisions",
    DETAILVIEW = require "detail",
    SYMMETRYLINE = require "symmetry",
    HIDEBEHIND = require "hide_behind",
    BALLOONALL = tools.every,
    BALLOONALIGN = tools.align,
    BALLOONNUMBER = tools.number,
}

local commands = {MECHEDIT = session.edit}
for name, command in pairs(lasting) do commands[name] = session.command(name, command) end
for name, command in pairs(others) do commands[name] = session.other(command) end
return commands
