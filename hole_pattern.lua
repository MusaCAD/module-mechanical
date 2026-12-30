-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- HOLEPATTERN: holes on a pitch circle or in rows and columns, with their centre lines. The holes
-- are those of SCREWHOLE, so HOLECHART and HOLENOTE know them.

local holes = require "holes"
local items = require "items"
local session = require "session"
local sketch = require "sketch"

local KINDS = {"Plain", "Clearance", "Tapped", "Counterbore", "Countersink"}
local last = {pattern = "Circle", kind = "Clearance", size = "M8", diameter = 9, circle = 80, count = 6, start = 0, fill = 360,
              columns = 3, rows = 2, dx = 40, dy = 30, frame = false, angle = 0}

--- Where the holes are, about 0, 0: {x, y, angle of the centre lines}.
local function places(v)
    local out = {}
    if v.pattern == "Circle" then
        if not (v.count >= 1 and v.count <= 500 and v.count == math.floor(v.count)) then error("The number of holes is from 1 to 500.", 0) end
        if not (v.circle > 0) then error("The pitch circle must be more than 0.", 0) end
        local whole = math.abs(v.fill) >= 360
        local step = whole and 2 * math.pi / v.count or v.count > 1 and math.rad(v.fill) / (v.count - 1) or 0
        for i = 0, v.count - 1 do
            local a = math.rad(v.start) + i * step
            out[#out + 1] = {v.circle / 2 * math.cos(a), v.circle / 2 * math.sin(a), a}
        end
    else
        for _, key in ipairs({"columns", "rows"}) do
            if not (v[key] >= 1 and v[key] == math.floor(v[key])) then error("Rows and columns are whole numbers from 1.", 0) end
        end
        if v.columns * v.rows > 500 then error("A pattern has at most 500 holes.", 0) end
        local turn = math.rad(v.angle)
        for j = 0, v.rows - 1 do
            for i = 0, v.columns - 1 do
                if not v.frame or i == 0 or j == 0 or i == v.columns - 1 or j == v.rows - 1 then
                    local x, y = (i - (v.columns - 1) / 2) * v.dx, (j - (v.rows - 1) / 2) * v.dy
                    out[#out + 1] = {x * math.cos(turn) - y * math.sin(turn), x * math.sin(turn) + y * math.cos(turn), turn}
                end
            end
        end
    end
    return out
end

local function hole_of(v)
    if v.kind == "Plain" then return holes.plain(v.diameter), "HOLE_PLAIN_TOP", v.diameter end
    local size = holes.defaults(v.kind, v.size)
    if v.kind ~= "Tapped" then size.through = true end
    return holes.sketch(v.kind, v.size, size, "Top"), "HOLE_" .. v.kind:upper() .. "_" .. v.size .. "_TOP", size.head or size.diameter
end

local function drawing(v)
    local d = cad.drawing()
    local at = places(v)
    local hole, prefix, across = hole_of(v)
    if v.pattern == "Circle" then
        sketch.new():circle(0, 0, v.circle / 2, "center"):place(d, "PITCHCIRCLE", 0, 0)
    end
    for _, p in ipairs(at) do hole:place(d, prefix, p[1], p[2], {angle = p[3]}) end
    return d, #at, across
end

return function()
    local function fields(v)
        local list = {}
        if v.kind == "Plain" then
            list[1] = {key = "diameter", label = "Diameter", type = "number", default = last.diameter}
        else
            local sizes, known = holes.sizes(v.kind), false
            for _, size in ipairs(sizes) do known = known or size == last.size end
            list[1] = {key = "size", label = "Thread", type = "choice", choices = sizes, default = known and last.size or "M8"}
        end
        if v.pattern == "Circle" then
            for _, f in ipairs({{"circle", "Pitch circle diameter"}, {"count", "Number of holes"}, {"start", "Angle of the first hole"}, {"fill", "Angle to fill"}}) do
                list[#list + 1] = {key = f[1], label = f[2], type = "number", default = last[f[1]]}
            end
        else
            for _, f in ipairs({{"columns", "Columns"}, {"rows", "Rows"}, {"dx", "Between columns"}, {"dy", "Between rows"}}) do
                list[#list + 1] = {key = f[1], label = f[2], type = "number", default = last[f[1]]}
            end
            list[#list + 1] = {key = "frame", label = "Only round the edge", type = "check", default = last.frame}
            list[#list + 1] = {key = "angle", label = "Angle", type = "number", default = last.angle}
        end
        return list
    end
    local function words(v, count, across)
        local list, nearest = places(v), math.huge
        for i = 1, #list do
            for j = i + 1, #list do nearest = math.min(nearest, math.sqrt((list[i][1] - list[j][1]) ^ 2 + (list[i][2] - list[j][2]) ^ 2)) end
        end
        return count .. (count == 1 and " hole." or " holes.") ..
                   (nearest < math.huge and " The nearest two are " .. string.format("%.2f", nearest) .. " apart" ..
                        (nearest <= across and ", so they run into each other." or ".") or "")
    end
    local v = session.form("Hole Pattern", {{key = "pattern", label = "Pattern", choices = {"Circle", "Grid"}, default = last.pattern},
                                            {key = "kind", label = "Holes", choices = KINDS, default = last.kind}}, fields, function(values)
        local d, count, across = drawing(values)
        return d, words(values, count, across)
    end)
    if not v then return end
    local ok, d, count, across = pcall(drawing, v)
    if not ok then cad.echo(d) return end
    for key, value in pairs(v) do last[key] = value end
    local at = ask.point("Specify the middle of the pattern", {preview = d})
    if not at then return end
    cad.place(d, at)
    cad.echo(words(v, count, across))
end
