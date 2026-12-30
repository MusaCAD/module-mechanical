-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- TOLERANCEFRAME: a geometrical tolerance in its frame, as ISO 1101 shows it, on a leader.
-- DATUMSYMBOL: the letter of a datum in its frame, on a filled triangle, as in ISO 5459.

local clip = require "clip"
local items = require "items"
local leader = require "leader"
local session = require "session"
local sketch = require "sketch"

local frames = {}

-- The signs of the characteristics about 0, 0, for a frame of two units high.
local SIGN = {
    Straightness = function(s, l) l(-0.8, 0, 0.8, 0) end,
    Flatness = function(s, l) l(-0.75, -0.4, 0.35, -0.4) l(0.35, -0.4, 0.75, 0.4) l(0.75, 0.4, -0.35, 0.4) l(-0.35, 0.4, -0.75, -0.4) end,
    Roundness = function(s, l, c) c(0, 0, 0.6) end,
    Cylindricity = function(s, l, c)
        c(0, 0, 0.42)
        -- Two lines at 60 degrees that touch the circle.
        local ux, uy = math.cos(math.rad(60)), math.sin(math.rad(60))
        for _, side in ipairs({1, -1}) do
            local x, y = side * 0.42 * uy, -side * 0.42 * ux
            l(x - 0.75 * ux, y - 0.75 * uy, x + 0.75 * ux, y + 0.75 * uy)
        end
    end,
    LineProfile = function(s, l, c, a) a(0, -0.35, 0.75, 0, math.pi) end,
    SurfaceProfile = function(s, l, c, a) a(0, -0.35, 0.75, 0, math.pi) l(-0.75, -0.35, 0.75, -0.35) end,
    Parallelism = function(s, l) l(-0.65, -0.65, 0.1, 0.65) l(-0.1, -0.65, 0.65, 0.65) end,
    Perpendicularity = function(s, l) l(-0.75, -0.6, 0.75, -0.6) l(0, -0.6, 0, 0.65) end,
    Angularity = function(s, l) l(0.75, -0.5, -0.75, -0.5) l(-0.75, -0.5, 0.6, 0.55) end,
    Position = function(s, l, c) c(0, 0, 0.45) l(-0.8, 0, 0.8, 0) l(0, -0.8, 0, 0.8) end,
    Concentricity = function(s, l, c) c(0, 0, 0.32) c(0, 0, 0.65) end,
    Symmetry = function(s, l) l(-0.8, 0, 0.8, 0) l(-0.5, 0.35, 0.5, 0.35) l(-0.5, -0.35, 0.5, -0.35) end,
    Runout = function(s, l, c, a, arrow) arrow(-0.5, -0.6, 0.45, 0.6) end,
    TotalRunout = function(s, l, c, a, arrow) arrow(-0.75, -0.5, 0, 0.6) arrow(0, -0.5, 0.75, 0.6) l(-0.75, -0.5, 0, -0.5) end,
}
frames.SIGNS = {"Straightness", "Flatness", "Roundness", "Cylindricity", "LineProfile", "SurfaceProfile", "Parallelism", "Perpendicularity",
                "Angularity", "Position", "Concentricity", "Symmetry", "Runout", "TotalRunout"}
local ALONE = {Straightness = true, Flatness = true, Roundness = true, Cylindricity = true} -- these have no datum
local FREE = {LineProfile = true, SurfaceProfile = true, Position = true} -- these can do without one
local ZONES = {"None", "Diameter", "Sphere"}
local BEFORE = {None = "", Diameter = "%%c", Sphere = "S%%c"}

local function sign(s, name, x, y, h)
    SIGN[name](s, function(x1, y1, x2, y2) s:line(x + x1 * h, y + y1 * h, x + x2 * h, y + y2 * h) end,
               function(cx, cy, r) s:circle(x + cx * h, y + cy * h, r * h) end,
               function(cx, cy, r, from, to) s:arc(x + cx * h, y + cy * h, r * h, from, to) end,
               function(x1, y1, x2, y2)
                   local dx, dy = x2 - x1, y2 - y1
                   local far = math.sqrt(dx * dx + dy * dy)
                   local nx, ny = x2 - dx / far * 0.45, y2 - dy / far * 0.45
                   s:poly({{x + x2 * h, y + y2 * h}, {x + nx * h, y + ny * h}, {x + x1 * h, y + y1 * h}}, {widths = {{0, 0.3 * h}, {0, 0}}})
               end)
end

-- What stands in a cell: its text, and the letters in brackets, which are drawn in a circle.
local function parsed(text)
    local letters = {}
    local rest = items.plain(text):gsub("%s*%((%u)%)", function(l) letters[#letters + 1] = l return "" end)
    return rest, letters
end
local RING = 1.7 -- how much room a circled letter takes, in text heights

local function text_width(text, h) return text == "" and 0 or cad.text_width((text:gsub("%%%%c", "0")), h) end -- the sign is as wide as a digit
local function cell_width(cell, h)
    return math.max(2 * h, text_width(cell.text, h) + #cell.letters * RING * h + h)
end

-- The cells of one line: the tolerance and its datums. An error says what is wrong.
local function cells(name, tolerance, zone, datums)
    local text, letters = parsed(tolerance)
    if not text:match("^%d*[.,]?%d+") then error("The tolerance is a number, such as 0.05 or 0.1(M).", 0) end
    local out = {{text = BEFORE[zone or "None"] .. text, letters = letters}}
    if ALONE[name] then return out end
    for token in items.plain(datums):gmatch("[^,;]+") do
        local datum, more = parsed(token)
        if not datum:match("^%u[%u%-]*$") then error("\"" .. items.plain(token) .. "\" is not a datum: type capital letters, such as A, A-B or B(M).", 0) end
        out[#out + 1] = {text = datum, letters = more}
    end
    if #out == 1 and not FREE[name] then error(name .. " needs a datum, such as A.", 0) end
    if #out > 4 then error("A tolerance has at most three datums.", 0) end
    return out
end

--- The frame as a sketch, on a leader that goes `way` from 0, 0; without it its left side is at 0, 0.
function frames.sketch(v, way)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("The text height must be more than 0.", 0) end
    local lines = {{name = v.name, cells = cells(v.name, v.tolerance, v.zone, v.datums)}}
    if v.second and v.second ~= "None" then
        lines[2] = {name = v.second, cells = cells(v.second, v.tolerance2, v.zone2, v.datums2)}
    end
    local widths, total = {}, 2 * h
    for _, line in ipairs(lines) do
        for i, c in ipairs(line.cells) do widths[i] = math.max(widths[i] or 0, cell_width(c, h)) end
    end
    for _, w in ipairs(widths) do total = total + w end
    local s = sketch.new()
    local x0, y0 = 0, 0
    if way then
        local left = way.x < 0 -- the frame goes on the way the leader came
        x0, y0 = left and way.x - total or way.x, way.y
        local bend = (left and 1 or -1) * math.min(2 * h, math.abs(way.x) / 2)
        leader.draw(s, 0, 0, way.x + bend, way.y, h)
        s:line(way.x + bend, way.y, way.x, way.y, "thin")
        if v.around then s:circle(way.x + bend, way.y, 0.4 * h, "thin") end
    end
    local top = y0 + h
    for k, line in ipairs(lines) do
        local x, y = x0, top - (2 * k - 1) * h
        local wide = 2 * h
        for i in ipairs(line.cells) do wide = wide + widths[i] end
        s:rectangle(x, y - h, x + wide, y + h, "thin")
        sign(s, line.name, x + h, y, h)
        s:hidden("SIGN_" .. k, line.name)
        x = x + 2 * h
        for i, c in ipairs(line.cells) do
            s:line(x, y - h, x, y + h, "thin")
            local text = text_width(c.text, h)
            local at = x + (widths[i] - text - #c.letters * RING * h) / 2
            s:value((i == 1 and "TOLERANCE_" or "DATUM" .. i - 1 .. "_") .. k, c.text, at, y - h / 2, h,
                    {prompt = i == 1 and "Tolerance" or "Datum"})
            at = at + text
            for _, l in ipairs(c.letters) do
                s:circle(at + RING / 2 * h, y, 0.72 * h, "thin")
                s:text(at + RING / 2 * h - cad.text_width(l, 0.8 * h) / 2, y - 0.4 * h, l, 0.8 * h)
                at = at + RING * h
            end
            x = x + widths[i]
        end
    end
    if items.plain(v.above) ~= "" then s:value("ABOVE", items.plain(v.above), x0, top + 0.6 * h, h, {prompt = "Text above the frame"}) end
    if items.plain(v.below) ~= "" then s:value("BELOW", items.plain(v.below), x0, top - 2 * #lines * h - 1.6 * h, h, {prompt = "Text below the frame"}) end
    return s
end

local last = {name = "Position", tolerance = "0.1", zone = "Diameter", datums = "A", second = "None", tolerance2 = "0.05", zone2 = "None", datums2 = "A",
              above = "", below = "", around = false, height = 3.5}

function frames.command()
    local function fields(v)
        local list = {}
        local every = not session.live
        local function line(name, tail, words)
            list[#list + 1] = {key = "tolerance" .. tail, label = words .. "olerance, such as 0.1(M)", default = last["tolerance" .. tail]}
            list[#list + 1] = {key = "zone" .. tail, label = "Zone", type = "choice", choices = ZONES, default = last["zone" .. tail]}
            if every or not ALONE[name] then
                list[#list + 1] = {key = "datums" .. tail, label = "Datums, such as A,B(M)", default = last["datums" .. tail]}
            end
        end
        line(v.name, "", "T")
        local second = v.second or last.second
        list[#list + 1] = {key = "second", label = "Second line", type = "choice", choices = {"None", table.unpack(frames.SIGNS)}, default = second, remakes = true}
        if every or second ~= "None" then line(second, "2", "Second t") end
        list[#list + 1] = {key = "above", label = "Text above, such as 4x", default = last.above}
        list[#list + 1] = {key = "below", label = "Text below", default = last.below}
        list[#list + 1] = {key = "around", label = "All around", type = "check", default = last.around}
        list[#list + 1] = {key = "height", label = "Text height", type = "number", default = last.height}
        return list
    end
    local v = session.form("Tolerance Frame", {{key = "name", label = "Characteristic", choices = frames.SIGNS, default = last.name}}, fields,
                           function(values) return frames.sketch(values, {x = 5 * values.height, y = 4 * values.height}):drawing("TOLERANCEFRAME") end)
    if not v then return end
    local ok, picture = pcall(frames.sketch, v)
    if not ok then cad.echo(picture) return end
    for key, value in pairs(v) do last[key] = value end
    last.above, last.below, last.around = "", "", false -- these belong to one frame
    local at, way = leader.ask("the feature", picture:drawing("TOLERANCEFRAME"))
    if at then cad.place(frames.sketch(v, way):drawing("TOLERANCEFRAME"), at) end
end

-- ---- DATUMSYMBOL ----

local LETTERS = {}
for l in ("ABCDEFGHJKLMNPRSTUVWYZ"):gmatch(".") do LETTERS[#LETTERS + 1] = l end -- without the ones that look like numbers, and X

local function next_letter(drawing)
    local used = {}
    for _, r in ipairs(drawing:references("DATUMSYMBOL_*")) do used[r:attributes().DATUM or ""] = true end
    for _, l in ipairs(LETTERS) do if not used[l] then return l end end
    return "AA"
end

-- The point of an object nearest to p, and the way straight out of it there.
local function straight_out(object, p)
    local best, far
    for _, piece in ipairs(object and clip.pieces(object.geometry) or {}) do
        local x, y, nx, ny
        if #piece == 4 then
            local dx, dy = piece[3] - piece[1], piece[4] - piece[2]
            local l2 = dx * dx + dy * dy
            if l2 > 0 then
                local t = math.max(0, math.min(1, ((p.x - piece[1]) * dx + (p.y - piece[2]) * dy) / l2))
                x, y, nx, ny = piece[1] + t * dx, piece[2] + t * dy, -dy / math.sqrt(l2), dx / math.sqrt(l2)
            end
        else
            local dx, dy = p.x - piece[1], p.y - piece[2]
            local l = math.sqrt(dx * dx + dy * dy)
            if l > 0 and ((math.atan(dy, dx) - math.min(piece[4], piece[4] + piece[5])) % (2 * math.pi)) <= math.abs(piece[5]) + 1e-6 then
                nx, ny = dx / l, dy / l
                x, y = piece[1] + piece[3] * nx, piece[2] + piece[3] * ny
            end
        end
        local d = x and (x - p.x) ^ 2 + (y - p.y) ^ 2
        if d and (not far or d < far) then best, far = {x = x, y = y, nx = nx, ny = ny}, d end
    end
    return best
end

--- The symbol as a sketch: the triangle on 0, 0 stands along nx, ny, and the frame is `at`.
function frames.datum(letter, h, nx, ny, at)
    if not (h > 0 and h < 1e6) then error("The text height must be more than 0.", 0) end
    local s = sketch.new()
    local half, high = 0.6 * h, 1.04 * h
    local tip = {high * nx, high * ny}
    s:fill({{{-ny * half, nx * half}, {ny * half, -nx * half}, tip}})
    s:poly({{-ny * half, nx * half}, {ny * half, -nx * half}, tip}, {closed = true, style = "thin"})
    local wide = math.max(2 * h, cad.text_width(letter, h) + h)
    s:rectangle(at.x - wide / 2, at.y - h, at.x + wide / 2, at.y + h, "thin")
    s:value("DATUM", letter, at.x, at.y, h, {align = "middle", prompt = "Datum letter"})
    -- From the tip of the triangle to the side of the frame.
    local dx, dy = at.x - tip[1], at.y - tip[2]
    local k = math.min(dx ~= 0 and wide / 2 / math.abs(dx) or math.huge, dy ~= 0 and h / math.abs(dy) or math.huge)
    if k < 1 then s:line(tip[1], tip[2], at.x - dx * k, at.y - dy * k, "thin") end
    return s
end

local datum_height = 3.5

function frames.datum_command()
    if not ask.object then cad.echo("This needs a newer Musa CAD.") return end
    local object, p, drawing = ask.object("Select the edge or the extension line the datum is on", {"line", "arc", "circle", "polyline"})
    if not p then return end
    local v = ask.form("Datum", {
        {key = "letter", label = "Datum letter", default = next_letter(drawing)},
        {key = "height", label = "Text height", type = "number", default = datum_height},
    }, function(values) return frames.datum(items.plain(values.letter), values.height, 0, 1, {x = 0, y = 5 * values.height}):drawing("DATUMSYMBOL") end)
    if not v then return end
    local letter = items.plain(v.letter)
    if not letter:match("^%u+$") then cad.echo("A datum is named with capital letters, such as A.") return end
    if not (v.height > 0 and v.height < 1e6) then cad.echo("The text height must be more than 0.") return end
    local out = straight_out(object, p)
    local foot = out and {x = out.x, y = out.y} or p
    local place = ask.point("Specify the place of the letter", {from = foot})
    if not place then return end
    local dx, dy = place.x - foot.x, place.y - foot.y
    local far = math.sqrt(dx * dx + dy * dy)
    if far < 1e-9 then cad.echo("The letter must be beside the edge.") return end
    local nx, ny = dx / far, dy / far
    if out then
        local side = out.nx * dx + out.ny * dy < 0 and -1 or 1
        nx, ny = side * out.nx, side * out.ny
    end
    datum_height = v.height
    cad.place(frames.datum(letter, v.height, nx, ny, {x = dx, y = dy}):drawing("DATUMSYMBOL"), foot)
end

return frames
