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

--- The rows of the parts list from the balloons in `drawing`, sorted, and notes on what does not
--- agree. Balloons of one item share a row: their quantities are added, and an empty value
--- takes the one another balloon has.
function items.rows(drawing)
    local rows, by_item, notes = {}, {}, {}
    for _, r in ipairs(drawing:references("BALLOON_*")) do
        local a = r:attributes()
        local item = items.plain(a.ITEM)
        if a.ITEM and item == "" then
            notes[#notes + 1] = "A balloon without an item number was left out."
        elseif a.ITEM then
            local row = by_item[item]
            if not row then
                row = {item = item, balloons = 0, total = 0, NAME = "", MATERIAL = "", STANDARD = ""}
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
