-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SECTIONLINE: where a section is cut, and the name of the section view. The cutting plane is a
-- thin chain line, wide at its ends and where it turns. At each end an arrow shows which way the
-- section is seen, its tip on the plane, with the letter beside it. The view gets "A-A".

local sketch = require "sketch"
local items = require "items"

local LETTERS = {"A", "B", "C", "D", "E", "F", "G", "H", "J", "K", "L", "M", "N", "P", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"}
local last = {side = "Left", height = 5}

-- The first letter no section of the drawing has yet.
local function next_letter(drawing)
    local used = {}
    for _, r in ipairs(drawing:references("SECTIONLINE_*")) do
        used[items.plain(r:attributes().LETTER)] = true
    end
    for _, letter in ipairs(LETTERS) do
        if not used[letter] then return letter end
    end
    return "A"
end

local function unit(a, b)
    local dx, dy = b.x - a.x, b.y - a.y
    local length = math.sqrt(dx * dx + dy * dy)
    return dx / length, dy / length, length
end

-- The cutting plane through `points` (from the first one, at 0, 0), seen to the left or the right
-- of the way it was drawn.
local function cutting_plane(points, letter, side, h)
    local s = sketch.new()
    local wide = 1.5 * h
    for i = 1, #points - 1 do
        local a, b = points[i], points[i + 1]
        local ux, uy, length = unit(a, b)
        local w = math.min(wide, length / 2)
        s:line(a.x, a.y, a.x + ux * w, a.y + uy * w, "wide")
        s:line(b.x - ux * w, b.y - uy * w, b.x, b.y, "wide")
        if length > 2 * w + 1e-9 then s:line(a.x + ux * w, a.y + uy * w, b.x - ux * w, b.y - uy * w, "center") end
    end
    -- The arrows stand square to the end segments, their tips on the plane.
    local head, shaft = 1.2 * h, 2.6 * h
    local function arrow(at, ux, uy, outward, tag)
        local nx, ny = -uy, ux -- the left of the way the plane goes
        if side == "Right" then nx, ny = -nx, -ny end
        local tail = {at.x - nx * (head + shaft), at.y - ny * (head + shaft)}
        local neck = {at.x - nx * head, at.y - ny * head}
        s:poly({tail, neck, {at.x, at.y}}, {widths = {{0, 0}, {head / 3, 0}}})
        -- The letter beside the arrow, on the side away from the plane.
        local gap = 0.6 * h + cad.text_width(letter, h) / 2
        s:value(tag, letter, at.x - nx * (head + shaft / 2) + outward * ux * gap,
                at.y - ny * (head + shaft / 2) + outward * uy * gap, h, {align = "middle", prompt = "Section letter"})
    end
    local ux, uy = unit(points[1], points[2])
    arrow(points[1], ux, uy, -1, "LETTER")
    ux, uy = unit(points[#points - 1], points[#points])
    arrow(points[#points], ux, uy, 1, "LETTER_END")
    return s
end

return function()
    local drawing = cad.current()
    local first = ask.point("Specify the start of the cutting plane")
    if not first then return end
    local points = {{x = 0, y = 0}}
    local previous = first
    while true do
        local p = ask.point(#points < 2 and "Specify the next point" or "Specify the next point, or Enter to end", {from = previous})
        if not p then break end
        if math.abs(p.x - previous.x) + math.abs(p.y - previous.y) > 1e-9 then
            points[#points + 1] = {x = p.x - first.x, y = p.y - first.y}
            previous = p
        end
    end
    if #points < 2 then return end
    local v = ask.form("Section", {
        {key = "letter", label = "Letter", default = next_letter(drawing)},
        {key = "side", label = "Seen towards", type = "choice", choices = {"Left", "Right"}, default = last.side},
        {key = "height", label = "Text height", type = "number", default = last.height},
    })
    if not v then return end
    local letter = items.plain(v.letter)
    if not letter:match("^%u+$") then
        cad.echo("A section is named with capital letters, such as A.")
        return
    end
    if not (v.height > 0 and v.height < 1e6) then
        cad.echo("The text height must be more than 0.")
        return
    end
    last = {side = v.side, height = v.height}
    local d = cad.drawing()
    cutting_plane(points, letter, v.side, v.height):place(d, "SECTIONLINE", 0, 0)
    local label = ask.point("Specify the place of the view name " .. letter .. "-" .. letter .. ", or Enter for none")
    if label then
        local s = sketch.new()
        s:value("VIEW", letter .. "-" .. letter, 0, 0, v.height, {align = "middle", prompt = "Section view"})
        s:place(d, "SECTIONVIEW", label.x - first.x, label.y - first.y)
    end
    cad.place(d, first)
end
