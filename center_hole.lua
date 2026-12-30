-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- CENTERHOLE: the centre hole in the end of a shaft, as the sign of ISO 6411 or drawn in section.
-- The sign says whether the hole must be there on the finished part, may be, or must not be.

local items = require "items"
local leader = require "leader"
local sketch = require "sketch"

local center = {}

-- By the drill d: the large diameter of type R, of type A with its depth t, and of type B, over
-- its protecting chamfer, with its depth.
local HOLES = {
    ["0.5"] = {nil, 1.06, 0.5}, ["0.63"] = {nil, 1.32, 0.6}, ["0.8"] = {nil, 1.7, 0.7},
    ["1"] = {2.12, 2.12, 0.9, 3.15, 0.9}, ["1.25"] = {2.65, 2.65, 1.1, 4, 1.1}, ["1.6"] = {3.35, 3.35, 1.4, 5, 1.4},
    ["2"] = {4.25, 4.25, 1.8, 6.3, 1.8}, ["2.5"] = {5.3, 5.3, 2.2, 8, 2.2}, ["3.15"] = {6.7, 6.7, 2.8, 10, 2.8},
    ["4"] = {8.5, 8.5, 3.5, 12.5, 3.5}, ["5"] = {10.6, 10.6, 4.4, 16, 4.4}, ["6.3"] = {13.2, 13.2, 5.5, 18, 5.5},
    ["8"] = {17, 17, 7, 22.4, 7}, ["10"] = {21.2, 21.2, 8.7, 28, 8.7},
}
center.SIZES = {"0.5", "0.63", "0.8", "1", "1.25", "1.6", "2", "2.5", "3.15", "4", "5", "6.3", "8", "10"}

--- "ISO 6411-B 2.5/8"; nil and why when the standard has no such hole.
function center.note(kind, size)
    local row = HOLES[size]
    local wide = row and (kind == "A" and row[2] or kind == "B" and row[4] or kind == "R" and row[1])
    if not wide then return nil, "ISO 6411 has type " .. kind .. " from 1 to 10 mm." end
    return "ISO 6411-" .. kind .. " " .. size .. "/" .. items.number(wide), wide
end

-- The sign on the end face at 0, 0, open away from the part; `way` is the place of the note.
local function sign(v, way)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("The text height must be more than 0.", 0) end
    local note, why = center.note(v.kind, v.size)
    if not note then error(why, 0) end
    local s = sketch.new()
    local out = way.x < 0 and -1 or 1
    local a = 1.1 * h
    if v.need ~= "Allowed" then
        s:line(out * a, a * math.tan(math.rad(30)), 0, 0, "wide")
        s:line(out * a, -a * math.tan(math.rad(30)), 0, 0, "wide")
        if v.need == "Unwanted" then s:line(0, a * 0.8, 0, -a * 0.8, "wide") end
    end
    local width = cad.text_width(note, h) + 0.6 * h
    if v.need == "Allowed" then leader.draw(s, 0, 0, way.x, way.y, h)
    else s:line(out * a * 0.5, way.y < 0 and -a * 0.29 or a * 0.29, way.x, way.y, "thin") end
    s:line(way.x, way.y, way.x + out * width, way.y, "thin")
    s:value("CENTERHOLE", note, out > 0 and way.x + 0.3 * h or way.x - width + 0.3 * h, way.y + 0.3 * h, h, {prompt = "Centre hole"})
    s:hidden("NEED", v.need)
    return s
end

--- The hole in section, its mouth at 0, 0 and going to the right.
function center.section(v)
    local note, wide = center.note(v.kind, v.size)
    if not note then error(wide, 0) end
    local row, d = HOLES[v.size], tonumber(v.size)
    local s = sketch.new()
    local r, mouth = d / 2, row[2] / 2
    local x = 0
    if v.kind == "B" then -- the chamfer of 120 degrees that keeps the cone from harm
        x = (wide / 2 - mouth) * math.tan(math.rad(30))
        for _, side in ipairs({1, -1}) do s:line(0, side * wide / 2, x, side * mouth) end
        s:line(x, -mouth, x, mouth)
    end
    local cone = x + (mouth - r) / math.tan(math.rad(30))
    local straight = cone + 0.6 * d -- the pilot hole goes on under the cone
    for _, side in ipairs({1, -1}) do
        if v.kind == "R" then
            -- An arc that touches a 60 degree centre: through the mouth and the drill.
            local dx, dy = cone - x, mouth - r
            local bulge = side * 0.12
            s:poly({{x, side * mouth}, {x + dx, side * (mouth - dy)}}, {bulges = {bulge, 0}})
        else
            s:line(x, side * mouth, cone, side * r)
        end
        s:line(cone, side * r, straight, side * r)
        s:line(straight, side * r, straight + r * math.tan(math.rad(31)), 0)
    end
    s:line(cone, -r, cone, r)
    s:line(straight, -r, straight, r)
    s:line(0, -wide / 2, 0, wide / 2)
    s:line(-2, 0, straight + r + 2, 0, "center")
    s:hidden("CENTERHOLE", note)
    s:hidden("NEED", "Required")
    return s
end

local last = {draw = "Sign", kind = "A", size = "2.5", need = "Required", angle = 0, height = 3.5}

function center.command()
    local function picture(values)
        if values.draw == "Section" then return center.section(values):drawing("CENTERHOLE_SECTION", {angle = math.rad(values.angle)}) end
        return sign(values, {x = 3 * values.height, y = 3 * values.height}):drawing("CENTERHOLE_SIGN")
    end
    local v = ask.form("Centre Hole", {
        {key = "draw", label = "Draw", type = "choice", choices = {"Sign", "Section"}, default = last.draw},
        {key = "kind", label = "Type", type = "choice", choices = {"A", "B", "R"}, default = last.kind},
        {key = "size", label = "Drill", type = "choice", choices = center.SIZES, default = last.size},
        {key = "need", label = "On the finished part", type = "choice", choices = {"Required", "Allowed", "Unwanted"}, default = last.need},
        {key = "angle", label = "Angle of the section", type = "number", default = last.angle},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, picture)
    if not v then return end
    local note, why = center.note(v.kind, v.size)
    if not note then cad.echo(why) return end
    if not (v.height > 0 and v.height < 1e6) then cad.echo("The text height must be more than 0.") return end
    last = v
    if v.draw == "Section" then
        local d = picture(v)
        local at = ask.point("Specify the middle of the end face", {preview = d})
        if at then cad.place(d, at) end
        return
    end
    local face = ask.point("Specify the middle of the end face")
    if not face then return end
    local place = ask.point("Specify the place of the note", {from = face})
    if not place then return end
    cad.place(sign(v, {x = place.x - face.x, y = place.y - face.y}):drawing("CENTERHOLE_SIGN"), face)
end

return center
