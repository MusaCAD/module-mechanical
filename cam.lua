-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- CAM: a plate cam for a follower with a roller that moves in line with the cam's axis, from the
-- motion wanted, with its displacement diagram. The largest pressure angle and the sharpest curve
-- tell whether it will run.

local items = require "items"
local sketch = require "sketch"
local n = items.number

local cam = {}

-- Each law of motion for a stroke of 1 over 1: position, speed and acceleration at t.
local TAU = 2 * math.pi
local LAWS = {
    Cycloidal = function(t) return t - math.sin(TAU * t) / TAU, 1 - math.cos(TAU * t), TAU * math.sin(TAU * t) end,
    Harmonic = function(t) return (1 - math.cos(math.pi * t)) / 2, math.pi / 2 * math.sin(math.pi * t), math.pi ^ 2 / 2 * math.cos(math.pi * t) end,
    Polynomial = function(t)
        return 10 * t ^ 3 - 15 * t ^ 4 + 6 * t ^ 5, 30 * t ^ 2 - 60 * t ^ 3 + 30 * t ^ 4, 60 * t - 180 * t ^ 2 + 120 * t ^ 3
    end,
    Linear = function(t) return t, 1, 0 end,
}
cam.LAWS = {"Cycloidal", "Harmonic", "Polynomial", "Linear"}

--- The motion from "90:20, 60:0, 120:-20, 90:0": the angle of each part and how far the follower
--- goes up in it. The angles make one turn and the follower ends where it began.
function cam.motion(text)
    local list, turn, lift, low, high = {}, 0, 0, 0, 0
    for part in items.plain(text):gmatch("[^,;]+") do
        local t = part:gsub("%s", "")
        local a, s = t:match("^([%d.]+):([+-]?[%d.]+)$")
        a, s = tonumber(a), tonumber(s)
        if not a or not s or a <= 0 then
            return nil, "\"" .. t .. "\" is not a part of the motion: type its angle and how far the follower rises, such as 90:20."
        end
        list[#list + 1] = {from = turn, angle = a, lift = s, start = lift}
        turn, lift = turn + a, lift + s
        low, high = math.min(low, lift), math.max(high, lift)
    end
    if #list == 0 then return nil, "Type the motion, such as 90:20, 60:0, 120:-20, 90:0." end
    if math.abs(turn - 360) > 1e-6 then return nil, "The angles make " .. n(turn) .. " degrees: they must make 360." end
    if math.abs(lift) > 1e-9 then return nil, "The follower ends " .. n(lift) .. " mm from where it began: rises and falls must be the same." end
    if low < -1e-9 then return nil, "The follower goes below its lowest place at the start. Begin the motion there." end
    return list, high
end

--- Position (mm), speed (mm/rad) and acceleration (mm/rad2) of the follower at an angle in degrees.
function cam.at(motion, law, angle)
    angle = angle % 360
    for _, m in ipairs(motion) do
        if angle <= m.from + m.angle + 1e-9 then
            local span = math.rad(m.angle)
            local s, v, a = LAWS[law]((angle - m.from) / m.angle)
            return m.start + m.lift * s, m.lift * v / span, m.lift * a / span ^ 2
        end
    end
    return 0, 0, 0
end

--- The cam's outline, the way of the roller's middle, and what limits them.
function cam.outline(v)
    local motion, high = cam.motion(v.motion)
    if not motion then return nil, high end
    if not (v.base > 0) or not (v.roller > 0) then return nil, "The base circle and the roller must be more than 0." end
    if not (v.bore >= 0 and v.bore < v.base) then return nil, "The bore must be less than the base circle." end
    local r = {motion = motion, stroke = high, pitch = {}, profile = {}, pressure = 0, curve = math.huge}
    local way = v.turns == "Clockwise" and 1 or -1 -- the follower goes round the cam the other way
    local base = (v.base + v.roller) / 2
    for i = 0, 719 do
        local angle = i / 2
        local s, speed, acceleration = cam.at(motion, v.law, angle)
        local R = base + s
        local a = math.pi / 2 + way * math.rad(angle)
        local c, q = math.cos(a), math.sin(a)
        local x, y = R * c, R * q
        -- Along the way of the roller's middle, and square to it towards the cam.
        local tx, ty = way * (speed * c * way - R * q), way * (speed * q * way + R * c)
        local l = math.sqrt(tx * tx + ty * ty)
        local nx, ny = -way * ty / l, way * tx / l
        r.pitch[#r.pitch + 1] = {x, y}
        r.profile[#r.profile + 1] = {x + nx * v.roller / 2, y + ny * v.roller / 2}
        local pressure = math.deg(math.atan(math.abs(speed), R))
        if pressure > r.pressure then r.pressure, r.pressure_at = pressure, angle end
        local bend = (R * R + 2 * speed * speed - R * acceleration) / (R * R + speed * speed) ^ 1.5
        if bend > 0 and 1 / bend < r.curve then r.curve, r.curve_at = 1 / bend, angle end
    end
    if r.curve <= v.roller / 2 then
        r.note = "The cam is cut under near " .. n(r.curve_at) .. " degrees: take a smaller roller or a larger base circle."
    elseif r.pressure > 30 then
        r.note = "The pressure angle is over 30 degrees, so the follower may jam: take a larger base circle or a longer angle."
    end
    return r
end

function cam.sketch(v)
    local r, why = cam.outline(v)
    if not r then error(why, 0) end
    local s = sketch.new()
    s:poly(r.profile, {closed = true})
    s:poly(r.pitch, {closed = true, style = "thin"})
    s:circle(0, 0, v.base / 2, "center")
    if v.bore > 0 then s:circle(0, 0, v.bore / 2) end
    local top = (v.base + v.roller) / 2
    s:circle(0, top, v.roller / 2) -- the roller at the start of the motion
    local far = v.base / 2 + r.stroke + v.roller
    s:line(-far, 0, far, 0, "center")
    s:line(0, -far, 0, far + v.roller, "center")
    s:hidden("NAME", "Cam, stroke " .. n(r.stroke))
    s:hidden("MATERIAL", v.material or "")
    s:hidden("MOTION", items.plain(v.motion))
    s:hidden("LAW", v.law)
    return s, r
end

--- The follower's way over one turn, its corner at 0, 0.
function cam.diagram(v, r)
    local s, h, width = sketch.new(), v.height, v.width
    local tall = math.max(r.stroke, 1e-9)
    local points = {}
    for i = 0, 360 do points[#points + 1] = {i / 360 * width, (cam.at(r.motion, v.law, i == 360 and 0 or i))} end
    s:line(0, 0, width, 0, "thin")
    s:line(0, 0, 0, tall + 2 * h, "thin")
    s:poly(points)
    for _, m in ipairs(r.motion) do
        local x = (m.from + m.angle) / 360 * width
        s:line(x, 0, x, tall + h, "thin")
        local text = n(m.angle) .. "%%d"
        s:text(x - m.angle / 720 * width - cad.text_width(text, h) / 2, -1.6 * h, text, h)
    end
    s:text(0.4 * h, tall + 1.2 * h, "Stroke " .. n(r.stroke) .. " mm, " .. v.law:lower(), h)
    s:hidden("MOTION", items.plain(v.motion))
    return s
end

local last = {motion = "120:20, 60:0, 120:-20, 60:0", law = "Cycloidal", base = 60, roller = 16, bore = 20, turns = "Clockwise", material = "Steel 16MnCr5",
              diagram = true, width = 120, height = 2.5}

local function words(v, r)
    return string.format("Stroke %s mm, largest pressure angle %.1f degrees at %s.", n(r.stroke), r.pressure, n(r.pressure_at or 0)) ..
               (r.note and "\n" .. r.note or "") ..
               (v.law == "Linear" and "\nA linear motion starts and stops with a knock: use it only at low speed." or "")
end

function cam.command()
    local v = ask.form("Cam", {
        {key = "motion", label = "Motion, angle:rise", default = last.motion},
        {key = "law", label = "Law of motion", type = "choice", choices = cam.LAWS, default = last.law},
        {key = "base", label = "Base circle diameter", type = "number", default = last.base},
        {key = "roller", label = "Roller diameter", type = "number", default = last.roller},
        {key = "bore", label = "Bore, 0 for none", type = "number", default = last.bore},
        {key = "turns", label = "The cam turns", type = "choice", choices = {"Clockwise", "Counterclockwise"}, default = last.turns},
        {key = "material", label = "Material", default = last.material},
        {key = "diagram", label = "Displacement diagram", type = "check", default = last.diagram},
        {key = "width", label = "Width of the diagram", type = "number", default = last.width},
        {key = "height", label = "Text height of the diagram", type = "number", default = last.height},
    }, function(values)
        local s, r = cam.sketch(values)
        return s:drawing("CAM"), words(values, r)
    end)
    if not v then return end
    local r, why = cam.outline(v)
    if not r then cad.echo(why) return end
    if v.diagram and not (v.width > 0 and v.height > 0) then cad.echo("The diagram must be larger than 0.") return end
    last = v
    local d = (cam.sketch(v)):drawing("CAM")
    local at = ask.point("Specify the middle of the cam", {preview = d})
    if not at then return end
    cad.place(d, at)
    for line in words(v, r):gmatch("[^\n]+") do cad.echo(line) end
    if v.diagram then
        local t = cam.diagram(v, r):drawing("CAMDIAGRAM")
        local corner = ask.point("Specify the lower left corner of the diagram", {preview = t})
        if corner then cad.place(t, corner) end
    end
end

return cam
