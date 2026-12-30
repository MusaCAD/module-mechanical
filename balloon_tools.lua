-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- BALLOONALL numbers every part of the drawing that is a block, BALLOONALIGN puts balloons in a row,
-- and BALLOONNUMBER gives them new numbers in the order they are picked.

local balloon = require "balloon"
local items = require "items"
local pick = require "pick"

local tools = {}

local function middle_of(r)
    local ok, low, high = pcall(r.bounds, r)
    if ok and low then return {x = (low.x + high.x) / 2, y = (low.y + high.y) / 2} end
    return r.position
end

-- A balloon of the drawing: its place, values, height and radius from the name of its block.
local function read(r)
    local a = r:attributes()
    local h, wide = r.block:match("^BALLOON_([%d.]+)_(%d+)_B")
    h, wide = tonumber(h), tonumber(wide)
    if not a.ITEM or not h or not wide then return end
    local scale = r.scale_factor or 1
    return {
        object = r, at = r.position, values = {item = a.ITEM, qty = a.QTY, name = a.NAME, material = a.MATERIAL, standard = a.STANDARD, block = a.BLOCK, height = h * scale},
        radius = h * wide / 100 * scale,
    }
end

-- The loose line that goes from the part to each balloon, and the dot at its end.
local function find_leaders(drawing, balloons)
    local space = drawing:space()
    local dots = {}
    for _, o in ipairs(drawing:objects()) do
        if o.space == space then
            local g = o.geometry
            if g.kind == "polyline" and g.closed and #g.points == 2 then
                dots[#dots + 1] = {object = o, x = (g.points[1].x + g.points[2].x) / 2, y = (g.points[1].y + g.points[2].y) / 2,
                                   wide = math.abs(g.points[1].x - g.points[2].x)}
            elseif g.kind == "line" or (g.kind == "polyline" and not g.closed and #g.points == 5) then
                local from, edge = g.kind == "line" and g.a or g.points[2], g.kind == "line" and g.b or g.points[5]
                for _, b in ipairs(balloons) do
                    local slack = 1e-4 * b.radius
                    local far = math.sqrt((edge.x - b.at.x) ^ 2 + (edge.y - b.at.y) ^ 2)
                    local whole = math.sqrt((from.x - b.at.x) ^ 2 + (from.y - b.at.y) ^ 2)
                    local length = math.sqrt((from.x - edge.x) ^ 2 + (from.y - edge.y) ^ 2)
                    if not b.leader and math.abs(far - b.radius) < slack and math.abs(whole - length - b.radius) < slack then
                        b.leader, b.from, b.ending = o, from, g.kind == "line" and "None" or "Arrow"
                    end
                end
            end
        end
    end
    for _, b in ipairs(balloons) do
        for _, dot in ipairs(dots) do
            if b.from and b.ending == "None" and math.abs(dot.x - b.from.x) + math.abs(dot.y - b.from.y) < 1e-6 * b.radius + 1e-9 and
                dot.wide < 0.5 * b.radius then
                b.dot, b.ending = dot.object, "Dot"
            end
        end
    end
end

-- Takes the balloon away and draws it at another place or with other values.
local function redraw(b, at, values)
    local old = {b.object}
    if b.leader then old[#old + 1] = b.leader end
    if b.dot then old[#old + 1] = b.dot end
    cad.erase(old)
    local v = {}
    for key, value in pairs(b.values) do v[key] = value or "" end
    for key, value in pairs(values or {}) do v[key] = value end
    if b.from then
        local way = {x = at.x - b.from.x, y = at.y - b.from.y}
        local d, radius = balloon.draw(v, way)
        balloon.add_leader(d, way, radius, v.height, b.ending)
        cad.place(d, b.from)
    else
        cad.place((balloon.draw(v)), at)
    end
end

local function all(drawing)
    local list = {}
    for _, r in ipairs(drawing:references("BALLOON_*")) do
        local b = r.space == drawing:space() and read(r)
        if b then list[#list + 1] = b end
    end
    return list
end

--- Parts were drawn again as other blocks: the balloons that count the old ones count the new
--- ones, and take their names. `before` and `after` have the block and the values of each part.
function tools.follow(drawing, before, after)
    local left, done = {}, {}
    for block, n in pairs(drawing:block_counts()) do left[block:lower()] = n end
    for _, b in ipairs(before) do left[b.block:lower()] = (left[b.block:lower()] or 0) - 1 end
    -- The new part of each old one: of the same kind, and the same one where it did not change.
    local pairs_of, taken = {}, {}
    local function kind_of(block) return block:upper():match("^PART_%a+%d+") or block:upper():match("^%u+") or "" end
    for _, same in ipairs({function(a, b) return a:lower() == b:lower() end, function(a, b) return kind_of(a) == kind_of(b) end, function() return true end}) do
        for _, b in ipairs(before) do
            for i, a in ipairs(after) do
                if not pairs_of[b] and not taken[i] and same(b.block, a.block) then pairs_of[b], taken[i] = a, true end
            end
        end
    end
    for _, b in ipairs(before) do
        local key, new = b.block:lower(), pairs_of[b]
        if new and key ~= new.block:lower() and left[key] <= 0 and not done[key] then -- a copy of the part still needs its balloon
            done[key] = true
            for _, r in ipairs(drawing:references("BALLOON_*")) do
                local a = r.space == drawing:space() and read(r)
                if a and items.plain(a.values.block):lower() == key then
                    find_leaders(drawing, {a})
                    local values = {block = new.block}
                    for _, tag in ipairs({"NAME", "MATERIAL", "STANDARD"}) do
                        if items.plain(a.values[tag:lower()]) == items.plain(b.values[tag]) then values[tag:lower()] = new.values[tag] or "" end
                    end
                    redraw(a, a.at, values)
                end
            end
        end
    end
end

-- The balloon under or near a point the user picked.
local function at_point(list, p)
    local best, found = math.huge, nil
    for _, b in ipairs(list) do
        local far = math.sqrt((p.x - b.at.x) ^ 2 + (p.y - b.at.y) ^ 2)
        if far <= b.radius * 1.2 and far < best then best, found = far, b end
    end
    return found
end

-- Asks for balloons until Enter; `each` is told of every one.
local function choose(list, first, next_one, each)
    local chosen, known = {}, {}
    while true do
        local p = ask.point(#chosen == 0 and first or next_one)
        if not p then break end
        local b = at_point(list, p)
        if not b then cad.echo("There is no balloon there.")
        elseif not known[b] then
            known[b] = true
            chosen[#chosen + 1] = b
            if each then each(b, #chosen) end
        end
    end
    return chosen
end

local last = {gap = 0, height = 3.5, ending = "Dot"}

function tools.align()
    local drawing = cad.current()
    local list = all(drawing)
    if #list == 0 then cad.echo("There is no balloon in this space.") return end
    local chosen = choose(list, "Specify a balloon, or Enter for all of them", "Specify the next balloon, or Enter to end")
    if #chosen == 0 then chosen = list end
    local a = ask.point("Specify the first point of the row")
    if not a then return end
    local b = ask.point("Specify the way the row goes", {from = a})
    if not b then return end
    local ux, uy = pick.way(a, b)
    if not ux then return end
    local gap = ask.number("Specify the distance between the balloons, or 0 to keep them where they are along the row", last.gap)
    if not gap then return end
    if gap < 0 then cad.echo("The distance cannot be less than 0.") return end
    last.gap = gap
    find_leaders(drawing, chosen)
    local function along(p) return (p.x - a.x) * ux + (p.y - a.y) * uy end
    -- In the order of the parts, so that the leaders do not cross.
    for _, c in ipairs(chosen) do c.along = along(gap > 0 and c.from or c.at) end
    table.sort(chosen, function(x, y) return x.along < y.along end)
    for i, c in ipairs(chosen) do
        local t = gap > 0 and (i - 1) * gap or c.along
        redraw(c, {x = a.x + ux * t, y = a.y + uy * t})
    end
    cad.echo(#chosen .. (#chosen == 1 and " balloon is" or " balloons are") .. " in the row.")
end

function tools.number()
    local drawing = cad.current()
    local list = all(drawing)
    if #list == 0 then cad.echo("There is no balloon in this space.") return end
    local start = ask.number("Specify the first number", 1)
    if not start then return end
    if start < 0 or start ~= math.floor(start) then cad.echo("The first number is a whole number.") return end
    local new, count = {}, 0
    choose(list, "Specify the balloon to be number " .. items.number(start), "Specify the next balloon, or Enter to end", function(b)
        local old = items.plain(b.values.item)
        if new[old] then
            cad.echo("Item " .. old .. " has its new number already: " .. new[old] .. ".")
        else
            new[old] = items.number(start + count)
            count = count + 1
            cad.echo("Item " .. old .. " becomes " .. new[old] .. ".")
        end
    end)
    if count == 0 then return end
    -- An item that was not picked must not keep a number that is given away now.
    local taken, free = {}, start + count
    for _, number in pairs(new) do taken[number] = true end
    local kept = {}
    for _, b in ipairs(list) do if not new[items.plain(b.values.item)] then kept[items.plain(b.values.item)] = true end end
    local moved = {}
    for item in pairs(kept) do if taken[item] then moved[#moved + 1] = item end end
    table.sort(moved)
    for _, item in ipairs(moved) do
        while taken[items.number(free)] or kept[items.number(free)] do free = free + 1 end
        new[item] = items.number(free)
        taken[new[item]] = true
        cad.echo("Item " .. item .. " was not picked, and becomes " .. new[item] .. ".")
    end
    find_leaders(drawing, list)
    for _, b in ipairs(list) do
        local item = new[items.plain(b.values.item)]
        if item and item ~= items.plain(b.values.item) then redraw(b, b.at, {item = item}) end
    end
    cad.echo("Run PARTSLIST to bring the parts list up to date.")
end

function tools.every()
    local drawing = cad.current()
    local rows = items.rows(drawing)
    local known = {}
    for _, row in ipairs(rows) do for block in pairs(row.blocks) do known[block] = true end end
    local parts, seen = {}, {}
    for _, r in ipairs(drawing:references("*")) do
        local key = r.block:lower()
        if r.space == drawing:space() and items.is_part(r.block) and r.block:sub(1, 1) ~= "*" and not known[key] and not seen[key] then
            seen[key] = true
            parts[#parts + 1] = {object = r, at = middle_of(r)}
        end
    end
    if #parts == 0 then cad.echo("Every part that is a block has a balloon.") return end
    local a = ask.point("Specify the first point of the row of balloons")
    if not a then return end
    local b = ask.point("Specify the way the row goes", {from = a})
    if not b then return end
    local ux, uy = pick.way(a, b)
    if not ux then return end
    local v = ask.form("Balloons", {
        {key = "gap", label = "Distance between them", type = "number", default = last.gap > 0 and last.gap or 4 * last.height},
        {key = "ending", label = "Leader ends with", type = "choice", choices = {"Dot", "Arrow", "None"}, default = last.ending},
        {key = "height", label = "Text height", type = "number", default = last.height},
    })
    if not v then return end
    if not (v.height > 0 and v.height < 1e6 and v.gap > 0) then cad.echo("The distance and the text height must be more than 0.") return end
    last = {gap = v.gap, ending = v.ending, height = v.height}
    for _, p in ipairs(parts) do p.along = (p.at.x - a.x) * ux + (p.at.y - a.y) * uy end
    table.sort(parts, function(x, y) return x.along < y.along end)
    local number = tonumber(items.next_free(rows))
    -- Parts that are the same but drawn from another side share a number.
    local by_name = {}
    for i, p in ipairs(parts) do
        local own = {}
        for tag, value in pairs(p.object:attributes()) do own[tag:upper()] = items.plain(value) end
        local name = own.NAME and own.NAME ~= "" and own.NAME or p.object.block
        local same = by_name[name]
        if not same then
            by_name[name] = items.number(number)
            number = number + 1
        end
        local way = {x = a.x + ux * (i - 1) * v.gap - p.at.x, y = a.y + uy * (i - 1) * v.gap - p.at.y}
        local d, radius = balloon.draw({item = by_name[name], name = name, qty = same and "0" or "", block = same and "" or p.object.block, material = own.MATERIAL,
                                        standard = own.STANDARD, height = v.height}, way)
        balloon.add_leader(d, way, radius, v.height, v.ending)
        cad.place(d, p.at)
        if same then cad.echo(name .. " is drawn in more than one way: only the first block is counted for item " .. same .. ".") end
    end
    cad.echo(#parts .. (#parts == 1 and " balloon." or " balloons.") .. " PARTSLIST draws the list from them.")
end

return tools
