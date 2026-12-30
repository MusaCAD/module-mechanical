-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- Lines the user points at.

local pick = {}

--- A line: its two ends, from a line in the drawing or two points. nil when the user presses Enter.
function pick.line(prompt, ends)
    if ask.object then
        local object = ask.object(prompt, {"line"})
        if not object then return end
        local g = object.geometry
        return g.a, g.b
    end
    local a = ask.point(ends .. ": specify one end, or Enter for none") -- an older Musa CAD
    if not a then return end
    local b = ask.point(ends .. ": specify the other end", {from = a})
    if not b then return end
    return a, b
end

--- The way from one point to another: a unit vector and the length; nil for the same point.
function pick.way(a, b)
    local dx, dy = b.x - a.x, b.y - a.y
    local length = math.sqrt(dx * dx + dy * dy)
    if length < 1e-12 then return end
    return dx / length, dy / length, length
end

return pick
