-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SPURGEAR: an external spur gear from its module and number of teeth, with the involute teeth
-- drawn, or seen from the side; and its data table, with the span measurement for checking it.

local grid = require "grid"
local items = require "items"
local sketch = require "sketch"

local gear = {}

local function inv(a) return math.tan(a) - a end

--- The sizes of a gear: module m, teeth z, pressure angle in degrees, profile shift x.
function gear.sizes(m, z, angle, x)
    local a = math.rad(angle)
    local g = {m = m, z = z, angle = angle, x = x or 0}
    g.d = m * z
    g.db = g.d * math.cos(a)
    g.da = g.d + 2 * m * (1 + g.x)
    g.df = g.d - 2 * m * (1.25 - g.x)
    -- The span over k teeth, and k for a measurement near the pitch circle.
    g.k = math.max(2, math.floor(z * angle / 180 + 0.5 + 0.5))
    g.wk = m * math.cos(a) * (math.pi * (g.k - 0.5) + z * inv(a)) + 2 * g.x * m * math.sin(a)
    return g
end

--- Why these sizes make no gear, or nil.
function gear.check(m, z, angle, x)
    if not (m > 0 and m < 100) then return "The module must be more than 0." end
    if not (z >= 6 and z <= 400 and z == math.floor(z)) then return "A gear has from 6 to 400 teeth." end
    if not (angle >= 14.5 and angle <= 30) then return "The pressure angle is from 14.5 to 30 degrees, mostly 20." end
    local g = gear.sizes(m, z, angle, x)
    if g.df <= 0 then return "The teeth are too deep for so few." end
    -- The tooth must not end in a point before the tip circle.
    local a = math.rad(angle)
    local tip = math.acos(g.db / g.da)
    local half = (math.pi / 2 + 2 * (x or 0) * math.tan(a)) / z + inv(a) - inv(tip)
    if half <= 0 then return "The teeth come to a point: use less profile shift." end
    -- Undercut: fewer teeth than 2 (1 - x) / sin^2 of the pressure angle.
    if z < 2 * (1 - (x or 0)) / math.sin(a) ^ 2 - 1e-9 then
        return nil, "With " .. items.number(z) .. " teeth and this profile shift the root is undercut; the drawing shows it without."
    end
end

-- The outline of all the teeth as one closed list of points, about 0, 0.
local function profile(g)
    local a = math.rad(g.angle)
    local rb, ra, rf = g.db / 2, g.da / 2, g.df / 2
    -- Half the angle of a tooth at the pitch circle, plus the involute there.
    local psi = (math.pi / 2 + 2 * g.x * math.tan(a)) / g.z + inv(a)
    local flank = {}
    local from = math.max(rb, rf)
    local n = 12
    for i = 0, n do
        local r = from + (ra - from) * i / n
        local phi = math.acos(math.min(1, rb / r))
        flank[#flank + 1] = {r = r, t = psi - inv(phi)}
    end
    local points = {}
    local pitch = 2 * math.pi / g.z
    for tooth = 0, g.z - 1 do
        local c = tooth * pitch
        -- From the root up the one flank, across the tip and down the other.
        if rf < from then points[#points + 1] = {rf * math.cos(c - flank[1].t), rf * math.sin(c - flank[1].t)} end
        for i = 1, #flank do
            local p = flank[i]
            points[#points + 1] = {p.r * math.cos(c - p.t), p.r * math.sin(c - p.t)}
        end
        local tip = flank[#flank].t
        for i = 1, 3 do
            local t = -tip + 2 * tip * i / 4
            points[#points + 1] = {ra * math.cos(c + t), ra * math.sin(c + t)}
        end
        for i = #flank, 1, -1 do
            local p = flank[i]
            points[#points + 1] = {p.r * math.cos(c + p.t), p.r * math.sin(c + p.t)}
        end
        if rf < from then points[#points + 1] = {rf * math.cos(c + flank[1].t), rf * math.sin(c + flank[1].t)} end
        -- Along the root to the next tooth.
        local gap_from, gap_to = c + flank[1].t, c + pitch - flank[1].t
        for i = 1, 2 do
            local t = gap_from + (gap_to - gap_from) * i / 3
            points[#points + 1] = {rf * math.cos(t), rf * math.sin(t)}
        end
    end
    return points
end

--- The gear as a sketch about its axis: v has m, z, angle, x, width, bore and view.
function gear.sketch(v)
    local why = gear.check(v.m, v.z, v.angle, v.x)
    if why then error(why, 0) end
    local g = gear.sizes(v.m, v.z, v.angle, v.x)
    local s = sketch.new()
    local ra, r = g.da / 2, g.d / 2
    if v.view == "Front" then
        s:poly(profile(g), {closed = true})
        s:circle(0, 0, r, "center")
        if v.bore > 0 then s:circle(0, 0, v.bore / 2) end
        s:line(-ra - 3, 0, ra + 3, 0, "center")
        s:line(0, -ra - 3, 0, ra + 3, "center")
    elseif v.view == "Simple" then
        s:circle(0, 0, ra)
        s:circle(0, 0, r, "center")
        s:circle(0, 0, g.df / 2, "thin")
        if v.bore > 0 then s:circle(0, 0, v.bore / 2) end
        s:line(-ra - 3, 0, ra + 3, 0, "center")
        s:line(0, -ra - 3, 0, ra + 3, "center")
    else
        local b = v.width
        if not (b > 0) then error("the face width must be more than 0", 0) end
        s:rectangle(-b / 2, -ra, b / 2, ra)
        s:line(-b / 2 - 2, r, b / 2 + 2, r, "center")
        s:line(-b / 2 - 2, -r, b / 2 + 2, -r, "center")
        s:line(-b / 2, g.df / 2, b / 2, g.df / 2, "thin")
        s:line(-b / 2, -g.df / 2, b / 2, -g.df / 2, "thin")
        if v.bore > 0 then
            s:line(-b / 2, v.bore / 2, b / 2, v.bore / 2, "hidden")
            s:line(-b / 2, -v.bore / 2, b / 2, -v.bore / 2, "hidden")
        end
        s:line(-b / 2 - 3, 0, b / 2 + 3, 0, "center")
    end
    s:hidden("NAME", "Spur gear m" .. items.number(v.m) .. " z" .. items.number(v.z))
    s:hidden("MATERIAL", v.material or "")
    s:hidden("MODULE", items.number(v.m))
    s:hidden("TEETH", items.number(v.z))
    return s, g
end

local DATA = {{tag = "WHAT", heading = "Spur gear"}, {tag = "SIGN", heading = ""}, {tag = "VALUE", heading = ""}}

--- The data table for a gear.
function gear.table(g, height)
    local n = items.number
    local function mm(value) return string.format("%.3f", value) end
    local rows = {
        {WHAT = "Module", SIGN = "m", VALUE = n(g.m)},
        {WHAT = "Number of teeth", SIGN = "z", VALUE = n(g.z)},
        {WHAT = "Pressure angle", SIGN = "", VALUE = n(g.angle) .. "%%d"},
        {WHAT = "Profile shift", SIGN = "x", VALUE = n(g.x)},
        {WHAT = "Pitch diameter", SIGN = "d", VALUE = mm(g.d)},
        {WHAT = "Tip diameter", SIGN = "da", VALUE = mm(g.da)},
        {WHAT = "Root diameter", SIGN = "df", VALUE = mm(g.df)},
        {WHAT = "Base diameter", SIGN = "db", VALUE = mm(g.db)},
        {WHAT = "Span over " .. g.k .. " teeth", SIGN = "Wk", VALUE = mm(g.wk)},
    }
    return grid.draw(DATA, rows, height)
end

local last = {m = 2, z = 30, angle = 20, x = 0, width = 20, bore = 20, view = "Front", material = "Steel 42CrMo4", data = true, height = 2.5}

function gear.command()
    local v = ask.form("Spur Gear", {
        {key = "m", label = "Module", type = "number", default = last.m},
        {key = "z", label = "Number of teeth", type = "number", default = last.z},
        {key = "angle", label = "Pressure angle", type = "number", default = last.angle},
        {key = "x", label = "Profile shift", type = "number", default = last.x},
        {key = "width", label = "Face width", type = "number", default = last.width},
        {key = "bore", label = "Bore, 0 for none", type = "number", default = last.bore},
        {key = "view", label = "View", type = "choice", choices = {"Front", "Simple", "Side"}, default = last.view},
        {key = "material", label = "Material", default = last.material},
        {key = "data", label = "Data table", type = "check", default = last.data},
        {key = "height", label = "Text height of the table", type = "number", default = last.height},
    }, function(values) return gear.sketch(values):drawing("GEAR") end)
    if not v then return end
    local why, note = gear.check(v.m, v.z, v.angle, v.x)
    if why then cad.echo(why) return end
    if v.bore < 0 or v.bore >= gear.sizes(v.m, v.z, v.angle, v.x).df - 2 * v.m then
        cad.echo("The bore must leave a rim under the teeth.")
        return
    end
    last = v
    local s, g = gear.sketch(v)
    local d = s:drawing("GEAR_M" .. items.number(v.m) .. "_Z" .. items.number(v.z) .. "_" .. v.view:upper())
    local at = ask.point("Specify the middle of the gear", {preview = d})
    if not at then return end
    cad.place(d, at)
    if note then cad.echo(note) end
    cad.echo("Pitch diameter " .. string.format("%.3f", g.d) .. ", tip " .. string.format("%.3f", g.da) .. ", span over " .. g.k ..
                 " teeth " .. string.format("%.3f", g.wk) .. ".")
    if v.data then
        local t = gear.table(g, v.height):drawing("GEARDATA")
        local corner = ask.point("Specify the upper left corner of the data table", {preview = t})
        if corner then cad.place(t, corner) end
    end
end

return gear
