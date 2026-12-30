-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- The items of a drawing, as its balloons hold them. Everything is in the drawing: TAGS.md.

local items = {}

--- The tags of a balloon, in the order of the parts list's columns.
items.TAGS = {"ITEM", "QTY", "NAME", "MATERIAL", "STANDARD"}

function items.plain(text) return (tostring(text or ""):match("^%s*(.-)%s*$")) end

--- A quantity as a number; nil when it is not one. "2,5" is 2.5.
function items.quantity(text)
    local n = tonumber((items.plain(text):gsub(",", ".")))
    return n and n == n and math.abs(n) < 1e15 and n or nil
end

--- 3 as "3", 2.5 as "2.5".
function items.number(n)
    if n == math.floor(n) then return string.format("%.0f", n) end
    return string.format("%.10g", n)
end

-- 2 before 10, 10 before 10A, and names after numbers.
local function before(a, b)
    local na, ra = a.item:match("^(%d+)(.*)$")
    local nb, rb = b.item:match("^(%d+)(.*)$")
    if na and nb then
        local x, y = tonumber(na), tonumber(nb)
        if x ~= y then return x < y end
        return ra < rb
    end
    if na or nb then return na ~= nil end
    return a.item < b.item
end

-- The module's own symbols, which are not parts.
local OWN = {"^balloon_", "^partslist_", "^surftexture_", "^weld_", "^fit_", "^fitslist_", "^tolerancechart_",
             "^generaltolerance_", "^hole_", "^holechart_", "^keyway_", "^geardata_", "^frame_", "^datumtarget_", "^sectionline_", "^sectionview_"}

-- These names could be a part of somebody's own too, so the checksum at the end has to be there.
local OWN_WITH_SUM = {"edge", "taper", "centerhole", "chamfer", "weldbead", "projection", "revisionlist", "revision", "detail",
                      "shaftbreak", "symmetry", "holenote", "pitchcircle", "springdata", "sprocketdata", "camdiagram", "screwjoint",
                      "beam", "bearinglife", "fluid", "toleranceframe", "datumsymbol"}

--- Whether a block can be a part: it has a name, and is not a symbol of this module.
function items.is_part(block)
    if block == "" then return false end
    for _, own in ipairs(OWN) do
        if block:lower():find(own) then return false end
    end
    local first = block:lower():match("^(%a+)_.*%x%x%x%x%x%x%x%x$")
    for _, own in ipairs(OWN_WITH_SUM) do
        if first == own then return false end
    end
    if block:lower():find("^detailview_%u*%l*_%d+$") then return false end
    return true
end

--- How many references there are to each block, by its name in small letters. The model counts;
--- the layouts only for a block that is not in the model.
local function counted_blocks(drawing)
    local counts = {}
    for block, n in pairs(drawing:block_counts()) do counts[block:lower()] = {block = block, n = n} end
    for block, n in pairs(drawing:block_counts("Model")) do counts[block:lower()] = {block = block, n = n, model = true} end
    return counts
end

--- The block a point is on, as its nearest outline: the smallest one around the point that does
--- not also hold `outside`, as a sheet's frame does. nil when there is none.
function items.block_at(drawing, p, outside)
    local function holds(low, high, q) return q.x >= low.x and q.x <= high.x and q.y >= low.y and q.y <= high.y end
    local space, found, smallest = drawing:space(), nil, math.huge
    for _, r in ipairs(drawing:references("*")) do
        if r.space == space then
            local measured, low, high = pcall(r.bounds, r) -- an empty block has no outline
            if measured and holds(low, high, p) and not holds(low, high, outside) then
                local area = (high.x - low.x) * (high.y - low.y)
                if area < smallest and items.is_part(r.block) then found, smallest = r, area end
            end
        end
    end
    return found
end

--- The rows of the parts list from the balloons in `drawing`, sorted, and notes on what does not
--- agree. Balloons of one item share a row: their quantities are added, and an empty value
--- takes the one another balloon has. A balloon without a quantity that names a block adds the
--- number of its references, once for each block.
function items.rows(drawing)
    local rows, by_item, notes = {}, {}, {}
    local counts, item_of, counting = nil, {}, false
    for _, r in ipairs(drawing:references("BALLOON_*")) do
        local a = r:attributes()
        local item = items.plain(a.ITEM)
        if a.ITEM and item == "" then
            notes[#notes + 1] = "A balloon without an item number was left out."
        elseif a.ITEM then
            local row = by_item[item]
            if not row then
                row = {item = item, balloons = 0, total = 0, NAME = "", MATERIAL = "", STANDARD = "", blocks = {}}
                by_item[item] = row
                rows[#rows + 1] = row
            end
            row.balloons = row.balloons + 1
            local qty = items.plain(a.QTY)
            if qty ~= "" then
                local n = items.quantity(qty)
                if n then
                    row.total = row.total + n
                    row.counted = true
                else
                    notes[#notes + 1] = "Item " .. item .. ": \"" .. qty .. "\" is not a quantity."
                end
            end
            local block = items.plain(a.BLOCK)
            local key = block:lower()
            if block ~= "" and not row.blocks[key] then row.blocks[key] = "named" end
            if block ~= "" and qty == "" and row.blocks[key] ~= "counted" then
                counts = counts or counted_blocks(drawing)
                row.blocks[key], row.counted, counting = "counted", true, true
                if counts[key] then
                    row.total = row.total + counts[key].n
                else
                    notes[#notes + 1] = "Item " .. item .. ": the block " .. block .. " is not in the drawing."
                end
                if item_of[key] then
                    notes[#notes + 1] = "The block " .. block .. " is counted for item " .. item_of[key] .. " and for item " .. item .. "."
                end
                item_of[key] = item
            end
            for _, tag in ipairs({"NAME", "MATERIAL", "STANDARD"}) do
                local value = items.plain(a[tag])
                if row[tag] == "" then
                    row[tag] = value
                elseif value ~= "" and value ~= row[tag] then
                    notes[#notes + 1] = "Item " .. item .. ": " .. tag .. " is \"" .. row[tag] .. "\" and \"" .. value ..
                                            "\". The first is used."
                end
            end
        end
    end
    for _, row in ipairs(rows) do
        row.QTY = row.counted and items.number(row.total) or ""
        if row.balloons > 1 then
            notes[#notes + 1] = "Item " .. row.item .. " has " .. row.balloons .. " balloons, quantity " ..
                                    (row.QTY == "" and "not given" or row.QTY .. " in all") .. "."
        end
        row.ITEM = row.item
    end
    table.sort(rows, before)
    if counting then -- a drawing whose parts are blocks: say which have no balloon
        local left = {}
        for key, c in pairs(counts) do
            if c.model and not item_of[key] and items.is_part(c.block) then left[#left + 1] = c.block .. " (" .. c.n .. ")" end
        end
        table.sort(left)
        if #left > 0 then
            notes[#notes + 1] = "Not counted for any item: " .. table.concat(left, ", ", 1, math.min(#left, 8)) ..
                                    (#left > 8 and " and " .. #left - 8 .. " more." or ".")
        end
    end
    return rows, notes
end

--- The number after the highest one.
function items.next_free(rows)
    local top = 0
    for _, row in ipairs(rows) do
        local n = tonumber(row.item:match("^%d+"))
        if n and n < 1e9 then top = math.max(top, n) end
    end
    return string.format("%.0f", top + 1)
end

return items
