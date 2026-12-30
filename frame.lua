-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- DRAWINGFRAME: a sheet of ISO 5457, A4 to A0, with its frame, centring marks and grid zones, and a
-- title block with the fields of ISO 7200. Drawn at the scale of the drawing, so SMARTPLOT finds it
-- and plots it on its paper.

local items = require "items"
local projection = require "projection"
local sketch = require "sketch"

local frame = {}

-- Trimmed sizes, long side first.
local SHEETS = {A4 = {297, 210}, A3 = {420, 297}, A2 = {594, 420}, A1 = {841, 594}, A0 = {1189, 841}}
frame.SIZES = {"A4", "A3", "A2", "A1", "A0"}

--- The drawing scale from "1:50", "2:1" or "50": how much larger the frame is drawn than the paper.
function frame.scale(text)
    text = items.plain(text):gsub("%s", "")
    local a, b = text:match("^([%d%.]+):([%d%.]+)$")
    local k = a and tonumber(a) and tonumber(b) and tonumber(b) / tonumber(a) or tonumber(text)
    if not k or k <= 0 or k > 1e5 then return nil, "\"" .. text .. "\" is not a scale, such as 1:2 or 2:1." end
    return k, a and text or "1:" .. items.number(k)
end

-- The zones along one side: as many fields of about 50 mm as fit, an even number.
local function fields(length)
    local n = math.max(2, math.floor(length / 50 / 2 + 0.5) * 2)
    return n, length / n
end

-- Letters for the zones, without I and O.
local LETTERS = {"A", "B", "C", "D", "E", "F", "G", "H", "J", "K", "L", "M", "N", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"}

-- The title block, its lower right corner at 0, 0: 180 mm wide, 45 high.
local CELLS = {
    -- left part
    {"CREATED_BY", "Created by", -180, 36, 70, 9}, {"APPROVED_BY", "Approved by", -180, 27, 70, 9},
    {"DOCUMENT_TYPE", "Document type", -180, 18, 70, 9}, {"MATERIAL", "Material", -180, 9, 70, 9},
    {"SCALE", "Scale", -180, 0, 70, 9},
    -- right part
    {"OWNER", "Legal owner", -110, 36, 110, 9}, {"TITLE", "Title", -110, 18, 110, 18},
    {"STATUS", "Document status", -110, 9, 55, 9}, {"PROJECTION", "Projection", -55, 9, 55, 9},
    {"DRAWING_NO", "Drawing number", -110, 0, 50, 9}, {"REVISION", "Rev.", -60, 0, 15, 9},
    {"DATE", "Date of issue", -45, 0, 25, 9}, {"SHEET", "Sheet", -20, 0, 20, 9},
}

--- The sheet as a sketch at paper size, its lower left corner at 0, 0. `v` has the size, the
--- orientation, zones and the values of the title block by their tags.
function frame.sketch(v)
    local sheet = SHEETS[v.size]
    if not sheet then error(tostring(v.size) .. " is not a sheet of ISO 5457, A4 to A0.", 0) end
    local w, h = sheet[1], sheet[2]
    if v.orientation == "Portrait" then w, h = h, w end
    local s = sketch.new()
    -- The trimmed edge, and the frame: 20 mm on the left for filing, 10 mm elsewhere.
    s:rectangle(0, 0, w, h, "thin")
    local x1, y1, x2, y2 = 20, 10, w - 10, h - 10
    s:poly({{x1, y1}, {x2, y1}, {x2, y2}, {x1, y2}}, {closed = true, width = 0.7})
    -- Centring marks, from the edge to 5 mm inside the frame.
    local mx, my = (x1 + x2) / 2, (y1 + y2) / 2
    s:poly({{mx, 0}, {mx, y1 + 5}}, {width = 0.7})
    s:poly({{mx, h}, {mx, y2 - 5}}, {width = 0.7})
    s:poly({{0, my}, {x1 + 5, my}}, {width = 0.7})
    s:poly({{w, my}, {x2 - 5, my}}, {width = 0.7})
    if v.zones then
        -- Zones counted from the upper left: numbers along the top and bottom, letters down the sides.
        local th = 3.5
        local n, step = fields(x2 - x1)
        for i = 1, n - 1 do
            local x = x1 + i * step
            if math.abs(x - mx) > 1e-6 then
                s:line(x, y1, x, y1 - 5, "thin")
                s:line(x, y2, x, y2 + 5, "thin")
            end
        end
        for i = 1, n do
            local x = x1 + (i - 0.5) * step - cad.text_width(tostring(i), th) / 2
            s:text(x, y2 + 0.8, tostring(i), th)
            s:text(x, y1 - 4.3, tostring(i), th)
        end
        s:rectangle(x1 - 5, y1 - 5, x2 + 5, y2 + 5, "thin")
        local m, rise = fields(y2 - y1)
        for i = 1, m - 1 do
            local y = y1 + i * rise
            if math.abs(y - my) > 1e-6 then
                s:line(x1, y, x1 - 5, y, "thin")
                s:line(x2, y, x2 + 5, y, "thin")
            end
        end
        for i = 1, m do
            local letter = LETTERS[i] or "?"
            local y = y2 - (i - 0.5) * rise - th / 2
            s:text(x1 - 4.2, y, letter, th)
            s:text(x2 + 1.2, y, letter, th)
        end
    end
    if v.title_block then
        local ox, oy = x2, y1
        s:poly({{ox - 180, oy}, {ox, oy}, {ox, oy + 45}, {ox - 180, oy + 45}}, {closed = true, width = 0.7})
        for _, c in ipairs(CELLS) do
            local tag, label, cx, cy, cw, ch = table.unpack(c)
            s:rectangle(ox + cx, oy + cy, ox + cx + cw, oy + cy + ch, "thin")
            s:text(ox + cx + 1.2, oy + cy + ch - 2.6, label, 1.8)
            local big = tag == "TITLE" and 5 or tag == "DRAWING_NO" and 3.5 or 2.5
            local value = v.values and v.values[tag] or ""
            if tag == "PROJECTION" and v.projection and v.projection ~= "None" then
                value = v.projection .. " angle"
                projection.draw(s, v.projection, ox + cx + cw - 11, oy + cy + ch / 2, 6)
            end
            s:value(tag, value, ox + cx + 1.5, oy + cy + (tag == "TITLE" and ch / 2 - 3 or 1.6), big, {prompt = label})
        end
        s:value("SUBTITLE", v.values and v.values.SUBTITLE or "", ox - 108.5, oy + 20.5, 2.5, {prompt = "Supplementary title"})
    end
    s:hidden("SHEET_SIZE", v.size .. (v.orientation == "Portrait" and " portrait" or " landscape"))
    return s, w, h
end

local last = {size = "A3", orientation = "Landscape", scale = "1:1", zones = true, title_block = true, projection = "None",
              title = "", number = "", owner = "", created = ""}

function frame.command()
    local v = ask.form("Drawing Frame", {
        {key = "size", label = "Sheet", type = "choice", choices = frame.SIZES, default = last.size},
        {key = "orientation", label = "Orientation", type = "choice", choices = {"Landscape", "Portrait"}, default = last.orientation},
        {key = "scale", label = "Scale of the drawing", default = last.scale},
        {key = "zones", label = "Grid zones", type = "check", default = last.zones},
        {key = "title_block", label = "Title block", type = "check", default = last.title_block},
        {key = "title", label = "Title", default = last.title},
        {key = "number", label = "Drawing number", default = last.number},
        {key = "owner", label = "Legal owner", default = last.owner},
        {key = "created", label = "Created by", default = last.created},
        {key = "projection", label = "Projection angle", type = "choice", choices = {"None", "First", "Third"}, default = last.projection},
    }, function(values)
        local s = frame.sketch({size = values.size, orientation = values.orientation, zones = values.zones,
                                title_block = values.title_block, projection = values.projection, values = {TITLE = values.title}})
        return s:drawing("FRAME")
    end)
    if not v then return end
    local k, scale = frame.scale(v.scale)
    if not k then cad.echo(scale) return end
    last = v
    local values = {
        TITLE = items.plain(v.title), DRAWING_NO = items.plain(v.number), OWNER = items.plain(v.owner),
        CREATED_BY = items.plain(v.created), SCALE = scale, SHEET = "1/1", REVISION = "A",
        DATE = cad.today and cad.today() or "", STATUS = "Draft",
    }
    local s, w, h = frame.sketch({size = v.size, orientation = v.orientation, zones = v.zones,
                                  title_block = v.title_block, projection = v.projection, values = values})
    local d = s:drawing("FRAME_" .. v.size .. "_" .. v.orientation:upper(), {scale = k})
    local at = ask.point("Specify the lower left corner of the sheet", {preview = d})
    if not at then return end
    cad.place(d, at)
    cad.echo(v.size .. " " .. v.orientation:lower() .. " at " .. scale .. ": " .. items.number(w * k) .. " x " .. items.number(h * k) ..
                 " in the drawing. Double-click the title block to fill it in.")
end

return frame
