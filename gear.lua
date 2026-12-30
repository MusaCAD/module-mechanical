-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SPURGEAR: a spur gear with outside or inside teeth, or a rack, from its module and number of teeth,
-- with the involute teeth drawn, or seen from the side; and its data table, with the span
-- measurement for checking a gear with outside teeth.

local grid = require "grid"
local items = require "items"
local session = require "session"
local sketch = require "sketch"

local gear = {}

local function inv(a) return math.tan(a) - a end

gear.TYPES = {"External", "Internal", "Rack"}

--- The sizes of a gear: module m, teeth z, pressure angle in degrees, profile shift x, and whether
--- its teeth are inside.
function gear.sizes(m, z, angle, x, inside)
    local a = math.rad(angle)
    local g = {m = m, z = z, angle = angle, x = x or 0, inside = inside}
    g.d = m * z
    g.db = g.d * math.cos(a)
    g.da = g.d + 2 * m * (1 + g.x)
    g.df = g.d - 2 * m * (1.25 - g.x)
    if inside then g.da, g.df = g.d - 2 * m * (1 - g.x), g.d + 2 * m * (1.25 + g.x) end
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

--- Why these sizes make no gear with inside teeth, or nil.
function gear.check_inside(m, z, angle, x)
    local why = gear.check(m, 30, angle, 0)
    if why then return why end
    if not (z >= 20 and z <= 400 and z == math.floor(z)) then return "A gear with inside teeth has from 20 to 400 of them." end
    local g = gear.sizes(m, z, angle, x, true)
    if g.da < g.db then
        return nil, "The tips reach inside the base circle, where there is no involute: the drawing shows them straight there."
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

-- What the drawings of all types keep for the parts list.
local function label(s, name, v)
    s:hidden("NAME", name .. " m" .. items.number(v.m) .. " z" .. items.number(v.z))
    s:hidden("MATERIAL", v.material or "")
    s:hidden("MODULE", items.number(v.m))
    s:hidden("TEETH", items.number(v.z))
end

-- A gear with inside teeth: the spaces between them have the shape of outside teeth.
local function internal(v)
    local why = gear.check_inside(v.m, v.z, v.pressure, v.x)
    if why then error(why, 0) end
    local g = gear.sizes(v.m, v.z, v.pressure, v.x, true)
    local outside = v.rim > 0 and v.rim or g.df + 6 * v.m
    if outside <= g.df + v.m then error("The ring must be wider than its teeth are deep: more than " .. items.number(g.df + v.m), 0) end
    local s, ro, r = sketch.new(), outside / 2, g.d / 2
    if v.view == "Side" then -- cut through its axis; the teeth are not hatched
        local b = v.width
        if not (b > 0) then error("the face width must be more than 0", 0) end
        for _, side in ipairs({1, -1}) do
            local ring = {{-b / 2, side * g.df / 2}, {b / 2, side * g.df / 2}, {b / 2, side * ro}, {-b / 2, side * ro}}
            s:poly(ring, {closed = true})
            s:hatch({ring}, math.max(0.1, v.m / 3), 0)
            s:poly({{-b / 2, side * g.df / 2}, {-b / 2, side * g.da / 2}, {b / 2, side * g.da / 2}, {b / 2, side * g.df / 2}})
            s:line(-b / 2 - 2, side * r, b / 2 + 2, side * r, "center")
        end
        s:line(-b / 2 - 3, 0, b / 2 + 3, 0, "center")
    else
        if v.view == "Front" then
            s:poly(profile({z = g.z, x = g.x, angle = g.angle, db = g.db, da = g.df, df = g.da}), {closed = true})
        else
            s:circle(0, 0, g.da / 2)
            s:circle(0, 0, g.df / 2, "thin")
        end
        s:circle(0, 0, r, "center")
        s:circle(0, 0, ro)
        s:line(-ro - 3, 0, ro + 3, 0, "center")
        s:line(0, -ro - 3, 0, ro + 3, "center")
    end
    label(s, "Internal gear", v)
    return s, g
end

-- A rack, its pitch line on y = 0 from x = 0, with whole teeth.
local function rack(v)
    local why = gear.check(v.m, 30, v.pressure, 0)
    if why then error(why, 0) end
    if not (v.z >= 1 and v.z <= 400 and v.z == math.floor(v.z)) then error("A rack has from 1 to 400 teeth.", 0) end
    local m, pitch, lean = v.m, math.pi * v.m, math.tan(math.rad(v.pressure))
    local g = {m = m, z = v.z, angle = v.pressure, x = 0, rack = true, length = v.z * pitch}
    local s, foot, back = sketch.new(), -1.25 * m, -(v.rim > 0 and v.rim or 5 * m)
    if back >= foot - 0.5 * m then error("The rack must be thicker below its pitch line than its teeth are deep: more than " .. items.number(1.75 * m), 0) end
    if v.view == "Side" then
        local b = v.width
        if not (b > 0) then error("the face width must be more than 0", 0) end
        s:rectangle(-b / 2, back, b / 2, m)
        s:line(-b / 2, foot, b / 2, foot, "thin")
        s:line(-b / 2 - 2, 0, b / 2 + 2, 0, "center")
    else
        local points = {{0, back}, {0, foot}}
        if v.view == "Front" then
            for i = 0, v.z - 1 do
                local x = (i + 0.5) * pitch
                for _, p in ipairs({{-pitch / 4 + foot * lean, foot}, {-pitch / 4 + m * lean, m}, {pitch / 4 - m * lean, m}, {pitch / 4 - foot * lean, foot}}) do
                    points[#points + 1] = {x + p[1], p[2]}
                end
            end
            points[#points + 1] = {g.length, foot}
            points[#points + 1] = {g.length, back}
        else
            points = {{0, back}, {0, m}, {g.length, m}, {g.length, back}}
            s:line(0, foot, g.length, foot, "thin")
        end
        s:poly(points, {closed = true})
        s:line(-2, 0, g.length + 2, 0, "center")
    end
    label(s, "Rack", v)
    return s, g
end

--- The gear as a sketch about its axis: v has m, z, pressure, x, width, bore, view, and for the other
--- types `type` and the outside diameter of the ring or the thickness of the rack, `rim`.
function gear.sketch(v)
    if v.type == "Internal" then return internal(v) elseif v.type == "Rack" then return rack(v) end
    local why = gear.check(v.m, v.z, v.pressure, v.x)
    if why then error(why, 0) end
    local g = gear.sizes(v.m, v.z, v.pressure, v.x)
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
    label(s, "Spur gear", v)
    return s, g
end


--- The data table for a gear.
function gear.table(g, height)
    local n = items.number
    local function mm(value) return string.format("%.3f", value or 0) end
    local rows = {
        {WHAT = "Module", SIGN = "m", VALUE = n(g.m)},
        {WHAT = "Number of teeth", SIGN = "z", VALUE = n(g.z)},
        {WHAT = "Pressure angle", SIGN = "", VALUE = n(g.angle) .. "%%d"},
        {WHAT = "Profile shift", SIGN = "x", VALUE = n(g.x)},
        {WHAT = "Pitch diameter", SIGN = "d", VALUE = mm(g.d)},
        {WHAT = "Tip diameter", SIGN = "da", VALUE = mm(g.da)},
        {WHAT = "Root diameter", SIGN = "df", VALUE = mm(g.df)},
        {WHAT = "Base diameter", SIGN = "db", VALUE = mm(g.db)},
        {WHAT = "Span over " .. (g.k or 0) .. " teeth", SIGN = "Wk", VALUE = mm(g.wk)},
    }
    if g.rack then
        rows = {rows[1], rows[2], rows[3], {WHAT = "Pitch", SIGN = "p", VALUE = mm(math.pi * g.m)}, {WHAT = "Length of the teeth", SIGN = "", VALUE = mm(g.length)},
                {WHAT = "Tooth height", SIGN = "h", VALUE = mm(2.25 * g.m)}}
    elseif g.inside then
        table.remove(rows) -- no span can be measured over inside teeth
    end
    local heading = g.rack and "Rack" or g.inside and "Internal gear" or "Spur gear"
    return grid.draw({{tag = "WHAT", heading = heading}, {tag = "SIGN", heading = ""}, {tag = "VALUE", heading = ""}}, rows, height)
end

local last = {m = 2, z = 30, pressure = 20, x = 0, width = 20, bore = 20, view = "Front", material = "Steel 42CrMo4", data = true, height = 2.5,
              type = "External", rim = 0}

function gear.command()
    local function fields(v)
        local list = {
            {key = "m", label = "Module", type = "number", default = last.m},
            {key = "z", label = "Number of teeth", type = "number", default = last.z},
            {key = "pressure", label = "Pressure angle", type = "number", default = last.pressure},
            {key = "x", label = "Profile shift", type = "number", default = last.x},
            {key = "width", label = "Face width", type = "number", default = last.width},
            {key = "bore", label = "Bore, 0 for none", type = "number", default = last.bore},
            {key = "view", label = "View", type = "choice", choices = {"Front", "Simple", "Side"}, default = last.view},
            {key = "material", label = "Material", default = last.material},
            {key = "data", label = "Data table", type = "check", default = last.data},
            {key = "height", label = "Text height of the table", type = "number", default = last.height},
        }
        if v.type ~= "External" then
            table.insert(list, 7, {key = "rim", label = v.type == "Rack" and "Thickness of the rack" or "Outside of the ring", type = "number", default = last.rim})
        end
        return list
    end
    local function words(g)
        if g.rack then
            return "The teeth are " .. string.format("%.3f", g.length) .. " mm long, " .. string.format("%.3f", math.pi * g.m) .. " from one to the next."
        elseif g.inside then
            return string.format("Pitch diameter %.3f, tip %.3f, root %.3f.", g.d, g.da, g.df)
        end
        return "Pitch diameter " .. string.format("%.3f", g.d) .. ", tip " .. string.format("%.3f", g.da) .. ", span over " .. g.k .. " teeth " ..
                   string.format("%.3f", g.wk) .. "."
    end
    -- Why the gear cannot be made, or a note on it.
    local function check(v)
        if v.type == "External" then return gear.check(v.m, v.z, v.pressure, v.x) end
        if v.type == "Internal" then return gear.check_inside(v.m, v.z, v.pressure, v.x) end
    end
    local v = session.form("Spur Gear", {{key = "type", label = "Teeth", choices = gear.TYPES, default = last.type}}, fields, function(values)
        values.rim = values.rim or 0
        local why, note = check(values)
        if why then error(why, 0) end
        local s, g = gear.sketch(values)
        return s:drawing("GEAR"), words(g) .. (note and "\n" .. note or "")
    end)
    if not v then return end
    v.rim = v.rim or 0
    local why, note = check(v)
    if why then cad.echo(why) return end
    if v.type ~= "External" then
        local ok, message = pcall(gear.sketch, v)
        if not ok then cad.echo(message) return end
    elseif v.bore < 0 or v.bore >= gear.sizes(v.m, v.z, v.pressure, v.x).df - 2 * v.m then
        cad.echo("The bore must leave a rim under the teeth.")
        return
    end
    last = v
    local s, g = gear.sketch(v)
    local d = s:drawing((v.type == "Internal" and "RINGGEAR_M" or v.type == "Rack" and "RACK_M" or "GEAR_M") .. items.number(v.m) .. "_Z" .. items.number(v.z) .. "_" .. v.view:upper())
    local at = ask.point(v.type == "Rack" and "Specify the start of the pitch line" or "Specify the middle of the gear", {preview = d})
    if not at then return end
    cad.place(d, at)
    if note then cad.echo(note) end
    cad.echo(words(g))
    if v.data then
        local t = gear.table(g, v.height):drawing("GEARDATA")
        local corner = ask.point("Specify the upper left corner of the data table", {preview = t})
        if corner then cad.place(t, corner) end
    end
end

return gear
