-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SPROCKET: a wheel for a roller chain of ISO 606, with its teeth drawn, simplified or in section,
-- and its data.

local grid = require "grid"
local items = require "items"
local sketch = require "sketch"
local wheel = require "wheel"
local n = items.number

local sprocket = {}

-- By the chain's number: pitch, roller diameter, width between the inner plates, distance between
-- the strands and height of the inner plates.
local CHAINS = {
    ["05B"] = {8, 5, 3, 5.64, 7.11}, ["06B"] = {9.525, 6.35, 5.72, 10.24, 8.26}, ["08A"] = {12.7, 7.95, 7.85, 14.38, 12.07},
    ["08B"] = {12.7, 8.51, 7.75, 13.92, 11.81}, ["10A"] = {15.875, 10.16, 9.4, 18.11, 15.09}, ["10B"] = {15.875, 10.16, 9.65, 16.59, 14.73},
    ["12A"] = {19.05, 11.91, 12.57, 22.78, 18.08}, ["12B"] = {19.05, 12.07, 11.68, 19.46, 16.13}, ["16A"] = {25.4, 15.88, 15.75, 29.29, 24.13},
    ["16B"] = {25.4, 15.88, 17.02, 31.88, 21.08}, ["20A"] = {31.75, 19.05, 18.9, 35.76, 30.18}, ["20B"] = {31.75, 19.05, 19.56, 36.45, 26.42},
    ["24A"] = {38.1, 22.23, 25.22, 45.44, 36.2}, ["24B"] = {38.1, 25.4, 25.4, 48.36, 33.4}, ["28A"] = {44.45, 25.4, 25.22, 48.87, 42.24},
    ["28B"] = {44.45, 27.94, 30.99, 59.56, 37.08}, ["32A"] = {50.8, 28.58, 31.55, 58.55, 48.26}, ["32B"] = {50.8, 29.21, 30.99, 58.55, 42.29},
}
sprocket.CHAINS = {"05B", "06B", "08A", "08B", "10A", "10B", "12A", "12B", "16A", "16B", "20A", "20B", "24A", "24B", "28A", "28B", "32A", "32B"}

--- The sizes of a wheel; nil and why when there is none.
function sprocket.sizes(chain, z, strands)
    local c = CHAINS[chain]
    if not c then return nil, tostring(chain) .. " is not a chain of ISO 606." end
    if not (z >= 9 and z <= 150 and z == math.floor(z)) then return nil, "ISO 606 has wheels from 9 to 150 teeth." end
    if not (strands >= 1 and strands <= 3 and strands == math.floor(strands)) then return nil, "A chain has 1, 2 or 3 strands here." end
    local g = {chain = chain, z = z, strands = strands, p = c[1], roller = c[2], inner = c[3], apart = c[4], plate = c[5]}
    g.d = g.p / math.sin(math.pi / z)
    g.df = g.d - g.roller
    -- The tip is in the middle of what the standard allows.
    g.da_low, g.da_high = g.d + g.p * (1 - 1.6 / z) - g.roller, g.d + 1.25 * g.p - g.roller
    g.da = (g.da_low + g.da_high) / 2
    -- The shortest and so the most open tooth gap of the standard.
    g.ri, g.re, g.angle = 0.505 * g.roller, 0.12 * g.roller * (z + 2), math.rad(140 - 90 / z)
    local thin = g.p <= 12.7
    g.width = g.inner * (strands == 1 and (thin and 0.93 or 0.95) or (thin and 0.91 or 0.93))
    g.hub = g.p / math.tan(math.pi / z) - 1.04 * g.plate - 0.76 -- no hub may be larger, or the chain rides on it
    return g
end

-- The outline of all teeth: a round seat for each roller, a round flank on both sides of it and the
-- tip circle between.
local function teeth(g)
    local r, ra = g.d / 2, g.da / 2
    local half = g.angle / 2
    -- One gap about the x axis: where the seat meets the flank, and the flank the tip circle.
    local ux, uy = -math.cos(half), math.sin(half)
    local sx, sy = r + g.ri * ux, g.ri * uy
    local fx, fy = r + (g.ri + g.re) * ux, (g.ri + g.re) * uy
    local far = math.sqrt(fx * fx + fy * fy)
    local a = (ra * ra - g.re * g.re + far * far) / (2 * far)
    local h2 = ra * ra - a * a
    if h2 <= 0 then error("This wheel's teeth come to a point.", 0) end
    local h = math.sqrt(h2)
    local tx, ty = (a * fx + h * fy) / far, (a * fy - h * fx) / far
    local tip = math.atan(ty, tx) -- half the gap at the tip circle
    if tip >= math.pi / g.z then error("This wheel's teeth come to a point.", 0) end
    local flank = math.abs((math.atan(ty - fy, tx - fx) - math.atan(sy - fy, sx - fx) + math.pi) % (2 * math.pi) - math.pi)
    local points, bulges = {}, {}
    local function add(x, y, turn, bulge)
        points[#points + 1] = {x * math.cos(turn) - y * math.sin(turn), x * math.sin(turn) + y * math.cos(turn)}
        bulges[#bulges + 1] = bulge
    end
    local step = 2 * math.pi / g.z
    for i = 0, g.z - 1 do
        local turn = i * step
        add(tx, -ty, turn, math.tan(flank / 4)) -- in along the flank
        add(sx, -sy, turn, -math.tan(g.angle / 4)) -- round the roller
        add(sx, sy, turn, math.tan(flank / 4)) -- out again
        add(tx, ty, turn, math.tan((step - 2 * tip) / 4)) -- over the tip
    end
    return points, bulges
end

--- The wheel as a sketch about its axis; from the side its first row of teeth begins at x = 0.
function sprocket.sketch(v)
    local g, why = sprocket.sizes(v.chain, v.teeth, v.strands)
    if not g then error(why, 0) end
    local s = sketch.new()
    if v.bore < 0 or v.bore >= g.df - g.p / 2 then error("The bore must leave a rim under the teeth.", 0) end
    if v.view == "Section" then
        local half, ra, rf, x0 = g.width / 2, g.da / 2, g.df / 2, 0
        local long = g.width + (g.strands - 1) * g.apart
        local hub_long = math.max(v.hub_length, long)
        local hub = v.hub > v.bore and math.min(v.hub, g.df) / 2 or 0
        local slant, rise = 0.13 * g.p, 0.5 * g.p -- the teeth get thinner towards the tip
        local low = v.bore / 2
        -- The body up to the root, with the grooves between the strands, then each row of teeth.
        local neck = math.max(low + 1, math.min(rf, g.hub / 2))
        local body = {{x0, low}, {x0, rf}}
        for i = 1, g.strands do
            local x = (i - 1) * g.apart
            if i > 1 then
                body[#body + 1] = {x, neck}
                body[#body + 1] = {x, rf}
            end
            body[#body + 1] = {x + g.width, rf}
            if i < g.strands then body[#body + 1] = {x + g.width, neck} end
        end
        if hub > 0 and hub_long > long then
            body[#body + 1] = {long, hub}
            body[#body + 1] = {hub_long, hub}
        end
        body[#body + 1] = {body[#body][1], low}
        wheel.section(s, body, low > 0 and {{0, low}, {body[#body][1], low}} or {}, math.max(0.1, g.da / 100))
        for i = 1, g.strands do -- a tooth is not hatched
            local x = (i - 1) * g.apart
            for _, side in ipairs({1, -1}) do
                s:poly({{x, side * rf}, {x, side * (ra - rise)}, {x + slant, side * ra}, {x + g.width - slant, side * ra},
                        {x + g.width, side * (ra - rise)}, {x + g.width, side * rf}})
            end
            for _, y in ipairs({g.d / 2, -g.d / 2}) do s:line(x - 2, y, x + g.width + 2, y, "center") end
        end
        s:line(-3, 0, math.max(long, hub_long) + 3, 0, "center")
    else
        if v.view == "Front" then
            local points, bulges = teeth(g)
            s:poly(points, {closed = true, bulges = bulges})
        else
            s:circle(0, 0, g.da / 2)
            s:circle(0, 0, g.df / 2, "thin")
        end
        s:circle(0, 0, g.d / 2, "center")
        if v.hub > v.bore then s:circle(0, 0, v.hub / 2) end
        if v.bore > 0 then s:circle(0, 0, v.bore / 2) end
        wheel.cross(s, g.da / 2)
    end
    local name = "Sprocket " .. g.chain .. "-" .. n(g.strands) .. " z" .. n(g.z)
    s:hidden("NAME", name)
    s:hidden("STANDARD", "ISO 606")
    s:hidden("MATERIAL", v.material or "")
    s:hidden("CHAIN", g.chain .. "-" .. n(g.strands))
    s:hidden("TEETH", n(g.z))
    return s, g, name
end

local DATA = {{tag = "WHAT", heading = "Sprocket"}, {tag = "SIGN", heading = ""}, {tag = "VALUE", heading = ""}}

function sprocket.table(g, height)
    local function mm(x) return string.format("%.2f", x) end
    return (grid.draw(DATA, {
        {WHAT = "Chain ISO 606", SIGN = "", VALUE = g.chain .. "-" .. n(g.strands)},
        {WHAT = "Number of teeth", SIGN = "z", VALUE = n(g.z)},
        {WHAT = "Pitch", SIGN = "p", VALUE = n(g.p)},
        {WHAT = "Roller diameter", SIGN = "d1", VALUE = n(g.roller)},
        {WHAT = "Pitch diameter", SIGN = "d", VALUE = mm(g.d)},
        {WHAT = "Tip diameter", SIGN = "da", VALUE = mm(g.da)},
        {WHAT = "Root diameter", SIGN = "df", VALUE = mm(g.df)},
        {WHAT = "Tooth width", SIGN = "bf1", VALUE = mm(g.width)},
    }, height))
end

local last = {chain = "08B", teeth = 19, strands = 1, view = "Front", bore = 20, hub = 50, hub_length = 28, material = "Steel C45", data = false, height = 2.5}

local function words(v, g, name)
    return string.format("%s: pitch diameter %.2f, tip %.2f (from %.2f to %.2f is allowed), root %.2f.", name, g.d, g.da, g.da_low, g.da_high, g.df) ..
               (v.hub > g.hub and string.format("\nThe chain's plates touch a hub larger than %.1f.", g.hub) or "")
end

function sprocket.command()
    local function drawing(values)
        local s, g, name = sprocket.sketch(values)
        return s:drawing("SPROCKET_" .. values.chain .. "_Z" .. n(values.teeth) .. "_" .. values.view:upper()), words(values, g, name)
    end
    local v = ask.form("Sprocket", {
        {key = "chain", label = "Chain", type = "choice", choices = sprocket.CHAINS, default = last.chain},
        {key = "teeth", label = "Number of teeth", type = "number", default = last.teeth},
        {key = "strands", label = "Strands", type = "number", default = last.strands},
        {key = "view", label = "View", type = "choice", choices = {"Front", "Simple", "Section"}, default = last.view},
        {key = "bore", label = "Bore, 0 for none", type = "number", default = last.bore},
        {key = "hub", label = "Hub diameter, 0 for none", type = "number", default = last.hub},
        {key = "hub_length", label = "Length with the hub", type = "number", default = last.hub_length},
        {key = "material", label = "Material", default = last.material},
        {key = "data", label = "Data table", type = "check", default = last.data},
        {key = "height", label = "Text height of the table", type = "number", default = last.height},
    }, drawing)
    if not v then return end
    local ok, s, g, name = pcall(sprocket.sketch, v)
    if not ok then cad.echo(s) return end
    last = v
    local d = drawing(v)
    local at = ask.point(v.view == "Section" and "Specify the axis at the face of the teeth" or "Specify the middle of the sprocket", {preview = d})
    if not at then return end
    cad.place(d, at)
    for line in words(v, g, name):gmatch("[^\n]+") do cad.echo(line) end
    if v.data then
        local t = sprocket.table(g, v.height):drawing("SPROCKETDATA")
        local corner = ask.point("Specify the upper left corner of the data table", {preview = t})
        if corner then cad.place(t, corner) end
    end
end

return sprocket
