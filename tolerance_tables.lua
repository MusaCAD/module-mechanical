-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- FITSLIST: the classes used in the drawing with their limits. TOLERANCECHART: the limits of some
-- classes over a range of sizes. GENERALTOLERANCE: the note and the tables of ISO 2768.

local fit = require "fit"
local grid = require "grid"
local items = require "items"
local limits = require "limits"
local sketch = require "sketch"

local tables = {}

-- ---- FITSLIST ----

local FITS = {
    {tag = "SIZE", heading = "Size"}, {tag = "CLASS", heading = "Class"}, {tag = "UPPER", heading = "Upper"},
    {tag = "LOWER", heading = "Lower"}, {tag = "MAX", heading = "Largest"}, {tag = "MIN", heading = "Smallest"},
}

-- The rows from the dimensions and the fit notes of the open space, small sizes first.
local function used(drawing)
    local rows, seen = {}, {}
    local function add(size, class)
        size = math.floor(size * 1e6 + 0.5) / 1e6
        local hole, _, shaft = fit.split(class)
        for _, c in ipairs({hole or false, shaft or false}) do
            local upper, lower
            if c then upper, lower = limits.deviations(c, size) end
            local key = c and items.number(size) .. " " .. c
            if upper and not seen[key] then
                seen[key] = true
                rows[#rows + 1] = {
                    size = size, SIZE = items.number(size), CLASS = c, UPPER = limits.text(upper), LOWER = limits.text(lower),
                    MAX = string.format("%.3f", size + upper / 1000), MIN = string.format("%.3f", size + lower / 1000),
                }
            end
        end
    end
    local space = drawing:space()
    for _, o in ipairs(drawing:objects()) do
        if o.space == space then
            local g = o.geometry
            if g.kind == "dimension" and g.type ~= "angular" and g.type ~= "arc" then
                local class = fit.class_of(g.text)
                if class then add(g.measurement, class) end
            end
        end
    end
    for _, r in ipairs(drawing:references("FIT_*")) do
        if r.space == space then
            local a = r:attributes()
            if tonumber(a.SIZE) and a.CLASS then add(tonumber(a.SIZE), a.CLASS) end
        end
    end
    -- Small sizes first, and for each size the hole before the shaft. Not with <: it follows the
    -- language of the computer, where g6 can come before H7.
    local function hole(c) return c == c:upper() end
    table.sort(rows, function(a, b)
        if a.size ~= b.size then return a.size < b.size end
        if hole(a.CLASS) ~= hole(b.CLASS) then return hole(a.CLASS) end
        return a.CLASS:byte(1) < b.CLASS:byte(1) or a.CLASS:byte(1) == b.CLASS:byte(1) and a.CLASS:sub(2) < b.CLASS:sub(2)
    end)
    return rows
end

local height = 3.5

function tables.fits_list()
    local drawing = cad.current()
    local rows = used(drawing)
    if #rows == 0 then
        cad.echo("No dimension in this space has a tolerance class. FITTOLERANCE adds one.")
        return
    end
    local n = grid.update(drawing, "FITSLIST", function(a) return (grid.draw(FITS, rows, tonumber(a.HEIGHT) or height)) end)
    if n > 0 then
        cad.echo("The fits list is up to date: " .. #rows .. (#rows == 1 and " class." or " classes."))
        return
    end
    local v = ask.form("Fits List", {{key = "height", label = "Text height", type = "number", default = height}},
                       function(values) return grid.draw(FITS, rows, values.height):drawing("FITSLIST") end)
    if not v then return end
    local d = grid.draw(FITS, rows, v.height):drawing("FITSLIST")
    local at = ask.point("Specify the upper left corner", {preview = d})
    if not at then return end
    height = v.height
    cad.place(d, at)
end

-- ---- TOLERANCECHART ----

local chart = {classes = "H7,g6,h6,k6,n6,p6", from = 3, to = 120, height = 2.5}

-- The chart: a line for each step of sizes, lines that say the same made one.
local function chart_of(v)
    local classes, columns = {}, {{tag = "SIZE", heading = "Over - to, mm"}}
    for c in v.classes:gmatch("[^,;%s]+") do
        if not limits.parse(c) then error("\"" .. c .. "\" is not a tolerance class, such as H7 or g6", 0) end
        classes[#classes + 1] = c
        -- A block's attributes are told apart by their tags, and the case of a letter is not kept in them.
        columns[#columns + 1] = {tag = (c == c:upper() and "HOLE_" or "SHAFT_") .. c:upper(), heading = c}
    end
    if #classes == 0 or #classes > 20 then error("name 1 to 20 classes, with commas between them", 0) end
    if not (v.from >= 0 and v.to > v.from and v.from < 500) then error("the sizes are from 0 to 500 mm", 0) end
    local rows, below = {}, 0
    for _, top in ipairs(limits.steps) do
        if top > v.from and below < v.to then
            local row, same = {low = below, high = top}, #rows > 0
            for i, c in ipairs(classes) do
                local upper, lower = limits.deviations(c, top)
                row[columns[i + 1].tag] = upper and limits.text(upper) .. " / " .. limits.text(lower) or "-"
                same = same and rows[#rows][columns[i + 1].tag] == row[columns[i + 1].tag]
            end
            if same then rows[#rows].high = top else rows[#rows + 1] = row end
        end
        below = top
    end
    for _, row in ipairs(rows) do row.SIZE = row.low .. " - " .. row.high end
    return (grid.draw(columns, rows, v.height, {title = "Limits in mm, ISO 286-1"}))
end

function tables.chart()
    local v = ask.form("Tolerance Chart", {
        {key = "classes", label = "Classes", default = chart.classes},
        {key = "from", label = "Sizes from", type = "number", default = chart.from},
        {key = "to", label = "Sizes to", type = "number", default = chart.to},
        {key = "height", label = "Text height", type = "number", default = chart.height},
    }, function(values) return chart_of(values):drawing("TOLERANCECHART") end)
    if not v then return end
    local d = chart_of(v):drawing("TOLERANCECHART")
    chart = v
    local at = ask.point("Specify the upper left corner", {preview = d})
    if at then cad.place(d, at) end
end

-- ---- GENERALTOLERANCE ----

local NAMES = {f = "fine", m = "medium", c = "coarse", v = "very coarse"}
local LINEAR = {
    ranges = {"0.5-3", "3-6", "6-30", "30-120", "120-400", "400-1000", "1000-2000", "2000-4000"},
    f = {"0.05", "0.05", "0.1", "0.15", "0.2", "0.3", "0.5", "-"}, m = {"0.1", "0.1", "0.2", "0.3", "0.5", "0.8", "1.2", "2"},
    c = {"0.2", "0.3", "0.5", "0.8", "1.2", "2", "3", "4"}, v = {"-", "0.5", "1", "1.5", "2.5", "4", "6", "8"},
}
local EDGES = {
    ranges = {"0.5-3", "3-6", "over 6"},
    f = {"0.2", "0.5", "1"}, m = {"0.2", "0.5", "1"}, c = {"0.4", "1", "2"}, v = {"0.4", "1", "2"},
}
local ANGLES = {
    ranges = {"to 10", "10-50", "50-120", "120-400", "over 400"},
    f = {"1%%d", "0%%d30'", "0%%d20'", "0%%d10'", "0%%d5'"}, m = {"1%%d", "0%%d30'", "0%%d20'", "0%%d10'", "0%%d5'"},
    c = {"1%%d30'", "1%%d", "0%%d30'", "0%%d15'", "0%%d10'"}, v = {"3%%d", "2%%d", "1%%d", "0%%d30'", "0%%d20'"},
}
local FLATNESS = {
    ranges = {"to 10", "10-30", "30-100", "100-300", "300-1000", "1000-3000"},
    H = {"0.02", "0.05", "0.1", "0.2", "0.3", "0.4"}, K = {"0.05", "0.1", "0.2", "0.4", "0.6", "0.8"},
    L = {"0.1", "0.2", "0.4", "0.8", "1.2", "1.6"},
}
local SQUARE = {
    ranges = {"to 100", "100-300", "300-1000", "1000-3000"},
    H = {"0.2", "0.3", "0.4", "0.5"}, K = {"0.4", "0.6", "0.8", "1"}, L = {"0.6", "1", "1.5", "2"},
}
local SYMMETRY = {
    ranges = SQUARE.ranges, H = {"0.5", "0.5", "0.5", "0.5"}, K = {"0.6", "0.6", "0.8", "1"}, L = {"0.6", "1", "1.5", "2"},
}
local RUNOUT = {ranges = {"all"}, H = {"0.1"}, K = {"0.2"}, L = {"0.5"}}

local NOTE, WITH_TABLES = "Note", "Tables"
local general = {linear = "m", geometry = "K", show = WITH_TABLES, height = 2.5}

-- One table of ranges and values: two lines under a heading. Gives how high it is.
local function strip(s, tag, title, from, class, sign, h, y)
    local gap, step = 0.5 * h, 1.8 * h
    s:text(0, y - 1.3 * h, title, h)
    y = y - 1.8 * h
    local x = 0
    for i, range in ipairs(from.ranges) do
        local value = from[class][i]
        if value ~= "-" and sign then value = "%%p" .. value end
        local w = math.max(cad.text_width(range, h), cad.text_width((value:gsub("%%%%%a", "0")), h)) + 2 * gap
        s:rectangle(x, y, x + w, y - 2 * step, "thin")
        s:line(x, y - step, x + w, y - step, "thin")
        s:text(x + gap, y - step + 0.4 * h, range, h)
        s:value(tag .. "_" .. i, value, x + gap, y - 2 * step + 0.4 * h, h, {prompt = title .. " " .. range})
        x = x + w
    end
    return y - 2 * step - 0.6 * h
end

local function general_of(v)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("the text height must be more than 0", 0) end
    local geometry = v.geometry ~= "None" and v.geometry or nil
    local s = sketch.new()
    local class = "ISO 2768-" .. v.linear .. (geometry or "")
    s:value("GENERALTOLERANCE", class, 0, 0, 1.4 * h, {prompt = "General tolerances"})
    if v.show == WITH_TABLES then
        local y = strip(s, "LINEAR", "Lengths (" .. NAMES[v.linear] .. ")", LINEAR, v.linear, true, h, -0.6 * h)
        y = strip(s, "EDGE", "Radii and chamfers", EDGES, v.linear, true, h, y)
        y = strip(s, "ANGLE", "Angles, by the shorter side", ANGLES, v.linear, true, h, y)
        if geometry then
            y = strip(s, "FLATNESS", "Straightness and flatness", FLATNESS, geometry, false, h, y)
            y = strip(s, "SQUARE", "Perpendicularity, by the shorter side", SQUARE, geometry, false, h, y)
            y = strip(s, "SYMMETRY", "Symmetry", SYMMETRY, geometry, false, h, y)
            strip(s, "RUNOUT", "Circular run-out", RUNOUT, geometry, false, h, y)
        end
    end
    return s
end

function tables.general()
    local v = ask.form("General Tolerances", {
        {key = "linear", label = "Lengths and angles", type = "choice", choices = {"f", "m", "c", "v"}, default = general.linear},
        {key = "geometry", label = "Shape and position", type = "choice", choices = {"None", "H", "K", "L"}, default = general.geometry},
        {key = "show", label = "Draw", type = "choice", choices = {NOTE, WITH_TABLES}, default = general.show},
        {key = "height", label = "Text height", type = "number", default = general.height},
    }, function(values) return general_of(values):drawing("GENERALTOLERANCE") end)
    if not v then return end
    general = v
    local d = general_of(v):drawing("GENERALTOLERANCE")
    local at = ask.point("Specify the place of the note", {preview = d})
    if at then cad.place(d, at) end
end

return tables
