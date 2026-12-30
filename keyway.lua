-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- KEYWAY: a parallel key and its keyways from ISO 773 for a shaft diameter: the shaft or the hub in
-- section, the keyway seen from above, or the key itself.

local items = require "items"
local sketch = require "sketch"

local keyway = {}

-- By shaft diameter over and up to: key width b, height h, depth in the shaft t1 and in the hub t2.
local KEYS = {
    {6, 8, 2, 2, 1.2, 1}, {8, 10, 3, 3, 1.8, 1.4}, {10, 12, 4, 4, 2.5, 1.8}, {12, 17, 5, 5, 3, 2.3},
    {17, 22, 6, 6, 3.5, 2.8}, {22, 30, 8, 7, 4, 3.3}, {30, 38, 10, 8, 5, 3.3}, {38, 44, 12, 8, 5, 3.3},
    {44, 50, 14, 9, 5.5, 3.8}, {50, 58, 16, 10, 6, 4.3}, {58, 65, 18, 11, 7, 4.4}, {65, 75, 20, 12, 7.5, 4.9},
    {75, 85, 22, 14, 9, 5.4}, {85, 95, 25, 14, 9, 5.4}, {95, 110, 28, 16, 10, 6.4}, {110, 130, 32, 18, 11, 7.4},
    {130, 150, 36, 20, 12, 8.4}, {150, 170, 40, 22, 13, 9.4}, {170, 200, 45, 25, 15, 10.4}, {200, 230, 50, 28, 17, 11.4},
}

--- The key for a shaft diameter: {b, h, t1, t2}; nil and why when there is none.
function keyway.key(d)
    for _, k in ipairs(KEYS) do
        if d > k[1] and d <= k[2] then return {b = k[3], h = k[4], t1 = k[5], t2 = k[6]} end
    end
    return nil, "ISO 773 has keys for shafts over 6 mm and up to 230 mm."
end

--- How much deeper the keyway may be: the tolerance of t1 and t2.
function keyway.depth_tolerance(b) return b <= 6 and 0.1 or b <= 32 and 0.2 or 0.3 end

-- Points around an arc, for the outline of a hatch.
local function arc_points(points, r, from, to, x, y)
    local n = math.max(8, math.ceil(math.abs(to - from) / (math.pi / 36)))
    for i = 0, n do
        local a = from + (to - from) * i / n
        points[#points + 1] = {(x or 0) + r * math.cos(a), (y or 0) + r * math.sin(a)}
    end
    return points
end

local function centre_lines(s, reach)
    s:line(-reach - 2, 0, reach + 2, 0, "center")
    s:line(0, -reach - 2, 0, reach + 2, "center")
end

--- The view as a sketch with the shaft's axis at 0, 0. `v` has the shaft diameter d, the key's
--- length, the hub's outside diameter and the view.
function keyway.sketch(v)
    local k, why = keyway.key(v.d)
    if not k then error(why, 0) end
    local r, half = v.d / 2, k.b / 2
    local s = sketch.new()
    if v.view == "Shaft" then
        -- The shaft in section, with the keyway at the top.
        local edge = math.sqrt(r * r - half * half)
        local floor = r - k.t1
        local from = math.atan(edge, half)
        local outline = {{half, edge}, {half, floor}, {-half, floor}, {-half, edge}}
        arc_points(outline, r, math.pi - from, 2 * math.pi + from)
        s:poly(outline, {closed = true})
        s:hatch({outline}, 1, 0)
        centre_lines(s, r)
    elseif v.view == "Hub" then
        local outside = v.hub / 2
        if not (outside > r + k.t2 + 1) then error("the hub must be wider than the bore and its keyway", 0) end
        local edge = math.sqrt(r * r - half * half)
        local roof = r + k.t2
        local from = math.atan(edge, half)
        -- Over the keyway, then from its right edge the long way round to its left edge.
        local bore = {{-half, edge}, {-half, roof}, {half, roof}, {half, edge}}
        arc_points(bore, r, from, math.pi - from - 2 * math.pi)
        local ring = arc_points({}, outside, 0, 2 * math.pi)
        s:circle(0, 0, outside)
        s:poly(bore, {closed = true})
        s:hatch({ring, bore}, 1, 0)
        centre_lines(s, outside)
    elseif v.view == "Slot" or v.view == "Key" then
        -- From above: round ends, as a key of form A and the slot milled for it.
        local l = v.length
        if not (l and l > k.b) then error("the key must be longer than it is wide", 0) end
        local x = l / 2 - half
        s:poly({{-x, half}, {x, half}, {x, -half}, {-x, -half}}, {closed = true, bulges = {0, -1, 0, -1}})
        s:line(-l / 2 - 2, 0, l / 2 + 2, 0, "center")
        if v.view == "Key" then s:line(-x, -half - 2, -x, half + 2, "center") s:line(x, -half - 2, x, half + 2, "center") end
    else
        error("the view is Shaft, Hub, Slot or Key", 0)
    end
    local size = items.number(k.b) .. " x " .. items.number(k.h)
    if v.view == "Key" then
        s:hidden("NAME", "Parallel key A " .. size .. " x " .. items.number(v.length))
        s:hidden("STANDARD", "ISO 773 - A " .. size .. " x " .. items.number(v.length))
        s:hidden("MATERIAL", v.material or "")
    else
        local depth = v.view == "Hub" and k.t2 or k.t1
        s:hidden("KEYWAY", items.number(k.b) .. (v.view == "Hub" and " JS9" or " N9") .. ", depth " .. items.number(depth) ..
                     " +" .. items.number(keyway.depth_tolerance(k.b)))
    end
    s:hidden("SHAFT", items.number(v.d))
    return s, k
end

local last = {d = 40, view = "Shaft", length = 50, hub = 80, material = "Steel C45"}

local function words(v, k)
    return "Shaft " .. items.number(v.d) .. ": key " .. items.number(k.b) .. " x " .. items.number(k.h) .. ", keyway in the shaft " ..
               items.number(k.t1) .. " deep, in the hub " .. items.number(k.t2) .. " deep. Widths N9 in the shaft and JS9 in the hub, or P9 in both for a tight key."
end

function keyway.command()
    local v = ask.form("Key and Keyway", {
        {key = "d", label = "Shaft diameter", type = "number", default = last.d},
        {key = "view", label = "Draw", type = "choice", choices = {"Shaft", "Hub", "Slot", "Key"}, default = last.view},
        {key = "length", label = "Key length", type = "number", default = last.length},
        {key = "hub", label = "Hub outside diameter", type = "number", default = last.hub},
        {key = "material", label = "Key material", default = last.material},
        {key = "angle", label = "Angle", type = "number", default = 0},
    }, function(values)
        local s, k = keyway.sketch(values)
        return s:drawing("KEYWAY_" .. values.view:upper(), {angle = math.rad(values.angle)}), words(values, k)
    end)
    if not v then return end
    local k, why = keyway.key(v.d)
    if not k then cad.echo(why) return end
    local ok, err = pcall(keyway.sketch, v)
    if not ok then cad.echo(err) return end
    last = v
    local prefix = v.view == "Key" and "PART_ISO773_" .. items.number(k.b) .. "x" .. items.number(k.h) .. "x" .. items.number(v.length)
        or "KEYWAY_" .. v.view:upper()
    local d = keyway.sketch(v):drawing(prefix, {angle = math.rad(v.angle)})
    local at = ask.point(v.view == "Key" and "Specify the middle of the key" or "Specify the middle of the shaft", {preview = d})
    if not at then return end
    cad.place(d, at)
    cad.echo(words(v, k))
end

return keyway
