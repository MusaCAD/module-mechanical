-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- PROJECTIONSYMBOL: the sign of first or third angle projection of ISO 5456-2, the two views of a
-- cut cone. DRAWINGFRAME puts it in the title block.

local sketch = require "sketch"

local projection = {}

projection.METHODS = {"First", "Third"}

--- Adds the sign to a sketch, its middle at x, y, `h` high: h is the cone's large diameter.
function projection.draw(s, method, x, y, h)
    local r, small, gap = h / 2, h / 4, 0.5 * h
    local width = 2 * h + gap -- the cone is as long as it is wide
    local left = x - width / 2
    local cone = method == "First" and left or left + h + gap
    local round = method == "First" and left + h + gap + r or left + r
    -- First angle: the small end is on the left, and what is seen from there stands on the right.
    s:poly({{cone, y - small}, {cone, y + small}, {cone + h, y + r}, {cone + h, y - r}}, {closed = true})
    s:circle(round, y, r)
    s:circle(round, y, small)
    local over = 0.15 * h
    s:line(left - over, y, left + width + over, y, "center")
    s:line(round, y - r - over, round, y + r + over, "center")
    return width
end

local last = {method = "First", height = 7}

function projection.command()
    local function drawing(v)
        if not (v.height > 0 and v.height < 1e6) then error("The height must be more than 0.", 0) end
        local s = sketch.new()
        projection.draw(s, v.method, 0, 0, v.height)
        s:hidden("PROJECTION", v.method .. " angle")
        return s:drawing("PROJECTION_" .. v.method:upper())
    end
    local v = ask.form("Projection", {
        {key = "method", label = "Angle", type = "choice", choices = projection.METHODS, default = last.method},
        {key = "height", label = "Height of the sign", type = "number", default = last.height},
    }, drawing)
    if not v then return end
    if not (v.height > 0 and v.height < 1e6) then cad.echo("The height must be more than 0.") return end
    last = v
    local d = drawing(v)
    local at = ask.point("Specify the middle of the sign", {preview = d})
    if at then cad.place(d, at) end
end

return projection
