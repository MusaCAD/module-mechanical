-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SHAFTBREAK: a long shaft, tube or bar with a piece left out: the curved ends of the break, and
-- the lines between them taken away.

local clip = require "clip"
local items = require "items"
local pick = require "pick"
local sketch = require "sketch"

local last = {kind = "Shaft", diameter = 30, inside = 20, cut = true}

-- One end of the break at x = 0, its material on the side `way` (-1 left, 1 right).
local function ending(s, v, x, way)
    local r = v.diameter / 2
    if not (r > 0) then error("The diameter must be more than 0.", 0) end
    if v.kind == "Bar" then -- a flat or square bar: a zigzag
        local z = 0.15 * v.diameter
        s:poly({{x, r}, {x, 0.25 * r}, {x + z / 2, 0.12 * r}, {x - z / 2, -0.12 * r}, {x, -0.25 * r}, {x, -r}}, {style = "thin"})
        return
    end
    -- The same S on both ends, as one piece broke off the other. Its mirror image over half of it
    -- closes the eye where the cut end is seen: below on the left end, above on the right one.
    local bow = 0.32
    s:poly({{x, r}, {x, 0}, {x, -r}}, {bulges = {bow, -bow, 0}})
    local from, to = way > 0 and 0 or -r, way > 0 and r or 0
    s:poly({{x, from}, {x, to}}, {bulges = {way * bow, 0}})
end

local function eye(s, v, x, way)
    -- The hatched eye: between the S and its mirror image, in the half where the cut end is seen.
    local r, bow = v.diameter / 2, 0.32
    local low, high = way > 0 and 0 or -r, way > 0 and r or 0
    local function arc(points, side, from, to)
        local n, half = 16, (high - low) / 2
        local angle = 4 * math.atan(bow)
        local radius = half / math.sin(angle / 2)
        local back = radius * math.cos(angle / 2)
        for i = 0, n do
            local a = -angle / 2 + angle * i / n
            local y = (low + high) / 2 + radius * math.sin(a) * (to > from and 1 or -1)
            points[#points + 1] = {x + side * (radius * math.cos(a) - back), y}
        end
    end
    local loop = {}
    arc(loop, 1, 0, 1)
    arc(loop, -1, 1, 0)
    if v.kind == "Tube" then
        local k = v.inside / v.diameter
        local hole = {}
        local middle = (low + high) / 2
        for i, p in ipairs(loop) do hole[i] = {x + (p[1] - x) * k, middle + (p[2] - middle) * k} end
        s:poly(hole, {closed = true})
        s:hatch({loop, hole}, math.max(0.1, v.diameter / 40), 0)
    else
        s:hatch({loop}, math.max(0.1, v.diameter / 40), 0)
    end
end

local function draw(v, gap)
    if v.kind == "Tube" and not (v.inside > 0 and v.inside < v.diameter) then error("The inside diameter must be less than the outside one.", 0) end
    local s = sketch.new()
    ending(s, v, 0, -1)
    ending(s, v, gap, 1)
    if v.kind ~= "Bar" then
        eye(s, v, 0, -1)
        eye(s, v, gap, 1)
    end
    s:hidden("DIAMETER", items.number(v.diameter))
    s:hidden("KIND", v.kind)
    return s
end

return function()
    local a = ask.point("Specify where the break starts, on the axis")
    if not a then return end
    local b = ask.point("Specify where it ends, on the axis", {from = a})
    if not b then return end
    local ux, uy, gap = pick.way(a, b)
    if not ux then return end
    local v = ask.form("Break", {
        {key = "kind", label = "Part", type = "choice", choices = {"Shaft", "Tube", "Bar"}, default = last.kind},
        {key = "diameter", label = "Diameter or height", type = "number", default = last.diameter},
        {key = "inside", label = "Inside diameter of a tube", type = "number", default = last.inside},
        {key = "cut", label = "Take away the lines between", type = "check", default = last.cut},
    }, function(values) return draw(values, math.max(gap, 0.3 * values.diameter)):drawing("SHAFTBREAK") end)
    if not v then return end
    local ok, s = pcall(draw, v, gap)
    if not ok then cad.echo(s) return end
    last = v

    local uncut = 0
    if v.cut then
        local drawing = cad.current()
        local r = v.diameter / 2 * 1.02
        local function corner(x, y) return {x = a.x + x * ux - y * uy, y = a.y + x * uy + y * ux} end
        local box = clip.region({kind = "polyline", points = {corner(0, -r), corner(gap, -r), corner(gap, r), corner(0, r)}})
        local d, old = cad.drawing(), {}
        for _, o in ipairs(drawing:objects()) do
            local fine, low, high = pcall(o.bounds, o)
            if o.space == drawing:space() and fine and low and low.x < box.high[1] and high.x > box.low[1] and
                low.y < box.high[2] and high.y > box.low[2] then
                local pieces, keep, gone = clip.pieces(o.geometry), {}, false
                for _, p in ipairs(pieces or {}) do
                    for _, c in ipairs(clip.cut(p, box)) do
                        if c[2] == "in" then gone = true else keep[#keep + 1] = c[1] end
                    end
                end
                if gone then
                    old[#old + 1] = o
                    for _, p in ipairs(keep) do clip.same_look(d, clip.draw(d, p), o) end
                elseif not pieces and (o.geometry.kind == "block" or o.geometry.kind == "other") then
                    uncut = uncut + 1
                end
            end
        end
        if #old > 0 then
            cad.erase(old)
            cad.place(d, {0, 0})
        end
    end
    cad.place(s:drawing("SHAFTBREAK", {angle = math.atan(uy, ux)}), a)
    if uncut > 0 then
        cad.echo(uncut .. (uncut == 1 and " block or hatch there was" or " blocks or hatches there were") .. " not cut. Explode a block first to cut it.")
    end
end
