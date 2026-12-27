-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- PARTSLIST: a table of the items, as one block with a value of each row in an attribute.

local items = require "items"

local HEADINGS = {ITEM = "Item", QTY = "Qty", NAME = "Name", MATERIAL = "Material", STANDARD = "Standard"}

local last = {height = 3.5, grows = "Up"}

-- Draws the list into a new drawing. Its base is the lower right corner when it grows up, to
-- stand on a title block, and the upper right one when it grows down.
local function list(rows, height, grows, options)
    local h = height
    if not (h > 0 and h < 1e6) then error("the text height must be more than 0", 0) end
    local gap, step = 0.6 * h, 2 * h
    local widths, total = {}, 0
    for i, tag in ipairs(items.TAGS) do
        local w = cad.text_width(HEADINGS[tag], h)
        for _, row in ipairs(rows) do w = math.max(w, cad.text_width(row[tag], h)) end
        widths[i] = math.ceil((w + 2 * gap) / h * 10) / 10 * h
        total = total + widths[i]
    end
    local up = grows == "Up"
    local lines = #rows + 1
    -- The bottom of line n, the headings being line 0.
    local function bottom(n) return up and n * step or -(n + 1) * step end
    local low, high = up and 0 or -lines * step, up and lines * step or 0

    local d = cad.drawing()
    local parts, values = {}, {}
    for n = 0, lines do
        local y = low + n * step
        parts[#parts + 1] = d:line({-total, y}, {0, y})
    end
    local x = -total
    parts[#parts + 1] = d:line({x, low}, {x, high})
    local name = {"PARTSLIST", up and "UP" or "DOWN", string.format("%g", h), tostring(#rows)}
    for i, tag in ipairs(items.TAGS) do
        parts[#parts + 1] = d:text({x + gap, bottom(0) + h / 2}, HEADINGS[tag], {height = h})
        for n, row in ipairs(rows) do
            local key = tag .. "_" .. n
            parts[#parts + 1] = d:attribute({x + gap, bottom(n) + h / 2}, key, "", {height = h, prompt = HEADINGS[tag] .. " " .. n})
            values[key] = row[tag]
        end
        x = x + widths[i]
        parts[#parts + 1] = d:line({x, low}, {x, high})
        name[#name + 1] = string.format("%.0f", widths[i] / h * 10)
    end
    -- What the next PARTSLIST needs to draw it again the same way.
    for _, own in ipairs({{"ROWS", #rows}, {"GROWS", grows}, {"HEIGHT", string.format("%.10g", h)}}) do
        parts[#parts + 1] = d:attribute({0, 0}, own[1], "", {height = h, hidden = true})
        values[own[1]] = own[2]
    end
    local block = table.concat(name, "_")
    d:block(block, parts, {0, 0})
    options = options or {}
    d:insert(block, {0, 0}, {scale = options.scale, angle = options.angle, attributes = values})
    return d
end

return function()
    local drawing = cad.current()
    local rows, notes = items.rows(drawing)
    local old = {}
    for _, r in ipairs(drawing:references("PARTSLIST_*")) do
        if r.space == drawing:space() and r:attributes().ROWS then old[#old + 1] = r end
    end
    if #rows == 0 then
        cad.echo("There are no balloons in the drawing. BALLOON makes them.")
        return
    end
    for _, note in ipairs(notes) do cad.echo(note) end

    if #old > 0 then
        for _, r in ipairs(old) do
            local a = r:attributes()
            local height = tonumber(a.HEIGHT) or last.height
            cad.place(list(rows, height, a.GROWS == "Down" and "Down" or "Up", {scale = r.scale_factor, angle = r.angle}), r.position)
        end
        cad.erase(old)
        cad.echo("The parts list is up to date: " .. #rows .. (#rows == 1 and " item." or " items."))
        return
    end

    local v = ask.form("Parts List", {
        {key = "grows", label = "Rows go", type = "choice", choices = {"Up", "Down"}, default = last.grows},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values) return list(rows, values.height, values.grows) end)
    if not v then return end
    local d = list(rows, v.height, v.grows)
    local at = ask.point(v.grows == "Up" and "Specify the lower right corner" or "Specify the upper right corner", {preview = d})
    if not at then return end
    last = v
    cad.place(d, at)
end
