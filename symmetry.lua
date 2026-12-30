-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SYMMETRYLINE: half an outline drawn on one side of an axis and its mirror image on the other; or
-- the sign that only half of a part is shown: its axis with two short lines across each end.

local items = require "items"
local pick = require "pick"
local sketch = require "sketch"

local last = {kind = "Outline", axis = true, height = 3.5}

return function()
    local kind = ask.choice("Draw", {"Outline", "Sign"}, last.kind)
    if not kind then return end
    last.kind = kind
    local a = ask.point("Specify the start of the axis")
    if not a then return end
    local b = ask.point("Specify the end of the axis", {from = a})
    if not b then return end
    local ux, uy, length = pick.way(a, b)
    if not ux then return end
    if kind == "Sign" then
        local h = ask.number("Specify the text height of the drawing", last.height)
        if not h then return end
        if not (h > 0 and h < 1e6) then cad.echo("The text height must be more than 0.") return end
        last.height = h
        local s = sketch.new()
        local over, half, apart = 1.6 * h, h, 0.3 * h
        s:line(-over, 0, length + over, 0, "center")
        for _, x in ipairs({-over * 0.6, length + over * 0.6}) do
            for _, side in ipairs({1, -1}) do s:line(x + side * apart / 2, -half, x + side * apart / 2, half, "thin") end
        end
        s:hidden("LENGTH", items.number(length))
        cad.place(s:drawing("SYMMETRY", {angle = math.atan(uy, ux)}), a)
        return
    end

    -- The outline stays loose, so it can be cut, joined and dimensioned like any other.
    local points, before = {}, nil
    while true do
        local p = ask.point(before and "Specify the next point, or Enter to end" or "Specify the first point of the half outline", {from = before})
        if not p then break end
        local dx, dy = p.x - a.x, p.y - a.y
        points[#points + 1] = {dx * ux + dy * uy, dy * ux - dx * uy} -- along the axis and across it
        before = p
    end
    if #points < 2 then return end
    local d = cad.drawing()
    local function world(x, y) return {x * ux - y * uy, x * uy + y * ux} end
    local near = 1e-9 * math.max(1, length)
    local on_axis = math.abs(points[1][2]) < near and math.abs(points[#points][2]) < near
    local up, down = {}, {}
    for i, p in ipairs(points) do
        up[i] = world(p[1], p[2])
        down[i] = world(p[1], -p[2])
    end
    if on_axis then -- both halves are one closed outline
        for i = #points - 1, 2, -1 do up[#up + 1] = down[i] end
        d:polyline(up, {closed = true})
    else
        d:polyline(up)
        d:polyline(down)
        for i = 2, #points - 1 do -- the edges of a turned part go across
            if math.abs(points[i][2]) > near then d:line(up[i], down[i]) end
        end
    end
    local low, high = 0, length
    for _, p in ipairs(points) do low, high = math.min(low, p[1]), math.max(high, p[1]) end
    local over = 0.03 * (high - low) + 1
    local axis = sketch.new():line(low - over, 0, high + over, 0, "center")
    axis:place(d, "SYMMETRY", 0, 0, {angle = math.atan(uy, ux)})
    cad.place(d, a)
end
