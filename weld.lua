-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- WELDSYMBOL: an arrow to the joint, a reference line and the welds on it, after ISO 2553:
--
--            a5 |\ 6 x 50 (100)      the weld on the arrow's side
--   o-----------------------------<  111
--  /  - - - - - - - - - - - - - -    the other side's hang below the dashed line
-- /
--
-- System A has the dashed line. System B has none: the arrow's side is below the line and the
-- other side above it. Lengths here are for lettering of height 1, scaled as they are drawn.

local items = require "items"
local session = require "session"

local plain = items.plain
local NONE = "None"
local TALL = 1.4 -- a weld's symbol

-- Each draws its symbol from 0, 0 up. `line(points, bulges, closed)` adds a polyline. Gives the
-- width, and the face the finish goes on: its two ends.
local WELDS = {
    Fillet = function(line)
        line({{0, 0}, {0, TALL}, {TALL, 0}}, nil, true)
        return TALL, {0, TALL}, {TALL, 0}
    end,
    Square = function(line)
        line({{0, 0}, {0, TALL}})
        line({{0.5, 0}, {0.5, TALL}})
        return 0.5, {0, TALL}, {0.5, TALL}
    end,
    V = function(line)
        local half = TALL * math.tan(math.rad(30))
        line({{0, TALL}, {half, 0}, {2 * half, TALL}})
        return 2 * half, {0, TALL}, {2 * half, TALL}
    end,
    Bevel = function(line)
        line({{0, TALL}, {0, 0}, {TALL, TALL}})
        return TALL, {0, TALL}, {TALL, TALL}
    end,
    Y = function(line)
        local foot = 0.45 * TALL
        local half = TALL - foot
        line({{0, TALL}, {half, foot}, {2 * half, TALL}})
        line({{half, 0}, {half, foot}})
        return 2 * half, {0, TALL}, {2 * half, TALL}
    end,
    HalfY = function(line)
        local foot = 0.45 * TALL
        line({{0, 0}, {0, TALL}})
        line({{0, foot}, {TALL - foot, TALL}})
        return TALL - foot, {0, TALL}, {TALL - foot, TALL}
    end,
    U = function(line)
        local r = TALL / 2
        line({{0, TALL}, {2 * r, TALL}}, {1, 0})
        line({{r, 0}, {r, TALL - r}})
        return 2 * r, {0, TALL}, {2 * r, TALL}
    end,
    J = function(line)
        local r = TALL / 2
        line({{0, 0}, {0, TALL}})
        line({{0, TALL - r}, {r, TALL}}, {math.tan(math.pi / 8), 0})
        return r, {0, TALL}, {r, TALL}
    end,
    Plug = function(line)
        line({{0, 0}, {0, 1}, {2, 1}, {2, 0}})
        return 2, {0, 1}, {2, 1}
    end,
    Backing = function(line)
        line({{0, 0}, {TALL, 0}}, {-1, 0}, true)
        return TALL, {0, TALL / 2}, {TALL, TALL / 2}
    end,
    -- `center` is where the middle of a weld between two sheets stands: on the reference line when
    -- the weld is on neither side.
    Spot = function(line, center)
        local r = TALL / 2
        line({{0, center}, {TALL, center}}, {1, 1}, true)
        return TALL, {0, center + r}, {TALL, center + r}
    end,
    Seam = function(line, center)
        local r, over = TALL / 2, 0.25
        line({{over, center}, {over + TALL, center}}, {1, 1}, true)
        for _, y in ipairs({center - 0.22, center + 0.22}) do line({{0, y}, {TALL + 2 * over, y}}) end
        return TALL + 2 * over, {over, center + r}, {over + TALL, center + r}
    end,
}
local NAMES = {NONE, "Fillet", "Square", "V", "Bevel", "Y", "HalfY", "U", "J", "Plug", "Backing", "Spot", "Seam"}
local FINISHES = {NONE, "Flat", "Convex", "Concave"}

-- What was last used, shown again the next time.
local last = {
    arrow = "Fillet", arrow_size = "a5", arrow_length = "", arrow_finish = NONE,
    other = NONE, other_size = "", other_length = "", other_finish = NONE,
    around = false, site = false, tail = "", system = "A", height = 3.5,
}

local function side_of(v, key)
    if v[key] == NONE then return {weld = NONE, size = "", length = "", finish = NONE} end
    return {weld = v[key], size = plain(v[key .. "_size"]), length = plain(v[key .. "_length"]), finish = v[key .. "_finish"]}
end

local function same(a, b)
    return a.weld == b.weld and a.size == b.size and a.length == b.length and a.finish == b.finish
end

-- Draws the symbol into a new drawing, the end of its leader at `at`. `way` is 1 when the line
-- goes to the right from there, -1 to the left.
local function symbol(v, way, at)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("the text height must be more than 0", 0) end
    way = way or 1
    local arrow, other = side_of(v, "arrow"), side_of(v, "other")
    if arrow.weld == NONE and other.weld == NONE then error("choose a weld for one side at least", 0) end
    local tail = plain(v.tail)
    local both_same = same(arrow, other)
    local dashed = v.system == "A" and not both_same
    -- A spot or seam weld that is the same on both sides is between the sheets: one sign on the line.
    local between = both_same and (arrow.weld == "Spot" or arrow.weld == "Seam")
    -- Where a side's symbols stand, and whether they go up from there or down.
    if v.system == "A" then
        arrow.base, arrow.up, other.base, other.up = 0, 1, dashed and -0.5 or 0, -1
    else
        arrow.base, arrow.up, other.base, other.up = 0, -1, 0, 1
    end

    local function width(text) return text == "" and 0 or cad.text_width(text, h) / h end
    local function tenth(x) return math.ceil(x * 10 - 1e-9) / 10 end
    local sizes = math.max(width(arrow.size), width(other.size))
    local lengths = math.max(width(arrow.length), width(other.length))
    local first = 0.6 + (v.around and 0.4 or 0) + (sizes > 0 and tenth(sizes) + 0.3 or 0)

    -- The welds are drawn once to learn how wide they are.
    local widest = 0
    for _, side in ipairs({arrow, other}) do
        if side.weld ~= NONE then
            local w = WELDS[side.weld](function() end, 0)
            if side.weld == "Fillet" and side.finish ~= NONE then w = w + 0.4 end
            widest = math.max(widest, w)
        end
    end
    local after = first + widest + 0.3
    local long = tenth(after + (lengths > 0 and lengths + 0.3 or 0.3))
    local left = way > 0 and 0 or -long -- the line's left end; its symbols read from there
    -- The circle is at the leader's end: the room for it goes there.
    if way < 0 and v.around then first, after = first - 0.4, after - 0.4 end

    local d = cad.drawing()
    local parts, values = {}, {}
    local function scaled(points)
        local out = {}
        for i, p in ipairs(points) do out[i] = {p[1] * h, p[2] * h} end
        return out
    end
    local function line(points, options) parts[#parts + 1] = d:polyline(scaled(points), options) end
    local function value(tag, text, x, y, align, prompt)
        if text == "" then return end
        parts[#parts + 1] = d:attribute({x * h, y * h}, tag, "", {height = h, align = align, prompt = prompt})
        values[tag] = text
    end

    line({{left, 0}, {left + long, 0}})
    if dashed then
        local n = math.max(2, math.floor((long + 0.3) / 0.9 + 0.5)) -- dashes twice as long as the gaps
        local dash = long / (n + (n - 1) / 2)
        for i = 0, n - 1 do
            local x = left + i * 1.5 * dash
            line({{x, -0.5}, {x + dash, -0.5}})
        end
    end

    local function draw_side(side, tag)
        if side.weld == NONE then return end
        local x0 = left + first
        local function place(p) return {x0 + p[1], side.base + side.up * p[2]} end
        local function placed(points, bulges, closed)
            local out, turned = {}, bulges and {} or nil
            for i, p in ipairs(points) do out[i] = place(p) end
            for i, b in ipairs(bulges or {}) do turned[i] = b * side.up end
            line(out, {bulges = turned, closed = closed})
        end
        local _, a, b = WELDS[side.weld](placed, between and 0 or TALL / 2)
        if side.finish ~= NONE then
            local dx, dy = b[1] - a[1], b[2] - a[2]
            local l = math.sqrt(dx * dx + dy * dy)
            local gap = side.weld == "Backing" and 0.45 or 0.25 -- its middle is higher than its ends
            if side.finish == "Concave" then gap = gap + 0.1 end
            local nx, ny = -dy / l * gap, dx / l * gap
            local bulge = side.finish == "Flat" and 0 or side.finish == "Convex" and -0.35 or 0.35
            placed({{a[1] + nx, a[2] + ny}, {b[1] + nx, b[2] + ny}}, {bulge, 0})
        end
        local y = side.base + (side.up > 0 and 0.3 or -1.3)
        value(tag .. "_SIZE", side.size, left + first - 0.3, y, "right", "Size")
        value(tag .. "_LENGTH", side.length, left + after, y, "left", "Length")
    end
    draw_side(arrow, "ARROW")
    if not between then draw_side(other, "OTHER") end

    if v.around then parts[#parts + 1] = d:circle({0, 0}, 0.4 * h) end
    if v.site then
        line({{0, 0}, {0, 3.2}})
        parts[#parts + 1] = d:polyline(scaled({{0, 2.75}, {way * 1.2, 2.75}}), {widths = {{0.9 * h, 0}}})
    end
    if tail ~= "" then
        local x = way > 0 and left + long or left
        line({{x + way * 0.9, 0.9}, {x, 0}, {x + way * 0.9, -0.9}})
        value("TAIL", tail, x + way * 1.1, -0.5, way > 0 and "left" or "right", "Process")
    end

    -- What the symbol says, for other programs: the drawn welds are only lines.
    local function said(text) return text == NONE and "" or text end
    for _, own in ipairs({
        {"SYSTEM", v.system}, {"ARROW_WELD", said(arrow.weld)}, {"ARROW_FINISH", said(arrow.finish)},
        {"OTHER_WELD", said(other.weld)}, {"OTHER_FINISH", said(other.finish)},
        {"AROUND", v.around and "Yes" or ""}, {"SITE", v.site and "Yes" or ""},
    }) do
        parts[#parts + 1] = d:attribute({0, 0}, own[1], "", {height = h, hidden = true})
        values[own[1]] = own[2]
    end

    -- A drawing keeps one block of each name: everything that changes its shape is in the name.
    local function shape(side)
        if side.weld == NONE then return "-" end
        return side.weld .. (side.finish == NONE and "" or "-" .. side.finish) ..
                   (side.size ~= "" and "s" or "") .. (side.length ~= "" and "l" or "")
    end
    local name = string.format("WELD_%s_%s_%g_%s_%s_%.0f_%.0f_%.0f%s%s%s", v.system, way > 0 and "R" or "L", h, shape(arrow),
                               shape(other), first * 100, after * 100, long * 100, v.around and "_O" or "", v.site and "_F" or "",
                               tail ~= "" and "_T" or "")
    if both_same then name = name .. "_S" end
    name = session.add(d, parts, name)
    d:block(name, parts, {0, 0})
    d:insert(name, at or {0, 0}, {attributes = values})
    return d
end

-- From the joint at 0, 0 to the symbol, with a filled arrow on the joint.
local function add_leader(d, to, h)
    local length = math.sqrt(to.x ^ 2 + to.y ^ 2)
    if length <= h then
        if length > 0 then d:line({0, 0}, to) end
        return
    end
    d:polyline({{0, 0}, {to.x / length * h, to.y / length * h}, to}, {widths = {{0, 0.35 * h}}})
end

return function()
    local v = ask.form("Weld Symbol", {
        {key = "arrow", label = "Arrow side", type = "choice", choices = NAMES, default = last.arrow},
        {key = "arrow_size", label = "Size (a5, z7, s8)", default = last.arrow_size},
        {key = "arrow_length", label = "Length, or n x l (e)", default = last.arrow_length},
        {key = "arrow_finish", label = "Finish", type = "choice", choices = FINISHES, default = last.arrow_finish},
        {key = "other", label = "Other side", type = "choice", choices = NAMES, default = last.other},
        {key = "other_size", label = "Size", default = last.other_size},
        {key = "other_length", label = "Length, or n x l (e)", default = last.other_length},
        {key = "other_finish", label = "Finish", type = "choice", choices = FINISHES, default = last.other_finish},
        {key = "around", label = "Weld all around", type = "check", default = last.around},
        {key = "site", label = "Weld on site", type = "check", default = last.site},
        {key = "tail", label = "Process (111, 135)", default = last.tail},
        {key = "system", label = "System (A: dashed line)", type = "choice", choices = {"A", "B"}, default = last.system},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values) return symbol(values) end)
    if not v then return end
    local upright = symbol(v)
    last = v
    local joint = ask.point("Specify a point on the joint")
    if not joint then return end
    local place = ask.point("Specify the place of the symbol", {from = joint, preview = upright})
    if not place then return end
    local to = {x = place.x - joint.x, y = place.y - joint.y}
    local d = symbol(v, to.x < 0 and -1 or 1, to)
    add_leader(d, to, v.height)
    cad.place(d, joint)
end
