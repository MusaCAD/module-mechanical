-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- Tables: one block, each value in an attribute named after its column and row, such as SIZE_1.

local sketch = require "sketch"

local grid = {}

--- `columns` is {{tag = "SIZE", heading = "Size"}, ...}, `rows` a table of values by tag for each
--- row. The base is the upper left corner, or the lower right one when it grows up. The options are
--- title, grows ("Down" or "Up"), right (the base is on the right) and own, hidden values by tag.
function grid.draw(columns, rows, height, options)
    options = options or {}
    local h = height
    if not (h > 0 and h < 1e6) then error("the text height must be more than 0", 0) end
    local gap, step = 0.6 * h, 2 * h
    local s = sketch.new()
    local widths, total = {}, 0
    for i, c in ipairs(columns) do
        local w = cad.text_width(c.heading, h)
        for _, row in ipairs(rows) do w = math.max(w, cad.text_width(tostring(row[c.tag] or ""), h)) end
        widths[i] = math.ceil((w + 2 * gap) / h * 10) / 10 * h
        total = total + widths[i]
    end
    if options.title then
        local need = math.ceil((cad.text_width(options.title, h) + 2 * gap) / h * 10) / 10 * h
        if need > total then
            widths[#widths] = widths[#widths] + need - total
            total = need
        end
    end
    local up = options.grows == "Up"
    local left = (up or options.right) and -total or 0
    local heads = options.title and 2 or 1
    local lines = #rows + heads
    -- The bottom of line n: the headings are line 0 and the title line -1.
    local first = heads - 1
    local function bottom(n) return up and (n + first) * step or -(n + first + 1) * step end
    local low, high = up and 0 or -lines * step, up and lines * step or 0
    for n = 0, lines do s:line(left, low + n * step, left + total, low + n * step, n > 0 and n < lines and "thin" or "") end
    if options.title then s:text(left + gap, bottom(-1) + h / 2, options.title, h) end
    -- The title's line has no columns.
    local from, to = low + (up and first * step or 0), high - (up and 0 or first * step)
    local x = left
    s:line(x, low, x, high)
    for i, c in ipairs(columns) do
        if c.heading ~= "" then s:text(x + gap, bottom(0) + h / 2, c.heading, h) end
        for n, row in ipairs(rows) do
            s:value(c.tag .. "_" .. n, row[c.tag] or "", x + gap, bottom(n) + h / 2, h, {prompt = c.heading .. " " .. n})
        end
        x = x + widths[i]
        if i < #columns then s:line(x, from, x, to, "thin") else s:line(x, low, x, high) end
    end
    s:hidden("ROWS", #rows, h)
    s:hidden("HEIGHT", string.format("%.10g", h), h)
    for tag, value in pairs(options.own or {}) do s.own = s.own or {} s.own[#s.own + 1] = {tag, value} end
    table.sort(s.own or {}, function(a, b) return a[1] < b[1] end) -- the same every time
    for _, own in ipairs(s.own or {}) do s:hidden(own[1], own[2], h) end
    return s, total
end

--- Draws every table of the open space whose block begins with `prefix` again where it stands.
--- `draw` gets the old one's values and gives the new sketch. Gives how many there were.
function grid.update(drawing, prefix, draw)
    local old = {}
    for _, r in ipairs(drawing:references(prefix .. "_*")) do
        if r.space == drawing:space() then
            local a = r:attributes()
            local new = a.ROWS and draw(a)
            if new then
                old[#old + 1] = r
                cad.place(new:drawing(prefix, {angle = r.angle, scale = r.scale_factor}), r.position)
            end
        end
    end
    if #old > 0 then cad.erase(old) end
    return #old
end

return grid
