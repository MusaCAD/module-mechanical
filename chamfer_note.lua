-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- CHAMFERNOTE: the length and angle of a chamfer on a leader, such as 2 x 45 degrees or C2.

local items = require "items"
local leader = require "leader"
local pick = require "pick"
local sketch = require "sketch"

local last = {style = "Angle", height = 3.5}

local function round(n) return items.number(tonumber(string.format("%.2f", n))) end

--- The text for a chamfer `along` long at an angle in degrees.
local function text_of(along, angle, style)
    if style == "Letter" and math.abs(angle - 45) < 0.05 then return "C" .. round(along) end
    return round(along) .. " x " .. round(angle) .. "%%d"
end

local function draw(text, h, way)
    if not (h > 0 and h < 1e6) then error("The text height must be more than 0.", 0) end
    local s = sketch.new()
    local width = cad.text_width(text, h) + 0.6 * h
    leader.draw(s, 0, 0, way.x, way.y, h)
    local left = way.x < 0 and way.x - width or way.x
    s:line(left, way.y, left + width, way.y, "thin")
    s:value("CHAMFER", text, left + 0.3 * h, way.y + 0.35 * h, h, {prompt = "Chamfer"})
    return s
end

return function()
    local a, b = pick.line("Select the chamfer", "Chamfer")
    if not a then return end
    local ux, uy, length = pick.way(a, b)
    if not ux then return end
    local c, d = pick.line("Select the edge it is measured along, or Enter for the nearest of level and upright", "Edge")
    local along
    if c then
        local ex, ey = pick.way(c, d)
        if not ex then return end
        along = math.abs(ux * ex + uy * ey)
    else
        along = math.max(math.abs(ux), math.abs(uy))
    end
    local angle = math.deg(math.acos(math.min(1, along)))
    if angle < 0.05 or angle > 89.95 then cad.echo("That is no chamfer: it lies along the edge or square to it.") return end
    local v = ask.form("Chamfer", {
        {key = "style", label = "Write it as", type = "choice", choices = {"Angle", "Letter"}, default = last.style},
        {key = "text", label = "Text, empty for the measured one", default = ""},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values)
        local text = items.plain(values.text)
        return draw(text ~= "" and text or text_of(length * along, angle, values.style), values.height,
                    {x = 3 * values.height, y = 3 * values.height}):drawing("CHAMFER")
    end)
    if not v then return end
    if not (v.height > 0 and v.height < 1e6) then cad.echo("The text height must be more than 0.") return end
    last = {style = v.style, height = v.height}
    local text = items.plain(v.text)
    if text == "" then
        text = text_of(length * along, angle, v.style)
        if v.style == "Letter" and text:sub(1, 1) ~= "C" then cad.echo("C is for 45 degrees only, so the angle is written.") end
    end
    local middle = {x = (a.x + b.x) / 2, y = (a.y + b.y) / 2}
    local place = ask.point("Specify the place of the note", {from = middle})
    if not place then return end
    cad.place(draw(text, v.height, {x = place.x - middle.x, y = place.y - middle.y}):drawing("CHAMFER"), middle)
end
