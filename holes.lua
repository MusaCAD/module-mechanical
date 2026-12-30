-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SCREWHOLE: holes for screws, seen from above or in section: clearance holes (ISO 273), tapped
-- holes, and counterbores and countersinks for socket and countersunk heads. HOLECHART: a tag at
-- each of these holes and a table of where they are.

local grid = require "grid"
local items = require "items"
local session = require "session"
local sketch = require "sketch"

local holes = {}

-- ISO 273, medium series: the clearance hole for each thread size.
local CLEARANCE = {
    M3 = 3.4, M4 = 4.5, M5 = 5.5, M6 = 6.6, M8 = 9, M10 = 11, M12 = 13.5, M14 = 15.5, M16 = 17.5, M18 = 20,
    M20 = 22, M22 = 24, M24 = 26, M27 = 30, M30 = 33, M36 = 39, M42 = 45, M48 = 52,
}
local PITCH = {
    M3 = 0.5, M4 = 0.7, M5 = 0.8, M6 = 1, M8 = 1.25, M10 = 1.5, M12 = 1.75, M14 = 2, M16 = 2, M18 = 2.5, M20 = 2.5,
    M22 = 2.5, M24 = 3, M27 = 3, M30 = 3.5, M36 = 4, M42 = 4.5, M48 = 5,
}
-- Counterbores for the heads of ISO 4762 screws, as commonly made: the diameter. The depth starts as
-- the head's height and half a millimetre.
local COUNTERBORE = {M3 = 6.5, M4 = 8, M5 = 10, M6 = 11, M8 = 15, M10 = 18, M12 = 20, M14 = 24, M16 = 26, M20 = 33, M24 = 40}

holes.KINDS = {"Clearance", "Tapped", "Counterbore", "Countersink"}

local function width(size) return tonumber(size:match("^M(%d+)$")) end

--- The sizes a kind of hole is made for, small first.
function holes.sizes(kind)
    local list = {}
    for size in pairs(kind == "Counterbore" and COUNTERBORE or CLEARANCE) do list[#list + 1] = size end
    table.sort(list, function(a, b) return width(a) < width(b) end)
    return list
end

--- What a hole starts with: its diameters and depths, by kind and size.
function holes.defaults(kind, size)
    local d, p = width(size), PITCH[size]
    local v = {through = true, depth = 2 * d, diameter = CLEARANCE[size]}
    if kind == "Tapped" then
        v.through, v.thread = false, 1.5 * d
        v.diameter = d - p -- the tap drill
        v.depth = math.ceil((v.thread + 4 * p) * 2) / 2
    elseif kind == "Counterbore" then
        v.head, v.head_depth = COUNTERBORE[size], d + 0.5
    elseif kind == "Countersink" then
        v.head = math.ceil(2.24 * d * 10 + 2) / 10 -- ISO 10642 heads are 2.24 d across, at most
    end
    return v
end

--- The note that says what the hole is, such as "M8 - 6H, 12 deep, drill 6.8 x 17 deep".
function holes.note(kind, size, v)
    local n = items.number
    if kind == "Tapped" then
        return size .. " - 6H, " .. (v.through and "through" or n(v.thread) .. " deep") ..
                   (v.through and "" or ", drill %%c" .. n(v.diameter) .. " x " .. n(v.depth) .. " deep")
    end
    local text = "%%c" .. n(v.diameter) .. (v.through and " through" or " x " .. n(v.depth) .. " deep")
    if kind == "Counterbore" then
        text = text .. ", counterbore %%c" .. n(v.head) .. " x " .. n(v.head_depth) .. " deep"
    elseif kind == "Countersink" then
        text = text .. ", countersink %%c" .. n(v.head) .. " x 90%%d"
    end
    return text
end

-- The drill point: 118 degrees, from a diameter at a depth below the top.
local function point(s, diameter, depth)
    local tip = diameter / 2 * math.tan(math.rad(31))
    s:line(-diameter / 2, -depth, 0, -depth - tip)
    s:line(diameter / 2, -depth, 0, -depth - tip)
end

--- The hole as a sketch with its middle at 0, 0; in section the top of the part is at y = 0. `v` has
--- the diameters and depths from holes.defaults, through or not, and the part's thickness.
function holes.sketch(kind, size, v, view)
    local d, p = width(size), PITCH[size]
    if not d or not p then error(size .. " is not a thread size of these holes.", 0) end
    local s = sketch.new()
    local r = v.diameter / 2
    local reach
    if view == "Top" then
        if kind == "Tapped" then
            s:circle(0, 0, r)
            s:arc(0, 0, d / 2, 0, 1.5 * math.pi, "thin")
            reach = d / 2
        else
            s:circle(0, 0, r)
            if v.head then s:circle(0, 0, v.head / 2) end
            reach = (v.head or v.diameter) / 2
        end
        s:line(-reach - 2, 0, reach + 2, 0, "center")
        s:line(0, -reach - 2, 0, reach + 2, "center")
    else
        local bottom = v.through and v.thickness or v.depth
        if not (bottom and bottom > 0) then error("the depth must be more than 0", 0) end
        local top = 0
        if kind == "Counterbore" then
            local hr = v.head / 2
            s:line(-hr, 0, -hr, -v.head_depth)
            s:line(hr, 0, hr, -v.head_depth)
            s:line(-hr, -v.head_depth, -r, -v.head_depth)
            s:line(hr, -v.head_depth, r, -v.head_depth)
            top = v.head_depth
        elseif kind == "Countersink" then
            local hr = v.head / 2
            top = hr - r -- 90 degrees
            s:line(-hr, 0, -r, -top)
            s:line(hr, 0, r, -top)
        end
        s:line(-r, -top, -r, -bottom)
        s:line(r, -top, r, -bottom)
        if kind == "Tapped" then
            local deep = v.through and bottom or v.thread
            s:line(-d / 2, 0, -d / 2, -deep, "thin")
            s:line(d / 2, 0, d / 2, -deep, "thin")
            if not v.through then s:line(-d / 2, -deep, d / 2, -deep) end
        end
        if not v.through then
            s:line(-r, -bottom, r, -bottom, "thin")
            point(s, v.diameter, bottom)
        end
        s:line(0, 2, 0, -bottom - (v.through and 2 or v.diameter / 2 * math.tan(math.rad(31)) + 2), "center")
    end
    s:hidden("HOLE", holes.note(kind, size, v))
    s:hidden("SIZE", size)
    s:hidden("KIND", kind)
    return s
end

--- A drilled hole of any diameter, through, from above.
function holes.plain(diameter)
    if not (diameter > 0) then error("the diameter must be more than 0", 0) end
    local s, reach = sketch.new(), diameter / 2
    s:circle(0, 0, reach)
    s:line(-reach - 2, 0, reach + 2, 0, "center")
    s:line(0, -reach - 2, 0, reach + 2, "center")
    s:hidden("HOLE", "%%c" .. items.number(diameter) .. " through")
    s:hidden("SIZE", items.number(diameter))
    s:hidden("KIND", "Plain")
    return s
end

local last = {kind = "Clearance", size = "M8", view = "Top", through = true, thickness = 10, angle = 0}

function holes.command()
    local size, v0 -- the thread the fields were made for, and its own diameters
    local function fields(v, key)
        local kind = v.kind
        size = v.size or last.size
        if not (kind == "Counterbore" and COUNTERBORE[size] or kind ~= "Counterbore" and CLEARANCE[size]) then size = "M8" end
        v0 = holes.defaults(kind, size)
        local fresh = key == "kind" or key == "size"
        local through = kind ~= "Tapped" and last.through
        if v.through ~= nil and key ~= "kind" then through = v.through end
        local every = not session.live -- the fields stay, so all of them are there
        local list = {
            {key = "size", label = "Thread", type = "choice", choices = holes.sizes(kind), default = size, remakes = true},
            {key = "view", label = "View", type = "choice", choices = {"Top", "Section"}, default = last.view},
            {key = "through", label = "Through", type = "check", default = through, fresh = key == "kind", remakes = true},
        }
        if through or every then list[#list + 1] = {key = "thickness", label = "Part thickness", type = "number", default = last.thickness} end
        list[#list + 1] = {key = "diameter", label = kind == "Tapped" and "Drill" or "Diameter", type = "number", default = v0.diameter, fresh = fresh}
        if not through or every then
            list[#list + 1] = {key = "depth", label = kind == "Tapped" and "Drill depth" or "Depth", type = "number", default = v0.depth, fresh = fresh}
        end
        if kind == "Tapped" and (not through or every) then list[#list + 1] = {key = "thread", label = "Thread depth", type = "number", default = v0.thread, fresh = fresh} end
        if v0.head then list[#list + 1] = {key = "head", label = kind == "Counterbore" and "Counterbore" or "Countersink", type = "number", default = v0.head, fresh = fresh} end
        if v0.head_depth then list[#list + 1] = {key = "head_depth", label = "Counterbore depth", type = "number", default = v0.head_depth, fresh = fresh} end
        list[#list + 1] = {key = "angle", label = "Angle", type = "number", default = last.angle}
        return list
    end
    -- An older Musa CAD keeps the first fields: another thread brings its own diameters all the
    -- same, unless they were changed.
    local function values_of(values)
        local v = {}
        for k, x in pairs(values) do v[k] = x end
        if values.size ~= size then
            for k, x in pairs(holes.defaults(values.kind, values.size)) do
                if values[k] == v0[k] then v[k] = x end
            end
            v.through = values.through
        end
        for k, x in pairs(v0) do if v[k] == nil then v[k] = x end end -- what has no field now
        v.thickness = v.thickness or last.thickness
        return v
    end
    local function words(v) return (holes.note(v.kind, v.size, v):gsub("%%%%c", "Ø"):gsub("%%%%d", "°")) .. "." end
    local function drawing(values)
        local v = values_of(values)
        return holes.sketch(v.kind, v.size, v, v.view):drawing("HOLE_" .. v.kind:upper() .. "_" .. v.size .. "_" .. v.view:upper(),
                                                              {angle = math.rad(v.angle)}), words(v)
    end
    local v = session.form("Hole for a Screw", {{key = "kind", label = "Hole", choices = holes.KINDS, default = last.kind}}, fields, drawing)
    if not v then return end
    local kind, values = v.kind, values_of(v)
    if values.diameter <= 0 or (values.head and values.head <= values.diameter) then
        cad.echo("The head's diameter must be more than the hole's.")
        return
    end
    if kind == "Tapped" and not values.through and values.depth < values.thread then
        cad.echo("The drill must go at least as deep as the thread.")
        return
    end
    last = {kind = kind, size = values.size, view = values.view, through = values.through, thickness = values.thickness, angle = values.angle}
    local d = drawing(v)
    local at = ask.point("Specify the middle of the hole", {preview = d})
    if not at then return end
    cad.place(d, at)
    cad.echo(words(values))
end

-- ---- HOLECHART ----

local CHART = {
    {tag = "TAG", heading = "Hole"}, {tag = "X", heading = "X"}, {tag = "Y", heading = "Y"}, {tag = "HOLE", heading = "Description"},
}
local chart_height = 2.5

--- The holes of the open space seen from above, with their places from an origin, by rows of the
--- chart: the same hole has the same letter, and the holes are numbered from the origin outwards.
function holes.rows(drawing, origin)
    local found = {}
    local space = drawing:space()
    for _, r in ipairs(drawing:references("HOLE_*")) do
        local a = r:attributes()
        if r.space == space and a.HOLE and r.block:upper():find("_TOP_") then
            found[#found + 1] = {x = r.position.x - origin.x, y = r.position.y - origin.y, note = a.HOLE}
        end
    end
    table.sort(found, function(a, b)
        if math.abs(a.y - b.y) > 1e-6 then return a.y < b.y end
        return a.x < b.x
    end)
    local letters, count, rows = {}, {}, {}
    for _, h in ipairs(found) do
        if not letters[h.note] then
            local n = 0
            for _ in pairs(letters) do n = n + 1 end
            letters[h.note] = n < 26 and string.char(65 + n) or "Z" .. (n - 25)
        end
        local letter = letters[h.note]
        count[letter] = (count[letter] or 0) + 1
        rows[#rows + 1] = {
            TAG = letter .. count[letter], X = string.format("%.2f", h.x), Y = string.format("%.2f", h.y), HOLE = h.note,
            at = {x = h.x + origin.x, y = h.y + origin.y},
        }
    end
    return rows
end

function holes.chart()
    local drawing = cad.current()
    local origin = ask.point("Specify the origin of the chart")
    if not origin then return end
    local rows = holes.rows(drawing, origin)
    if #rows == 0 then
        cad.echo("No hole seen from above is in this space. SCREWHOLE draws them.")
        return
    end
    local v = ask.form("Hole Chart", {{key = "height", label = "Text height", type = "number", default = chart_height}},
                       function(values) return grid.draw(CHART, rows, values.height):drawing("HOLECHART") end)
    if not v then return end
    chart_height = v.height
    local d = grid.draw(CHART, rows, v.height, {own = {ORIGIN = string.format("%.6g,%.6g", origin.x, origin.y)}}):drawing("HOLECHART")
    local at = ask.point("Specify the upper left corner", {preview = d})
    if not at then return end
    cad.place(d, at)
    -- The tags beside the holes, and the origin's mark.
    local tags = cad.drawing()
    for _, row in ipairs(rows) do
        tags:text({row.at.x - origin.x + v.height * 0.8, row.at.y - origin.y + v.height * 0.8}, row.TAG, {height = v.height})
    end
    local m = 2 * v.height
    tags:line({-m, 0}, {m, 0})
    tags:line({0, -m}, {0, m})
    tags:text({m * 0.6, -m * 0.9}, "0,0", {height = v.height * 0.8})
    cad.place(tags, origin)
    cad.echo(#rows .. (#rows == 1 and " hole" or " holes") .. " in the chart.")
end

return holes
