-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- DETAILVIEW: a circle round a place of the drawing with a letter, and the place drawn again larger.
-- Lines, arcs, circles, ellipses and polylines are cut at the circle.

local clip = require "clip"
local frame = require "frame"
local items = require "items"
local sketch = require "sketch"

local last = {scale = "2:1", edge = true, height = 3.5}

-- The first letter that no detail and no section of the drawing has.
local function next_letter(drawing)
    local used = {}
    for _, r in ipairs(drawing:references("DETAIL*")) do used[items.plain(r:attributes().DETAIL)] = true end
    for _, r in ipairs(drawing:references("SECTIONLINE_*")) do used[items.plain(r:attributes().LETTER)] = true end
    for i = 26, 1, -1 do -- details start from the end of the alphabet, sections from its start
        local letter = string.char(64 + i)
        if letter ~= "I" and letter ~= "O" and not used[letter] then return letter end
    end
    return "Z"
end

-- Copies what is inside the circle into `d`, moved to 0, 0 and `k` times as large. Gives the new
-- objects and how many old ones could not be copied.
local function copy_inside(d, drawing, middle, radius, k)
    local region = clip.region({kind = "circle", center = middle, radius = radius})
    local space, out, left, known = drawing:space(), {}, {}, {}
    local function skipped(why) left[why] = (left[why] or 0) + 1 end
    for _, o in ipairs(drawing:objects()) do
        local ok, low, high = pcall(o.bounds, o)
        if o.space == space and ok and low and low.x <= middle.x + radius and high.x >= middle.x - radius and
            low.y <= middle.y + radius and high.y >= middle.y - radius then
            local g = o.geometry
            local pieces = clip.pieces(g)
            if pieces then
                for _, p in ipairs(pieces) do
                    for _, cut in ipairs(clip.cut(p, region)) do
                        if cut[2] == "in" then out[#out + 1] = clip.same_look(d, clip.draw(d, cut[1], -middle.x, -middle.y, k), o) end
                    end
                end
            elseif g.kind == "block" then
                local whole = true
                for _, c in ipairs({{low.x, low.y}, {low.x, high.y}, {high.x, low.y}, {high.x, high.y}}) do
                    whole = whole and clip.side(region, c[1], c[2]) == "in"
                end
                local name = o.block
                if not items.is_part(name) and not name:find("^HOLE_") and not name:find("^KEYWAY_") then
                    -- balloons, symbols and tables belong to the view they were drawn for
                elseif whole and name ~= "" and name:sub(1, 1) ~= "*" then
                    -- The block of this name in the open drawing takes the place of this one.
                    if not known[name] then
                        d:block(name, {d:line({0, 0}, {1, 0})}, {0, 0})
                        known[name] = true
                    end
                    local new = d:insert(name, {(o.position.x - middle.x) * k, (o.position.y - middle.y) * k},
                                         {scale = o.scale_factor * k, angle = o.angle})
                    out[#out + 1] = clip.same_look(d, new, o)
                else
                    skipped("block")
                end
            elseif g.kind == "other" then
                skipped("hatch or other object")
            end
        end
    end
    return out, left
end

return function()
    local drawing = cad.current()
    local middle = ask.point("Specify the middle of the detail")
    if not middle then return end
    local edge = ask.point("Specify a point on its circle", {from = middle})
    if not edge then return end
    local radius = math.sqrt((edge.x - middle.x) ^ 2 + (edge.y - middle.y) ^ 2)
    if radius < 1e-9 then return end
    local v = ask.form("Detail", {
        {key = "letter", label = "Letter", default = next_letter(drawing)},
        {key = "scale", label = "Scale, such as 2:1", default = last.scale},
        {key = "edge", label = "Circle round the detail", type = "check", default = last.edge},
        {key = "height", label = "Text height", type = "number", default = last.height},
    })
    if not v then return end
    local letter = items.plain(v.letter)
    if not letter:match("^%u+$") then cad.echo("A detail is named with capital letters, such as Z.") return end
    local smaller, scale = frame.scale(v.scale)
    if not smaller then cad.echo(scale) return end
    local h, k = v.height, 1 / smaller
    if not (h > 0 and h < 1e6) then cad.echo("The text height must be more than 0.") return end
    last = {scale = scale, edge = v.edge, height = h}

    local name_at = ask.point("Specify the place of the letter", {from = middle})
    if not name_at then return end
    local s = sketch.new()
    s:circle(0, 0, radius, "thin")
    local nx, ny = name_at.x - middle.x, name_at.y - middle.y
    local far = math.sqrt(nx * nx + ny * ny)
    local reach = 0.8 * h + cad.text_width(letter, h) / 2
    if far > radius + reach then
        s:line(nx / far * radius, ny / far * radius, nx - nx / far * reach, ny - ny / far * reach, "thin")
    end
    s:value("DETAIL", letter, nx, ny, h, {align = "middle", prompt = "Letter of the detail"})
    s:hidden("SCALE", scale)

    -- The detail stands in one block, so it can be moved in one piece.
    local d = cad.drawing()
    local out, left = copy_inside(d, drawing, middle, radius, k)
    if #out == 0 then cad.echo("There is nothing in the circle that can be drawn again.") return end
    if v.edge then
        out[#out + 1] = d:circle({0, 0}, radius * k)
        out[#out].lineweight = 0.18
    end
    local text = letter .. " (" .. scale .. ")"
    out[#out + 1] = d:attribute({0, radius * k + 1.5 * h}, "VIEW", "", {height = h, align = "middle", prompt = "Detail view"})
    out[#out + 1] = d:attribute({0, 0}, "DETAIL", "", {height = h, hidden = true})
    out[#out + 1] = d:attribute({0, 0}, "SCALE", "", {height = h, hidden = true})
    local n = 1 -- a detail is what the drawing was like then, so each has a block of its own
    local taken = drawing:block_counts()
    local name = "DETAILVIEW_" .. letter .. "_" .. n
    while taken[name] or #drawing:references(name) > 0 do
        n = n + 1
        name = "DETAILVIEW_" .. letter .. "_" .. n
    end
    d:block(name, out, {0, 0})
    d:insert(name, {0, 0}, {attributes = {VIEW = text, DETAIL = letter, SCALE = scale}})
    local at = ask.point("Specify the middle of the enlarged detail", {preview = d})
    if not at then return end
    cad.place(s:drawing("DETAIL"), middle)
    cad.place(d, at)
    for what, count in pairs(left) do
        cad.echo(count .. " " .. what .. (count == 1 and " was" or "s were") .. " left out" ..
                     (what == "block" and ": a block that crosses the circle cannot be cut. Explode it first." or "."))
    end
    cad.echo("Detail " .. text .. ". Dimensions in it measure " .. items.number(k) .. " times the size: give them a scale of " ..
                 items.number(1 / k) .. ".")
end
