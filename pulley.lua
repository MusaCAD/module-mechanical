-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- BELTPULLEY: a pulley for classical V-belts, with the grooves of ISO 4183 for its diameter, in
-- section or from in front.

local items = require "items"
local sketch = require "sketch"
local wheel = require "wheel"
local n = items.number

local pulley = {}

-- By the belt's section: width at the pitch line, height above it and depth below it, distance
-- between the grooves and from the last one to the edge, the pitch diameter up to which the smaller
-- groove angle is used, the two angles, and the smallest pitch diameter commonly used.
local BELTS = {
    Z = {8.5, 2, 9, 12, 8, 80, 34, 38, 50}, A = {11, 2.75, 11, 15, 10, 118, 34, 38, 75}, B = {14, 3.5, 14, 19, 12.5, 190, 34, 38, 125},
    C = {19, 4.8, 19, 25.5, 17, 315, 34, 38, 200}, D = {27, 8.1, 19.9, 37, 24, 499, 36, 38, 355}, E = {32, 9.6, 23.4, 44.5, 29, 629, 36, 38, 500},
}
pulley.BELTS = {"Z", "A", "B", "C", "D", "E"}

--- The sizes of a pulley; nil and why when there is none.
function pulley.sizes(belt, pitch, grooves)
    local b = BELTS[belt]
    if not b then return nil, tostring(belt) .. " is not a belt section." end
    if not (grooves >= 1 and grooves <= 12 and grooves == math.floor(grooves)) then return nil, "A pulley has from 1 to 12 grooves." end
    local g = {belt = belt, d = pitch, grooves = grooves, lp = b[1], above = b[2], below = b[3], apart = b[4], edge = b[5],
               angle = pitch <= b[6] and b[7] or b[8], least = b[9]}
    if not (pitch > 4 * (g.above + g.below)) then return nil, "The pitch diameter is too small for this belt." end
    g.outside = pitch + 2 * g.above
    g.floor = pitch - 2 * g.below
    g.width = (grooves - 1) * g.apart + 2 * g.edge
    g.top = g.lp + 2 * g.above * math.tan(math.rad(g.angle / 2))
    g.bottom = g.lp - 2 * g.below * math.tan(math.rad(g.angle / 2))
    return g
end

--- The pulley as a sketch about its axis, in section with the middle of its rim at x = 0.
function pulley.sketch(v)
    local g, why = pulley.sizes(v.belt, v.pitch, v.grooves)
    if not g then error(why, 0) end
    local s = sketch.new()
    local bore, hub = v.bore / 2, v.hub / 2
    if not (bore >= 0 and bore < g.floor / 2 - 2) then error("The bore must leave a rim under the grooves.", 0) end
    if v.view == "Section" then
        local w, ro, rf = g.width / 2, g.outside / 2, g.floor / 2
        local rim = rf - 0.6 * g.below -- the inside of the rim, when there is a web
        local web = v.web > 0 and v.web < g.width and hub > bore and hub < rim - 1
        local long = hub > bore and math.max(v.hub_length, 1) / 2 or w
        local top = {{-w, ro}}
        for i = 1, g.grooves do
            local x = (i - 1 - (g.grooves - 1) / 2) * g.apart
            for _, p in ipairs({{-g.top / 2, ro}, {-g.bottom / 2, rf}, {g.bottom / 2, rf}, {g.top / 2, ro}}) do top[#top + 1] = {x + p[1], p[2]} end
        end
        top[#top + 1] = {w, ro}
        local edges = {}
        local function right_side(sign, out) -- from the rim down to the bore
            if web then
                local t = v.web / 2
                for _, p in ipairs({{w, rim}, {t, rim}, {t, hub}, {long, hub}, {long, bore}}) do out[#out + 1] = {sign * p[1], p[2]} end
            elseif hub > bore and math.abs(long - w) > 1e-9 and hub < rf then
                for _, p in ipairs({{w, hub}, {long, hub}, {long, bore}}) do out[#out + 1] = {sign * p[1], p[2]} end
            else
                out[#out + 1] = {sign * w, bore}
            end
        end
        local points = top
        right_side(1, points)
        local left = {}
        right_side(-1, left)
        for i = #left, 1, -1 do points[#points + 1] = left[i] end
        local out = math.abs(left[#left][1])
        if bore > 0 then edges = {{-out, bore}, {out, bore}} end
        wheel.section(s, points, edges, math.max(0.1, g.outside / 100))
        for _, y in ipairs({g.d / 2, -g.d / 2}) do s:line(-w - 2, y, w + 2, y, "center") end
        for i = 1, g.grooves do
            local x = (i - 1 - (g.grooves - 1) / 2) * g.apart
            for _, y in ipairs({1, -1}) do s:line(x, y * (rf - 2), x, y * (ro + 2), "center") end
        end
        s:line(-math.max(w, out) - 3, 0, math.max(w, out) + 3, 0, "center")
    else
        s:circle(0, 0, g.outside / 2)
        s:circle(0, 0, g.d / 2, "center")
        if hub > bore then s:circle(0, 0, hub) end
        if bore > 0 then s:circle(0, 0, bore) end
        wheel.cross(s, g.outside / 2)
    end
    local name = "V-belt pulley " .. g.belt .. " " .. n(g.d) .. " x " .. n(g.grooves)
    s:hidden("NAME", name)
    s:hidden("STANDARD", "ISO 4183")
    s:hidden("MATERIAL", v.material or "")
    s:hidden("GROOVE", g.belt .. ", " .. n(g.angle) .. "%%d, " .. n(g.above + g.below) .. " deep")
    return s, g, name
end

local last = {belt = "A", pitch = 125, grooves = 2, view = "Section", bore = 24, hub = 55, hub_length = 40, web = 0, material = "Cast iron", angle = 0}

local function words(g, name)
    return string.format("%s: outside diameter %s, face width %s, groove %s degrees, %.2f wide at the top and %s deep.", name, n(g.outside), n(g.width),
                         n(g.angle), g.top, n(g.above + g.below)) ..
               (g.d < g.least and "\nBelts of section " .. g.belt .. " last longer on a pitch diameter of " .. n(g.least) .. " or more." or "")
end

function pulley.command()
    local function drawing(values)
        local s, g, name = pulley.sketch(values)
        return s:drawing("PULLEY_" .. values.belt .. "_" .. n(values.pitch) .. "_" .. values.view:upper(), {angle = math.rad(values.angle)}), words(g, name)
    end
    local v = ask.form("V-Belt Pulley", {
        {key = "belt", label = "Belt section", type = "choice", choices = pulley.BELTS, default = last.belt},
        {key = "pitch", label = "Pitch diameter", type = "number", default = last.pitch},
        {key = "grooves", label = "Grooves", type = "number", default = last.grooves},
        {key = "view", label = "View", type = "choice", choices = {"Section", "Front"}, default = last.view},
        {key = "bore", label = "Bore, 0 for none", type = "number", default = last.bore},
        {key = "hub", label = "Hub diameter, 0 for none", type = "number", default = last.hub},
        {key = "hub_length", label = "Hub length", type = "number", default = last.hub_length},
        {key = "web", label = "Web thickness, 0 for solid", type = "number", default = last.web},
        {key = "material", label = "Material", default = last.material},
        {key = "angle", label = "Angle", type = "number", default = last.angle},
    }, drawing)
    if not v then return end
    local ok, s, g, name = pcall(pulley.sketch, v)
    if not ok then cad.echo(s) return end
    last = v
    local d = drawing(v)
    local at = ask.point("Specify the middle of the pulley", {preview = d})
    if not at then return end
    cad.place(d, at)
    for line in words(g, name):gmatch("[^\n]+") do cad.echo(line) end
end

return pulley
