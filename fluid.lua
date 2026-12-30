-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- FLUIDSYMBOL: signs for hydraulic and pneumatic diagrams after ISO 1219-1: pumps, motors,
-- cylinders, valves with their operation, and what goes between them. All measures are parts of
-- the side of a valve's square, which is the size in the form. Ports end on whole or half steps.

local items = require "items"
local session = require "session"
local sketch = require "sketch"

local fluid = {}

local function triangle(s, x, y, dx, dy, w, filled) -- its tip at x, y, pointing along dx, dy
    local l = math.sqrt(dx * dx + dy * dy)
    local ux, uy = dx / l, dy / l
    local loop = {{x, y}, {x - dx - uy * w / 2, y - dy + ux * w / 2}, {x - dx + uy * w / 2, y - dy - ux * w / 2}}
    s:poly(loop, {closed = true})
    if filled then s:fill({loop}) end
end

local function arrow(s, x1, y1, x2, y2, size)
    local dx, dy = x2 - x1, y2 - y1
    local l = math.sqrt(dx * dx + dy * dy)
    s:line(x1, y1, x2, y2)
    triangle(s, x2, y2, dx / l * size, dy / l * size, size * 0.6, true)
end

local function spring(s, x, y, length, h) -- a zigzag along x
    local points = {}
    for i = 0, 6 do points[#points + 1] = {x + length * i / 6, y + (i == 0 and 0 or i == 6 and 0 or i % 2 == 1 and h or -h)} end
    s:poly(points)
end

local function setting_arrow(s, x1, y1, x2, y2, a) arrow(s, x1, y1, x2, y2, 0.18 * a) end

-- The boxes of directional valves: each a list of ways between the ports. The ports of a square are
-- numbered 1 and 2 below, 3 and 4 above, from left to right; a single one above or below is in the
-- middle, "a" above and "p" below. "x" closes a port.
local WAYS = {
    ["2/2"] = {ports = {"p", "a"}, boxes = {{{"p", "a"}}, {{"p", "x"}, {"a", "x"}}}},
    ["3/2"] = {ports = {"1", "2", "3"}, boxes = {{{"1", "3"}, {"2", "x"}}, {{"3", "2"}, {"1", "x"}}}},
    ["4/2"] = {ports = {"1", "2", "3", "4"}, boxes = {{{"1", "3"}, {"4", "2"}}, {{"1", "4"}, {"3", "2"}}}},
    ["4/3"] = {ports = {"1", "2", "3", "4"}, boxes = {{{"1", "3"}, {"4", "2"}}, {{"1", "x"}, {"2", "x"}, {"3", "x"}, {"4", "x"}}, {{"1", "4"}, {"3", "2"}}}},
    ["5/2"] = {ports = {"1", "2", "5", "3", "4"}, five = true, boxes = {{{"5", "3"}, {"4", "2"}, {"1", "x"}}, {{"5", "4"}, {"3", "1"}, {"2", "x"}}}},
}

local function port(name, five)
    if name == "p" then return 0.5, 0 elseif name == "a" then return 0.5, 1 end
    if five then
        local at = {["1"] = {0.2, 0}, ["5"] = {0.5, 0}, ["2"] = {0.8, 0}, ["3"] = {0.3, 1}, ["4"] = {0.7, 1}}
        return at[name][1], at[name][2]
    end
    return (name == "1" or name == "3") and 0.25 or 0.75, (name == "3" or name == "4") and 1 or 0
end

-- What operates a valve, on its left end (way -1) or its right one, from x outwards.
local OPERATE = {
    None = function() end,
    Spring = function(s, x, way, a) spring(s, x, 0.25 * a, way * 0.6 * a, 0.14 * a) end,
    Solenoid = function(s, x, way, a)
        s:rectangle(x, 0.2 * a, x + way * 0.6 * a, 0.6 * a)
        s:line(x + way * 0.2 * a, 0.6 * a, x + way * 0.4 * a, 0.2 * a)
    end,
    Pilot = function(s, x, way, a)
        s:line(x, 0.4 * a, x + way * 0.7 * a, 0.4 * a, "hidden")
        triangle(s, x, 0.4 * a, -way * 0.2 * a, 0, 0.2 * a, true)
    end,
    Manual = function(s, x, way, a)
        s:line(x, 0.35 * a, x + way * 0.5 * a, 0.35 * a)
        s:line(x, 0.55 * a, x + way * 0.5 * a, 0.55 * a)
        s:line(x + way * 0.5 * a, 0.25 * a, x + way * 0.5 * a, 0.65 * a)
    end,
    Lever = function(s, x, way, a)
        s:line(x, 0.35 * a, x + way * 0.5 * a, 0.35 * a)
        s:line(x, 0.55 * a, x + way * 0.5 * a, 0.55 * a)
        s:line(x + way * 0.5 * a, 0.35 * a, x + way * 0.5 * a, 0.55 * a)
        s:line(x + way * 0.5 * a, 0.45 * a, x + way * 0.7 * a, 0.95 * a)
    end,
    Roller = function(s, x, way, a)
        s:line(x, 0.35 * a, x + way * 0.4 * a, 0.35 * a)
        s:line(x, 0.55 * a, x + way * 0.4 * a, 0.55 * a)
        s:line(x + way * 0.4 * a, 0.35 * a, x + way * 0.4 * a, 0.55 * a)
        s:circle(x + way * 0.53 * a, 0.45 * a, 0.13 * a)
    end,
}
fluid.OPERATIONS = {"None", "Spring", "Solenoid", "Pilot", "Manual", "Lever", "Roller"}

local function valve(name)
    return function(s, a, v)
        local kind = WAYS[name]
        local count = #kind.boxes
        local rest = 1 -- the pipes go to the second box: the right one of two, the middle one of three
        for i, ways in ipairs(kind.boxes) do
            local x = (i - 1 - rest) * a
            s:rectangle(x, 0, x + a, a)
            for _, w in ipairs(ways) do
                local px, py = port(w[1], kind.five)
                if w[2] == "x" then
                    local inside = py == 0 and 0.25 or 0.75
                    s:line(x + px * a, py * a, x + px * a, inside * a)
                    s:line(x + (px - 0.1) * a, inside * a, x + (px + 0.1) * a, inside * a)
                else
                    local qx, qy = port(w[2], kind.five)
                    arrow(s, x + px * a, py * a, x + qx * a, qy * a, 0.2 * a)
                end
            end
        end
        for _, p in ipairs(kind.ports) do -- the pipes, half a square long
            local px, py = port(p, kind.five)
            s:line(px * a, py * a, px * a, (py == 0 and -0.5 or 1.5) * a)
        end
        OPERATE[v.left](s, -rest * a, -1, a)
        OPERATE[v.right](s, (count - rest) * a, 1, a)
    end
end

local function pump(both, variable, motor)
    return function(s, a, v)
        local r = 0.75 * a
        s:circle(0, 0, r)
        local hydraulic = v.medium == "Oil"
        if not motor then triangle(s, 0, r, 0, 0.35 * a, 0.4 * a, hydraulic) else triangle(s, 0, r - 0.38 * a, 0, -0.35 * a, 0.4 * a, hydraulic) end
        if both then
            if not motor then triangle(s, 0, -r, 0, -0.35 * a, 0.4 * a, hydraulic) else triangle(s, 0, -r + 0.38 * a, 0, 0.35 * a, 0.4 * a, hydraulic) end
        end
        s:line(0, r, 0, r + 0.5 * a)
        s:line(0, -r, 0, -r - 0.5 * a)
        for _, y in ipairs({0.06 * a, -0.06 * a}) do -- the shaft
            local x = math.sqrt(r * r - y * y)
            s:line(x, y, r + 0.5 * a, y)
        end
        if variable then setting_arrow(s, -0.85 * a, -0.85 * a, 0.95 * a, 0.95 * a, a) end
    end
end

local function cylinder(double, cushion, both_rods)
    return function(s, a)
        local w, h = 3 * a, a
        s:rectangle(0, 0, w, h)
        local p = 0.8 * a -- the piston
        s:line(p, 0, p, h)
        s:line(p + 0.25 * a, 0, p + 0.25 * a, h)
        for _, y in ipairs({0.42 * h, 0.58 * h}) do
            s:line(p + 0.25 * a, y, w + 0.8 * a, y)
            if both_rods then s:line(p, y, -0.8 * a, y) end
        end
        s:line(w + 0.8 * a, 0.42 * h, w + 0.8 * a, 0.58 * h)
        if both_rods then s:line(-0.8 * a, 0.42 * h, -0.8 * a, 0.58 * h) end
        s:line(0.25 * a, 0, 0.25 * a, -0.5 * a)
        if double then
            s:line(w - 0.25 * a, 0, w - 0.25 * a, -0.5 * a)
        else -- driven back by its spring
            for _, y in ipairs({0.2 * h, 0.8 * h}) do spring(s, p + 0.25 * a, y, w - p - 0.25 * a, 0.1 * a) end
        end
        if cushion then
            for _, x in ipairs({p - 0.2 * a, p + 0.25 * a}) do s:rectangle(x, 0.3 * h, x + 0.2 * a, 0.7 * h) end
            setting_arrow(s, p - 0.45 * a, -0.15 * a, p + 0.75 * a, 1.2 * a, a)
        end
    end
end

-- One square with a way through it that pressure opens or closes.
local function pressure_valve(opens, returns)
    return function(s, a)
        s:rectangle(0, 0, a, a)
        local x = opens and 0.3 * a or 0.5 * a
        arrow(s, x, 0, x, a, 0.22 * a)
        s:line(0.5 * a, 0, 0.5 * a, -0.5 * a)
        s:line(0.5 * a, a, 0.5 * a, 1.5 * a)
        spring(s, a, 0.5 * a, 0.7 * a, 0.14 * a)
        setting_arrow(s, 1.05 * a, 0.15 * a, 1.65 * a, 0.9 * a, a)
        local from = returns and 1.25 * a or -0.25 * a -- the line that senses the pressure
        for _, l in ipairs({{0.5 * a, from, -0.4 * a, from}, {-0.4 * a, from, -0.4 * a, 0.5 * a}, {-0.4 * a, 0.5 * a, 0, 0.5 * a}}) do
            s:line(l[1], l[2], l[3], l[4], "hidden")
        end
    end
end

local function pipe(s, a, from, to) s:line(0, from * a, 0, to * a) end

local function diamond(s, a)
    s:poly({{0, -0.7 * a}, {0.7 * a, 0}, {0, 0.7 * a}, {-0.7 * a, 0}}, {closed = true})
    pipe(s, a, -1.2, -0.7)
    pipe(s, a, 0.7, 1.2)
end

local function throttle(s, a)
    s:poly({{-0.3 * a, -0.35 * a}, {-0.3 * a, 0.35 * a}}, {bulges = {0.45, 0}})
    s:poly({{0.3 * a, 0.35 * a}, {0.3 * a, -0.35 * a}}, {bulges = {0.45, 0}})
    pipe(s, a, -1, 1)
end

local function check(s, a, x)
    s:circle(x, 0.12 * a, 0.18 * a)
    s:poly({{x - 0.3 * a, 0.12 * a}, {x, -0.2 * a}, {x + 0.3 * a, 0.12 * a}})
end

local DRAW = {
    Pump = pump(), PumpVariable = pump(false, true), PumpBothWays = pump(true),
    Compressor = pump(), Motor = pump(false, false, true), MotorVariable = pump(false, true, true), MotorBothWays = pump(true, false, true),
    CylinderSingle = cylinder(false), CylinderDouble = cylinder(true), CylinderCushioned = cylinder(true, true), CylinderTwoRods = cylinder(true, false, true),
    ["Valve2/2"] = valve("2/2"), ["Valve3/2"] = valve("3/2"), ["Valve4/2"] = valve("4/2"), ["Valve4/3"] = valve("4/3"), ["Valve5/2"] = valve("5/2"),
    Relief = pressure_valve(true, false), Reducing = pressure_valve(false, true), Sequence = pressure_valve(true, false),
    Check = function(s, a)
        check(s, a, 0)
        pipe(s, a, -1, -0.2)
        pipe(s, a, 0.3, 1)
    end,
    CheckPiloted = function(s, a)
        check(s, a, 0)
        pipe(s, a, -1, -0.2)
        pipe(s, a, 0.3, 1)
        s:rectangle(-0.5 * a, -0.4 * a, 0.5 * a, 0.5 * a, "thin")
        s:line(-1 * a, -0.3 * a, 0, -0.3 * a, "hidden")
    end,
    Shuttle = function(s, a)
        s:rectangle(-0.8 * a, -0.35 * a, 0.8 * a, 0.35 * a)
        s:circle(-0.4 * a, 0, 0.18 * a)
        for _, side in ipairs({1, -1}) do
            s:line(side * 0.8 * a, 0, side * 1.3 * a, 0)
            s:poly({{side * 0.72 * a, 0.25 * a}, {side * 0.5 * a, 0}, {side * 0.72 * a, -0.25 * a}})
        end
        pipe(s, a, 0.35, 0.85)
    end,
    Throttle = throttle,
    ThrottleAdjustable = function(s, a)
        throttle(s, a)
        setting_arrow(s, -0.6 * a, -0.5 * a, 0.6 * a, 0.6 * a, a)
    end,
    FlowControl = function(s, a) -- an adjustable throttle with a check valve beside it
        throttle(s, a)
        setting_arrow(s, -0.6 * a, -0.5 * a, 0.6 * a, 0.6 * a, a)
        local x = 1.1 * a
        check(s, a, x)
        s:line(x, 0.3 * a, x, 0.8 * a)
        s:line(x, 0.8 * a, 0, 0.8 * a)
        s:line(x, -0.2 * a, x, -0.8 * a)
        s:line(x, -0.8 * a, 0, -0.8 * a)
        s:rectangle(-0.8 * a, -0.95 * a, 1.6 * a, 0.95 * a, "center")
    end,
    Shutoff = function(s, a)
        s:poly({{-0.5 * a, 0.3 * a}, {0.5 * a, -0.3 * a}, {0.5 * a, 0.3 * a}, {-0.5 * a, -0.3 * a}}, {closed = true})
        s:line(-a, 0, -0.5 * a, 0)
        s:line(0.5 * a, 0, a, 0)
    end,
    Filter = function(s, a)
        diamond(s, a)
        s:line(-0.7 * a, 0, 0.7 * a, 0, "hidden")
    end,
    Cooler = function(s, a)
        diamond(s, a)
        arrow(s, -0.1 * a, 0, -0.95 * a, 0, 0.2 * a)
        arrow(s, 0.1 * a, 0, 0.95 * a, 0, 0.2 * a)
    end,
    Heater = function(s, a)
        diamond(s, a)
        arrow(s, -0.95 * a, 0, -0.1 * a, 0, 0.2 * a)
        arrow(s, 0.95 * a, 0, 0.1 * a, 0, 0.2 * a)
    end,
    WaterTrap = function(s, a)
        diamond(s, a)
        s:line(-0.35 * a, -0.35 * a, 0.35 * a, -0.35 * a)
    end,
    Lubricator = function(s, a)
        diamond(s, a)
        s:line(0, 0.7 * a, 0, 0.35 * a)
    end,
    Tank = function(s, a)
        s:poly({{-0.5 * a, 0.35 * a}, {-0.5 * a, 0}, {0.5 * a, 0}, {0.5 * a, 0.35 * a}})
        pipe(s, a, 0.1, 1)
    end,
    Accumulator = function(s, a)
        s:poly({{-0.35 * a, 0.35 * a}, {-0.35 * a, 1.25 * a}, {0.35 * a, 1.25 * a}, {0.35 * a, 0.35 * a}}, {closed = true, bulges = {0, -1, 0, -1}})
        s:line(-0.35 * a, 0.8 * a, 0.35 * a, 0.8 * a)
        triangle(s, 0, 0.95 * a, 0, -0.3 * a, 0.35 * a, false) -- filled with gas
        pipe(s, a, -0.5, 0)
    end,
    Receiver = function(s, a)
        s:poly({{-0.75 * a, -0.35 * a}, {0.75 * a, -0.35 * a}, {0.75 * a, 0.35 * a}, {-0.75 * a, 0.35 * a}}, {closed = true, bulges = {0, 1, 0, 1}})
        s:line(-1.1 * a, 0, -1.6 * a, 0)
        s:line(1.1 * a, 0, 1.6 * a, 0)
    end,
    Gauge = function(s, a)
        s:circle(0, 0.5 * a, 0.5 * a)
        arrow(s, 0.25 * a, 0.2 * a, -0.25 * a, 0.8 * a, 0.18 * a)
        pipe(s, a, -0.5, 0)
    end,
    PressureSwitch = function(s, a)
        s:rectangle(-0.5 * a, 0, 0.5 * a, a)
        s:line(-0.35 * a, 0.5 * a, -0.1 * a, 0.5 * a)
        s:line(-0.1 * a, 0.5 * a, 0.18 * a, 0.72 * a)
        s:line(0.15 * a, 0.5 * a, 0.35 * a, 0.5 * a)
        spring(s, 0.5 * a, 0.5 * a, 0.6 * a, 0.12 * a)
        pipe(s, a, -0.5, 0)
    end,
    Silencer = function(s, a)
        s:rectangle(-0.35 * a, 0, 0.35 * a, 0.7 * a)
        for i = 1, 3 do s:line(-0.35 * a, 0.175 * a * i, 0.35 * a, 0.175 * a * i, "hidden") end
        pipe(s, a, -0.5, 0)
        triangle(s, 0, 1.05 * a, 0, 0.3 * a, 0.35 * a, false)
    end,
    Supply = function(s, a, v)
        triangle(s, 0, 0.4 * a, 0, 0.4 * a, 0.45 * a, v.medium == "Oil")
        pipe(s, a, 0.4, 1)
    end,
    ElectricMotor = function(s, a)
        s:circle(0, 0, 0.75 * a)
        s:text(-cad.text_width("M", 0.6 * a) / 2, -0.3 * a, "M", 0.6 * a)
        for _, y in ipairs({0.06 * a, -0.06 * a}) do s:line(0.75 * a, y, 1.25 * a, y) end
    end,
}

fluid.SYMBOLS = {
    "Pump", "PumpVariable", "PumpBothWays", "Compressor", "Motor", "MotorVariable", "MotorBothWays", "ElectricMotor",
    "CylinderSingle", "CylinderDouble", "CylinderCushioned", "CylinderTwoRods",
    "Valve2/2", "Valve3/2", "Valve4/2", "Valve4/3", "Valve5/2",
    "Relief", "Sequence", "Reducing", "Check", "CheckPiloted", "Shuttle", "Throttle", "ThrottleAdjustable", "FlowControl", "Shutoff",
    "Filter", "Cooler", "Heater", "WaterTrap", "Lubricator", "Tank", "Accumulator", "Receiver", "Gauge", "PressureSwitch", "Silencer", "Supply",
}

--- The sign as a sketch, `v.size` the side of a valve's square.
function fluid.sketch(v)
    local a = v.size
    if not (a > 0 and a < 1e6) then error("The size must be more than 0.", 0) end
    local draw = DRAW[v.symbol]
    if not draw then error(tostring(v.symbol) .. " is not one of these signs", 0) end
    local s = sketch.new()
    draw(s, a, v.symbol == "Compressor" and {medium = "Air"} or v)
    s:hidden("SYMBOL", v.symbol)
    if items.plain(v.label) ~= "" then
        local high, left = -math.huge, math.huge
        for _, e in ipairs(s.items) do
            if e.kind == "line" then high, left = math.max(high, e[2], e[4]), math.min(left, e[1], e[3])
            elseif e.kind == "poly" then for _, p in ipairs(e[1]) do high, left = math.max(high, p[2]), math.min(left, p[1]) end
                if v.symbol == "Accumulator" then high = math.max(high, 1.6 * a) end -- its rounded end
            elseif e.kind == "circle" then high, left = math.max(high, e[2] + e[3]), math.min(left, e[1] - e[3]) end
        end
        s:value("LABEL", items.plain(v.label), left, high + 0.2 * a, 0.35 * a, {prompt = "Label"})
    end
    return s
end

local last = {symbol = "Valve4/3", medium = "Oil", left = "Solenoid", right = "Solenoid", size = 10, angle = 0}

function fluid.command()
    local function fields(v)
        local symbol, list = v.symbol, {}
        if symbol:find("^Valve") then
            list[1] = {key = "left", label = "Operated on the left by", type = "choice", choices = fluid.OPERATIONS, default = last.left}
            list[2] = {key = "right", label = "Operated on the right by", type = "choice", choices = fluid.OPERATIONS, default = last.right}
        elseif symbol:find("^Pump") or symbol:find("^Motor") or symbol == "Supply" then
            list[1] = {key = "medium", label = "Runs with", type = "choice", choices = {"Oil", "Air"}, default = last.medium}
        end
        list[#list + 1] = {key = "label", label = "Label, such as 1V1", default = ""}
        list[#list + 1] = {key = "size", label = "Side of a valve's square", type = "number", default = last.size}
        list[#list + 1] = {key = "angle", label = "Angle", type = "number", default = last.angle}
        return list
    end
    local function drawing(values)
        local v = {medium = last.medium, left = "None", right = "None"}
        for key, value in pairs(values) do v[key] = value end
        return fluid.sketch(v):drawing("FLUID_" .. v.symbol:upper():gsub("/", ""), {angle = math.rad(values.angle)})
    end
    local v = session.form("Fluid Power Symbol", {{key = "symbol", label = "Symbol", choices = fluid.SYMBOLS, default = last.symbol}}, fields, drawing)
    if not v then return end
    if not (v.size > 0 and v.size < 1e6) then cad.echo("The size must be more than 0.") return end
    for key, value in pairs(v) do if last[key] ~= nil then last[key] = value end end
    local d = drawing(v)
    local at = ask.point("Specify the insertion point", {preview = d})
    if at then cad.place(d, at) end
end

return fluid
