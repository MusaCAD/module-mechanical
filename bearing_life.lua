-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- BEARINGLIFE: the rating life of a rolling bearing after ISO 281, from its load ratings, its loads
-- and its speed. The adjustment for lubrication and dirt is left to the maker's own programs.

local grid = require "grid"
local items = require "items"

local life = {}

-- Deep groove ball bearings: f0 Fa / C0, the limit e of Fa / Fr, and the axial factor Y beyond it.
local DEEP = {{0.172, 0.19, 2.3}, {0.345, 0.22, 1.99}, {0.689, 0.26, 1.71}, {1.03, 0.28, 1.55}, {1.38, 0.3, 1.45}, {2.07, 0.34, 1.31},
              {3.45, 0.38, 1.15}, {5.17, 0.42, 1.04}, {6.89, 0.44, 1}}
-- The factor a1 for the share of bearings that live longer.
local RELIABILITY = {["90"] = 1, ["95"] = 0.64, ["96"] = 0.55, ["97"] = 0.47, ["98"] = 0.37, ["99"] = 0.25}

--- e and Y of a deep groove bearing, between the rows of the table.
function life.deep(ratio)
    local before = DEEP[1]
    if ratio <= before[1] then return before[2], before[3] end
    for i = 2, #DEEP do
        local row = DEEP[i]
        if ratio <= row[1] then
            local t = (ratio - before[1]) / (row[1] - before[1])
            return before[2] + t * (row[2] - before[2]), before[3] + t * (row[3] - before[3])
        end
        before = row
    end
    return before[2], before[3]
end

--- The life: equivalent load, millions of turns and hours; nil and why not.
function life.calculate(v)
    if not (v.dynamic > 0) then return nil, "The dynamic load rating must be more than 0." end
    if v.radial < 0 or v.axial < 0 or v.radial + v.axial <= 0 then return nil, "Give a radial or an axial load." end
    if not (v.speed > 0) then return nil, "The speed must be more than 0." end
    local r = {exponent = v.kind == "Roller" and 10 / 3 or 3, a1 = RELIABILITY[v.reliability]}
    if v.kind == "DeepGroove" then
        if not (v.static > 0) then return nil, "The static load rating must be more than 0." end
        local e, y = life.deep(v.factor * v.axial / v.static)
        r.e = e
        if v.radial == 0 or v.axial / v.radial > e then r.P = 0.56 * v.radial + y * v.axial else r.P = v.radial end
        r.P = math.max(r.P, v.radial)
        if v.axial > 0.5 * v.static then r.note = "The axial load is more than half the static rating: too much for a deep groove bearing." end
    elseif v.kind == "Thrust" then
        if v.radial > 0 then return nil, "A thrust ball bearing carries no radial load." end
        r.P = v.axial
    else
        if v.axial > 0 and v.kind == "Roller" then return nil, "A cylindrical roller bearing of design NU carries no axial load." end
        -- Angular contact, 40 degrees, a single bearing.
        r.e = 1.14
        r.P = v.radial > 0 and v.axial / v.radial <= r.e and v.radial or 0.35 * v.radial + 0.57 * v.axial
        if v.kind == "Roller" then r.P = v.radial end
    end
    r.million = r.a1 * (v.dynamic / r.P) ^ r.exponent
    r.hours = r.million * 1e6 / (60 * v.speed)
    r.safety = v.static > 0 and v.static / math.max(v.radial, 0.6 * v.radial + 0.5 * v.axial, v.kind == "Thrust" and v.axial or 0) or nil
    if v.wanted > 0 then r.need = r.P * (v.wanted * 60 * v.speed / 1e6 / r.a1) ^ (1 / r.exponent) end
    return r
end

local COLUMNS = {{tag = "WHAT", heading = "Bearing life"}, {tag = "VALUE", heading = ""}}

local function rows_of(v, r)
    local function f(x, digits) return items.number(tonumber(string.format("%." .. digits .. "f", x))) end
    local rows = {
        {WHAT = "Bearing", VALUE = items.plain(v.name)},
        {WHAT = "Dynamic load rating", VALUE = f(v.dynamic, 2) .. " kN"},
        {WHAT = "Radial and axial load", VALUE = f(v.radial, 3) .. " and " .. f(v.axial, 3) .. " kN"},
        {WHAT = "Equivalent load", VALUE = f(r.P, 3) .. " kN"},
        {WHAT = "Speed", VALUE = f(v.speed, 1) .. " 1/min"},
        {WHAT = "Life of " .. v.reliability .. " of 100", VALUE = f(r.million, 1) .. " million turns"},
        {WHAT = "In hours", VALUE = f(r.hours, 0) .. " h"},
    }
    if r.safety then rows[#rows + 1] = {WHAT = "Static safety", VALUE = f(r.safety, 2)} end
    if r.need then rows[#rows + 1] = {WHAT = "Rating needed for " .. f(v.wanted, 0) .. " h", VALUE = f(r.need, 2) .. " kN"} end
    return rows
end

local last = {name = "6204", kind = "DeepGroove", dynamic = 12.7, static = 6.55, factor = 13, radial = 2, axial = 0.5, speed = 1500, reliability = "90",
              wanted = 20000, height = 2.5}

function life.command()
    local v = ask.form("Bearing Life", {
        {key = "name", label = "Bearing", default = last.name},
        {key = "kind", label = "Kind", type = "choice", choices = {"DeepGroove", "Angular", "Roller", "Thrust"}, default = last.kind},
        {key = "dynamic", label = "Dynamic load rating C, kN", type = "number", default = last.dynamic},
        {key = "static", label = "Static load rating C0, kN", type = "number", default = last.static},
        {key = "factor", label = "Factor f0, deep groove only", type = "number", default = last.factor},
        {key = "radial", label = "Radial load, kN", type = "number", default = last.radial},
        {key = "axial", label = "Axial load, kN", type = "number", default = last.axial},
        {key = "speed", label = "Speed, turns a minute", type = "number", default = last.speed},
        {key = "reliability", label = "Reliability, of 100", type = "choice", choices = {"90", "95", "96", "97", "98", "99"}, default = last.reliability},
        {key = "wanted", label = "Hours wanted, 0 for none", type = "number", default = last.wanted},
        {key = "height", label = "Text height of the table", type = "number", default = last.height},
    }, function(values)
        local r, why = life.calculate(values)
        if not r then error(why, 0) end
        return (grid.draw(COLUMNS, rows_of(values, r), values.height)):drawing("BEARINGLIFE")
    end)
    if not v then return end
    local r, why = life.calculate(v)
    if not r then cad.echo(why) return end
    last = v
    cad.echo(string.format("Equivalent load %.4g kN, life %.4g million turns, %.0f hours.", r.P, r.million, r.hours))
    if r.need then
        cad.echo(string.format("%.0f hours need a rating of %.4g kN: this bearing %s.", v.wanted, r.need, v.dynamic >= r.need and "has it" or "is too small"))
    end
    if r.note then cad.echo(r.note) end
    local d = (grid.draw(COLUMNS, rows_of(v, r), v.height)):drawing("BEARINGLIFE")
    local at = ask.point("Specify the upper left corner of the table, or Enter for none", {preview = d})
    if at then cad.place(d, at) end
end

return life
