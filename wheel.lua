-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- Wheels on a shaft: what sprockets and pulleys have in common.

local wheel = {}

--- Draws the section of a turned part whose axis is along x: `upper` are the points of its upper
--- half, cut and hatched on both sides of the axis; `edges` the ends of the bore and other edges
--- seen behind it, {x, radius}.
function wheel.section(s, upper, edges, scale)
    for _, side in ipairs({1, -1}) do
        local points = {}
        for i, p in ipairs(upper) do points[i] = {p[1], side * p[2]} end
        s:poly(points, {closed = true})
        s:hatch({points}, scale, 0)
    end
    for _, e in ipairs(edges) do s:line(e[1], -e[2], e[1], e[2]) end
end

--- The centre lines of a round part from in front.
function wheel.cross(s, r)
    local over = 0.03 * r + 2
    s:line(-r - over, 0, r + over, 0, "center")
    s:line(0, -r - over, 0, r + over, "center")
end

return wheel
