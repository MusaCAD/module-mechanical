-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- HOLENOTE: what a hole is, on a leader: its size with the signs for a counterbore, a countersink
-- and a depth, and how many holes of the kind there are. A hole from SCREWHOLE or HOLEPATTERN says
-- what it is; a circle gives its diameter.

local items = require "items"
local leader = require "leader"
local sketch = require "sketch"

local note = {}

-- The signs, for lettering of height h, their lower left corner at x, y. Each gives its width.
local SIGNS = {
    ["{bore}"] = function(s, x, y, h) -- a counterbore
        s:poly({{x, y + 0.8 * h}, {x, y + 0.1 * h}, {x + 1.4 * h, y + 0.1 * h}, {x + 1.4 * h, y + 0.8 * h}}, {style = "thin"})
        return 1.4 * h
    end,
    ["{sink}"] = function(s, x, y, h) -- a countersink
        s:poly({{x, y + 0.85 * h}, {x + 0.75 * h, y + 0.1 * h}, {x + 1.5 * h, y + 0.85 * h}}, {style = "thin"})
        return 1.5 * h
    end,
    ["{deep}"] = function(s, x, y, h) -- a depth
        s:line(x, y + h, x + h, y + h, "thin")
        s:line(x + h / 2, y + h, x + h / 2, y + 0.1 * h, "thin")
        s:poly({{x + 0.25 * h, y + 0.45 * h}, {x + h / 2, y + 0.1 * h}, {x + 0.75 * h, y + 0.45 * h}}, {style = "thin"})
        return h
    end,
}

--- The lines of the note from what a hole says it is: {{"M6 - 6H", "{deep}", "9"}, {"%%c5", ...}}.
function note.lines(text, signs)
    local lines = {}
    for part in (text .. ","):gmatch("%s*(.-),") do
        if part ~= "" then
            local tokens = {}
            if not signs then
                tokens[1] = part
            else
                local lead = ""
                if part:find("^counterbore ") then lead, part = "{bore}", part:gsub("^counterbore ", "")
                elseif part:find("^countersink ") then lead, part = "{sink}", part:gsub("^countersink ", "") end
                part = part:gsub("^drill ", "")
                if lead ~= "" then tokens[1] = lead end
                local before, depth = part:match("^(.-)%s*x?%s*([%d.]+) deep$")
                if depth then
                    if before ~= "" then tokens[#tokens + 1] = before end
                    tokens[#tokens + 1] = "{deep}"
                    tokens[#tokens + 1] = depth
                else
                    tokens[#tokens + 1] = part
                end
            end
            -- "M6 - 6H, 9 deep" is one line.
            local depth_only = #tokens == 2 and tokens[1] == "{deep}" or not signs and part:match("^[%d.]+ deep$") or part == "through"
            if depth_only and #lines > 0 then
                for _, t in ipairs(tokens) do table.insert(lines[#lines], t) end
            else
                lines[#lines + 1] = tokens
            end
        end
    end
    return lines
end

-- The note with its lines from x, y down; the first stands on the leader's line.
local function draw(v, way, radius)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("The text height must be more than 0.", 0) end
    local s = sketch.new()
    local lines = note.lines(items.plain(v.text), v.signs)
    if #lines == 0 then error("The note is empty.", 0) end
    local count = v.count > 1 and items.number(v.count) .. "x " or ""
    lines[1][1] = count .. lines[1][1]
    local function width(tokens)
        local w = 0
        for _, t in ipairs(tokens) do w = w + (SIGNS[t] and 1.5 * h or cad.text_width(t, h)) + 0.4 * h end
        return w
    end
    local widest = 0
    for _, tokens in ipairs(lines) do widest = math.max(widest, width(tokens)) end
    local left = way.x < 0 and way.x - widest - 0.4 * h or way.x
    s:line(left, way.y, left + widest + 0.4 * h, way.y, "thin")
    local far = math.sqrt(way.x ^ 2 + way.y ^ 2)
    if far > radius then leader.draw(s, way.x / far * radius, way.y / far * radius, way.x, way.y, h) end
    local n = 0
    for i, tokens in ipairs(lines) do
        local x, y = left + 0.4 * h, way.y + 0.35 * h - (i > 1 and (i - 1) * 1.6 * h + 0.2 * h or 0)
        for _, t in ipairs(tokens) do
            if SIGNS[t] then x = x + SIGNS[t](s, x, y, h) + 0.4 * h
            else
                n = n + 1
                s:value("NOTE_" .. n, t, x, y, h, {prompt = "Hole note"})
                x = x + cad.text_width(t, h) + 0.4 * h
            end
        end
    end
    s:hidden("HOLE", items.plain(v.text))
    s:hidden("COUNT", items.number(v.count))
    return s
end

-- The hole at a point: its middle, radius, what it is and how many there are.
local function hole_at(drawing, p)
    local space, best, hole = drawing:space(), math.huge, nil
    for _, r in ipairs(drawing:references("HOLE_*")) do
        local a = r:attributes()
        if r.space == space and a.HOLE then
            local ok, low, high = pcall(r.bounds, r)
            if ok and low and p.x >= low.x and p.x <= high.x and p.y >= low.y and p.y <= high.y then
                local area = (high.x - low.x) * (high.y - low.y)
                if area < best then best, hole = area, r end
            end
        end
    end
    if not hole then return end
    local text, count = hole:attributes().HOLE, 0
    local top = hole.block:upper():find("_TOP_") ~= nil
    for _, r in ipairs(drawing:references("HOLE_*")) do
        if r.space == space and r.block:upper():find("_TOP_") and r:attributes().HOLE == text then count = count + 1 end
    end
    -- The arrow ends on the outermost circle seen from above.
    local across = 0
    if top then
        local thread = text:match("^M([%d.]+)")
        if thread then across = tonumber(thread) end
        for d in text:gmatch("%%%%c([%d.]+)") do if not thread then across = math.max(across, tonumber(d)) end end
    end
    return hole.position, across / 2, text, math.max(1, count)
end

local last = {signs = true, height = 3.5}

function note.command()
    local p = ask.point("Specify the hole")
    if not p then return end
    local drawing = cad.current()
    local middle, radius, text, count = hole_at(drawing, p)
    if not middle then
        local object, far
        if drawing.nearest then object, far = drawing:nearest(p, {"circle"}) end
        local g = object and object.geometry
        if g and (far < g.radius * 0.5 or (p.x - g.center.x) ^ 2 + (p.y - g.center.y) ^ 2 <= g.radius ^ 2 * 1.001) then
            middle, radius, count = g.center, g.radius, 0
            text = "%%c" .. items.number(tonumber(string.format("%.3f", 2 * radius)))
            for _, o in ipairs(drawing:objects()) do
                local c = o.space == drawing:space() and o.geometry
                if c and c.kind == "circle" and math.abs(c.radius - radius) < 1e-6 then count = count + 1 end
            end
        else
            middle, radius, text, count = p, 0, "", 1
        end
    end
    local v = ask.form("Hole Note", {
        {key = "text", label = "Hole", default = text},
        {key = "count", label = "How many", type = "number", default = count},
        {key = "signs", label = "Signs for counterbore and depth", type = "check", default = last.signs},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values) return draw(values, {x = 3 * values.height, y = 3 * values.height}, 0):drawing("HOLENOTE") end)
    if not v then return end
    if not (v.count >= 1 and v.count == math.floor(v.count) and v.count < 1e6) then cad.echo("How many holes is a whole number from 1.") return end
    local ok, why = pcall(draw, v, {x = 1, y = 1}, 0)
    if not ok then cad.echo(why) return end
    last = {signs = v.signs, height = v.height}
    local place = ask.point("Specify the place of the note", {from = middle})
    if not place then return end
    cad.place(draw(v, {x = place.x - middle.x, y = place.y - middle.y}, radius):drawing("HOLENOTE"), middle)
end

return note
