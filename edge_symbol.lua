-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- EDGESYMBOL: what an edge without a given shape may look like, as ISO 13715 shows it. Two lines at
-- right angles with the size in their corner: plus lets a burr or some material stand, minus takes
-- it away. A size above the upright line or behind the level one also gives the direction.

local items = require "items"
local leader = require "leader"
local sketch = require "sketch"

local last = {size = "-0.3", lower = "", up = "", along = "", around = false, other = "", height = 3.5}

-- "+-" at the start is the plus-minus sign.
local function shown(text) return (items.plain(text):gsub("^%+/?%-", "%%%%p")) end

--- A size begins with +, - or +-, or is the sign alone.
local function is_size(text)
    text = items.plain(text):gsub("^%+/?%-", "+")
    return text == "" or text == "+" or text == "-" or text:match("^[+-]%d*[.,]?%d+$") ~= nil
end

-- One symbol, its corner at x, y. Gives how far it goes to the right. `tag` ends the names of the
-- values when there are two symbols.
local function draw(s, x, y, v, h, tag)
    local gap = 0.35 * h
    local upper, lower = shown(v.size), shown(v.lower)
    local width = math.max(cad.text_width(upper, h), cad.text_width(lower, h), h) + 2 * gap
    local two = lower ~= ""
    local tall = (two and 3.2 or 2) * h
    s:line(x, y, x, y + tall, "thin")
    s:line(x, y, x + width, y, "thin")
    s:value("SIZE" .. tag, upper, x + gap, y + (two and 1.75 or 0.4) * h, h, {prompt = "Size of the edge"})
    if two then s:value("LOWER" .. tag, lower, x + gap, y + 0.4 * h, h, {prompt = "Lower limit"}) end
    local up, along = shown(v.up), shown(v.along)
    if up ~= "" then s:value("UP" .. tag, up, x, y + tall + 0.8 * h, h, {align = "middle", prompt = "Size in the upright direction"}) end
    if along ~= "" then
        s:value("ALONG" .. tag, along, x + width + gap, y - h / 2, h, {prompt = "Size in the level direction"})
        width = width + 2 * gap + cad.text_width(along, h)
    end
    return width
end

local function symbol(v, way)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("The text height must be more than 0.", 0) end
    for _, key in ipairs({"size", "lower", "up", "along", "other"}) do
        if not is_size(v[key]) then error("A size begins with + or -, such as -0.3.", 0) end
    end
    local s = sketch.new()
    local x, y = way and way.x or 0, way and way.y or 0
    if way then leader.draw(s, 0, 0, x, y, h) end
    if v.around then s:circle(x, y, 0.4 * h, "thin") end
    local width = draw(s, x, y, v, h, "")
    if items.plain(v.other) ~= "" then -- the edges that differ, in brackets behind the general note
        s:text(x + width + 0.5 * h, y + 0.4 * h, "(", h)
        local w = draw(s, x + width + 1.3 * h, y, {size = v.other, lower = "", up = "", along = ""}, h, "_OTHER")
        s:text(x + width + 1.6 * h + w, y + 0.4 * h, ")", h)
    end
    return s
end

return function()
    local v = ask.form("Edge", {
        {key = "size", label = "Size, + burr or - undercut", default = last.size},
        {key = "lower", label = "Lower limit", default = last.lower},
        {key = "up", label = "Size, upright direction only", default = last.up},
        {key = "along", label = "Size, level direction only", default = last.along},
        {key = "around", label = "All around", type = "check", default = last.around},
        {key = "other", label = "Other edges, in brackets", default = last.other},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values) return symbol(values, {x = -3 * values.height, y = 4 * values.height}):drawing("EDGE") end)
    if not v then return end
    for _, key in ipairs({"size", "lower", "up", "along", "other"}) do
        if not is_size(v[key]) then
            cad.echo("\"" .. items.plain(v[key]) .. "\" is not a size of an edge: it begins with + or -, such as -0.3 or +-0.05.")
            return
        end
    end
    if items.plain(v.size) .. items.plain(v.up) .. items.plain(v.along) == "" then
        cad.echo("Give a size, such as -0.3, or only its sign.")
        return
    end
    local ok, picture = pcall(symbol, v)
    if not ok then cad.echo(picture) return end
    last = v
    local at, way = leader.ask("the edge", picture:drawing("EDGE"))
    if at then cad.place(symbol(v, way):drawing("EDGE"), at) end
end
