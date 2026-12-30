-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- BALLOON: a circle with the item number, on a leader from the part. The rest of what the parts
-- list needs is in hidden attributes of the same block.

local items = require "items"

local balloon = {}

local last_height = 3.5

--- Draws the balloon for the values, its middle at `at`, into a new drawing. Without a leader for
--- the form's picture. Gives the drawing and the radius.
function balloon.draw(v, at)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("the text height must be more than 0", 0) end
    local item = items.plain(v.item)
    local radius = 1.6 * h
    local need = cad.text_width(item, h) / 2 + 0.35 * h
    if need > radius then radius = math.ceil(need / h * 10) / 10 * h end

    local d = cad.drawing()
    -- A drawing keeps one block of each name: another size is another name.
    local block = string.format("BALLOON_%g_%.0f_B", h, radius / h * 100)
    d:block(block, {
        d:circle({0, 0}, radius),
        d:attribute({0, 0}, "ITEM", "", {height = h, align = "middle", prompt = "Item number"}),
        d:attribute({0, 0}, "QTY", "", {height = h, hidden = true, prompt = "Quantity"}),
        d:attribute({0, 0}, "NAME", "", {height = h, hidden = true, prompt = "Name"}),
        d:attribute({0, 0}, "MATERIAL", "", {height = h, hidden = true, prompt = "Material"}),
        d:attribute({0, 0}, "STANDARD", "", {height = h, hidden = true, prompt = "Standard"}),
        d:attribute({0, 0}, "BLOCK", "", {height = h, hidden = true, prompt = "Block to count"}),
    })
    local p = at or {x = 0, y = 0}
    d:insert(block, p, {attributes = {
        ITEM = item, QTY = items.plain(v.qty), NAME = items.plain(v.name),
        MATERIAL = items.plain(v.material), STANDARD = items.plain(v.standard),
        BLOCK = items.plain(v.block),
    }})
    return d, radius
end

--- From the part at 0, 0 to the circle's edge. The dot says that it ends inside the part.
function balloon.add_leader(d, at, radius, h, ending)
    local length = math.sqrt(at.x ^ 2 + at.y ^ 2)
    if length <= radius then return end
    local ux, uy = at.x / length, at.y / length
    local edge = {at.x - ux * radius, at.y - uy * radius}
    if ending == "Arrow" then
        local half = math.tan(math.rad(15)) * h
        d:polyline({{ux * h - uy * half, uy * h + ux * half}, {0, 0}, {ux * h + uy * half, uy * h - ux * half}, {0, 0}, edge})
    else
        d:line({0, 0}, edge)
        if ending == "Dot" then -- filled: a ring as wide as its radius
            d:polyline({{-h / 12, 0}, {h / 12, 0}}, {closed = true, bulges = {1, 1}, width = h / 6})
        end
    end
end

local last_ending = "Dot"

function balloon.command()
    local drawing = cad.current()
    local rows = items.rows(drawing)
    local part = ask.point("Specify a point on the part")
    if not part then return end
    local place = ask.point("Specify the place of the balloon", {from = part})
    if not place then return end
    local at = {x = place.x - part.x, y = place.y - part.y}
    local on, known = items.block_at(drawing, part, place), nil
    local block, own = on and on.block or "", {}
    for _, row in ipairs(rows) do
        if row.blocks[block:lower()] then known = row.item end
    end
    if on and not known then
        for tag, value in pairs(on:attributes()) do own[tag:upper()] = items.plain(value) end
        if (own.NAME or "") == "" then own.NAME = block end
    end
    local v = ask.form("Balloon", {
        {key = "item", label = "Item number", default = known or items.next_free(rows)},
        {key = "name", label = "Name", default = own.NAME},
        {key = "qty", label = "Quantity", default = on and "" or "1"},
        {key = "block", label = "Or count the block", default = block},
        {key = "material", label = "Material", default = own.MATERIAL},
        {key = "standard", label = "Standard", default = own.STANDARD},
        {key = "ending", label = "Leader ends with", type = "choice", choices = {"Dot", "Arrow", "None"}, default = last_ending},
        {key = "height", label = "Text height", type = "number", default = last_height},
    }, function(values) return (balloon.draw(values)) end)
    if not v then return end
    if items.plain(v.item) == "" then
        cad.echo("A balloon needs an item number.")
        return
    end
    if items.plain(v.qty) ~= "" and not items.quantity(v.qty) then
        cad.echo("The quantity must be a number.")
        return
    end
    local d, radius = balloon.draw(v, at)
    balloon.add_leader(d, at, radius, v.height, v.ending)
    last_height, last_ending = v.height, v.ending
    cad.place(d, part)
    local counted = items.plain(v.qty) == "" and items.plain(v.block) or ""
    if counted ~= "" then cad.echo("PARTSLIST counts the block " .. counted .. " for this item.") end
    for _, row in ipairs(rows) do
        if row.item == items.plain(v.item) then
            cad.echo("Item " .. row.item .. " has a balloon already. The parts list adds their quantities, and counts a block once.")
        end
    end
end

return balloon
