-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- DATUMTARGET: where a datum touches the part, as ISO 5459 shows it. A circle cut in two across
-- the middle: the datum letter and the target number below, the size of a target area above. A
-- thin leader without an arrow goes to the target. A target point is a cross, a target line two
-- crosses with a thin line between them, and a target area is hatched.

local sketch = require "sketch"
local items = require "items"

local POINT, LINE, AREA = "Point", "Line", "Area"
local last = {datum = "A", number = 1, kind = POINT, size = "4", height = 3.5}

-- The size of a target area: "4" is a circle 4 across, "10x20" a rectangle.
local function area(size)
    local d = tonumber(size)
    if d and d > 0 then return {round = true, w = d, h = d} end
    local w, h = size:match("^%s*([%d.]+)%s*[xX*]%s*([%d.]+)%s*$")
    w, h = tonumber(w), tonumber(h)
    if w and h and w > 0 and h > 0 then return {w = w, h = h} end
end

local function cross(s, x, y, h)
    local a = 0.5 * h
    s:line(x - a, y - a, x + a, y + a)
    s:line(x - a, y + a, x + a, y - a)
end

local function label(v, target)
    local size = ""
    if v.kind == AREA then
        size = target.round and "%%c" .. items.number(target.w) or items.number(target.w) .. "x" .. items.number(target.h)
    end
    return items.plain(v.datum) .. items.number(v.number), size
end

-- The symbol and the target as a sketch, the target at 0, 0 and the symbol's middle at `at`.
-- `other` is the far end of a target line.
local function draw(v, at, other)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("the text height must be more than 0", 0) end
    local target = v.kind == AREA and area(v.size) or nil
    if v.kind == AREA and not target then error("the size of the area is a number or two, such as 4 or 10x20", 0) end
    local name, size = label(v, target)
    local r = 2 * h
    local need = math.max(cad.text_width(name, h), size == "" and 0 or cad.text_width(size, h)) / 2 + 0.3 * h
    -- A text needs as much room on the half-height chord as it is wide: half of it either side.
    local chord = math.sqrt(math.max(r * r - (0.85 * h) ^ 2, 0))
    if need > chord then r = math.sqrt(need * need + (0.85 * h) ^ 2) end

    local s = sketch.new()
    if v.kind == POINT then cross(s, 0, 0, h)
    elseif v.kind == LINE then
        cross(s, 0, 0, h)
        cross(s, other.x, other.y, h)
        s:line(0, 0, other.x, other.y, "thin")
    else
        local w2, h2 = target.w / 2, target.h / 2
        if target.round then
            s:circle(0, 0, w2, "thin")
            local loop = {}
            for i = 0, 47 do
                local t = i / 48 * 2 * math.pi
                loop[#loop + 1] = {w2 * math.cos(t), w2 * math.sin(t)}
            end
            s:hatch({loop}, math.max(target.w / 20, 0.1), 0)
        else
            s:rectangle(-w2, -h2, w2, h2, "thin")
            s:hatch({{{-w2, -h2}, {w2, -h2}, {w2, h2}, {-w2, h2}}}, math.max(math.min(target.w, target.h) / 20, 0.1), 0)
        end
    end

    local cx, cy = at.x, at.y
    s:circle(cx, cy, r, "thin")
    s:line(cx - r, cy, cx + r, cy, "thin")
    s:value("TARGET", name, cx, cy - r / 2, h, {align = "middle", prompt = "Datum target"})
    s:value("AREA", size, cx, cy + r / 2, h, {align = "middle", prompt = "Size of the area"})
    s:hidden("KIND", v.kind)
    -- The leader: from the target, or the edge of the area, to the circle.
    local length = math.sqrt(cx * cx + cy * cy)
    if length > r then
        local ux, uy = cx / length, cy / length
        local start = 0
        if target then
            start = target.round and target.w / 2 or math.min(
                ux ~= 0 and target.w / 2 / math.abs(ux) or math.huge, uy ~= 0 and target.h / 2 / math.abs(uy) or math.huge)
        end
        if length - r > start then s:line(ux * start, uy * start, cx - ux * r, cy - uy * r, "thin") end
    end
    return s
end

return function()
    local target = ask.point("Specify the datum target, or one end of a target line")
    if not target then return end
    local v = ask.form("Datum target", {
        {key = "datum", label = "Datum letter", default = last.datum},
        {key = "number", label = "Target number", type = "number", default = last.number},
        {key = "kind", label = "Target", type = "choice", choices = {POINT, LINE, AREA}, default = last.kind},
        {key = "size", label = "Size of an area", default = last.size},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values) return draw(values, {x = 0, y = 6 * values.height}, {x = 4 * values.height, y = 0}):drawing("DATUMTARGET") end)
    if not v then return end
    if not items.plain(v.datum):match("^%u+$") then
        cad.echo("A datum is named with capital letters, such as A.")
        return
    end
    if not (v.number >= 1 and v.number == math.floor(v.number)) then
        cad.echo("The target number is a whole number from 1.")
        return
    end
    if v.kind == AREA and not area(v.size) then
        cad.echo("The size of an area is a diameter such as 4, or a width and height such as 10x20.")
        return
    end
    local other
    if v.kind == LINE then
        other = ask.point("Specify the other end of the target line", {from = target})
        if not other then return end
    end
    local place = ask.point("Specify the place of the symbol", {from = target})
    if not place then return end
    local s = draw(v, {x = place.x - target.x, y = place.y - target.y},
                   other and {x = other.x - target.x, y = other.y - target.y})
    last = {datum = items.plain(v.datum), number = v.number + 1, kind = v.kind, size = v.size, height = v.height}
    cad.place(s:drawing("DATUMTARGET"), target)
end
