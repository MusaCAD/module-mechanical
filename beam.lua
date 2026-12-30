-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- BEAMCALC: a straight beam on its supports under point and line loads: the reactions, the shear,
-- the bending moment, the stress and the deflection, with their diagrams. Units: mm, N and N/mm2;
-- second moments in cm4 and section moduli in cm3, as tables of sections give them.

local items = require "items"
local sketch = require "sketch"
local steel = require "steel_shape"
local n = items.number

local beam = {}

-- "1000@500" is 1000 N at 500 mm; "2@0-1000" is 2 N/mm from 0 to 1000 mm.
function beam.loads(text, length)
    local list = {}
    for part in items.plain(text):gmatch("[^,;]+") do
        local t = part:gsub("%s", "")
        local p, a = t:match("^(-?[%d.]+)@([%d.]+)$")
        local q, from, to = t:match("^(-?[%d.]+)@([%d.]+)%-([%d.]+)$")
        local load = tonumber(p) and tonumber(a) and {p = tonumber(p), a = tonumber(a), b = tonumber(a)}
            or tonumber(q) and tonumber(from) and tonumber(to) and {q = tonumber(q), a = tonumber(from), b = tonumber(to)}
        if not load or load.q and load.b <= load.a then
            return nil, "\"" .. t .. "\" is not a load: type 1000@500 for a force in N, or 2@0-1000 for a line load in N/mm."
        end
        if load.b > length then return nil, "\"" .. t .. "\" is beyond the end of the beam." end
        list[#list + 1] = load
    end
    if #list == 0 then return nil, "Type at least one load, such as 1000@500." end
    return list
end

--- Second moment (mm4), section modulus (mm3) and mass (kg/m) from "IPE200", "Box100x50x4" or
--- "I1940W194".
function beam.section(text)
    local t = items.plain(text):gsub("%s", "")
    local i, w = t:match("^[Ii]([%d.]+)[Ww]([%d.]+)$")
    if tonumber(i) and tonumber(w) and tonumber(i) > 0 and tonumber(w) > 0 then return {I = i * 1e4, W = w * 1e3, mass = 0, name = t} end
    for _, family in ipairs(steel.FAMILIES) do
        local rest = t:match("^" .. family .. "([%d.xX*]+)$")
        local m = rest and steel.measures(family, rest)
        if m then
            local outlines = steel.section(family, m)
            local p, high, low = steel.properties(outlines), -math.huge, math.huge
            for _, q in ipairs(outlines[1].points) do high, low = math.max(high, q[2]), math.min(low, q[2]) end
            if family == "Round" or family == "Tube" then high, low = m[1] / 2, -m[1] / 2 end
            return {I = p.Ix, W = p.Ix / math.max(high - p.y, p.y - low), mass = p.mass, name = t}
        end
    end
    return nil, "\"" .. t .. "\" is not a section: type IPE200, Box100x50x4, Round30, or its Ix and Wx as I1940W194."
end

-- Solves a system of linear equations; nil when it has no single answer.
local function solve(a, b)
    local size = #b
    for i = 1, size do
        local best = i
        for r = i + 1, size do if math.abs(a[r][i]) > math.abs(a[best][i]) then best = r end end
        if math.abs(a[best][i]) < 1e-9 then return end
        a[i], a[best], b[i], b[best] = a[best], a[i], b[best], b[i]
        for r = i + 1, size do
            local f = a[r][i] / a[i][i]
            if f ~= 0 then
                for c = i, size do a[r][c] = a[r][c] - f * a[i][c] end
                b[r] = b[r] - f * b[i]
            end
        end
    end
    local x = {}
    for i = size, 1, -1 do
        local sum = b[i]
        for c = i + 1, size do sum = sum - a[i][c] * x[c] end
        x[i] = sum / a[i][i]
    end
    return x
end

local function past(x, a, power) return x > a and (x - a) ^ power or 0 end

--- What the beam does. `supports` is {{x, fixed = true}, ...}. Loads act downwards. Lengths are
--- taken as parts of the beam's while solving, which keeps the numbers of one size.
function beam.solve(length, supports, loads, EI)
    local L, S = length, #supports
    local unknown = {} -- a force for each support, a moment for each fixed one, and the two constants
    for i, s in ipairs(supports) do unknown[#unknown + 1] = {i = i, x = s[1] / L} end
    for i, s in ipairs(supports) do if s.fixed then unknown[#unknown + 1] = {i = i, x = s[1] / L, moment = true} end end
    local many = #unknown + 2
    local rows, right = {}, {}
    local function deflection(x, u) return u.moment and past(x, u.x, 2) / 2 or past(x, u.x, 3) / 6 end
    local function slope(x, u) return u.moment and past(x, u.x, 1) or past(x, u.x, 2) / 2 end
    local function loaded(x, how) -- the loads' part of the deflection, slope or moment at x
        local sum = 0
        for _, l in ipairs(loads) do
            local a, b = l.a / L, l.b / L
            local k = ({deflection = {3, 6}, slope = {2, 2}, moment = {1, 1}, shear = {0, 1}})[how]
            if l.p then sum = sum + l.p * past(x, a, k[1]) / k[2]
            else sum = sum + l.q * L * (past(x, a, k[1] + 1) - past(x, b, k[1] + 1)) / (k[2] * (k[1] + 1)) end
        end
        return sum
    end
    for _, u in ipairs(unknown) do -- no movement at a support, no turning at a fixed one
        local row = {}
        for c, w in ipairs(unknown) do row[c] = u.moment and slope(u.x, w) or deflection(u.x, w) end
        row[many - 1], row[many] = u.moment and 1 or u.x, u.moment and 0 or 1
        rows[#rows + 1], right[#right + 1] = row, loaded(u.x, u.moment and "slope" or "deflection")
    end
    local forces, moments = {}, {}
    for c, u in ipairs(unknown) do forces[c], moments[c] = u.moment and 0 or 1, u.moment and 1 or 1 - u.x end
    forces[many - 1], forces[many], moments[many - 1], moments[many] = 0, 0, 0, 0
    rows[#rows + 1], right[#right + 1] = forces, loaded(1 + 1e-12, "shear")
    rows[#rows + 1], right[#right + 1] = moments, loaded(1, "moment")
    local x = solve(rows, right)
    if not x then return nil, "The beam can move: it needs two supports, or one fixed end." end

    local r = {forces = {}, moments = {}, points = {}}
    for c, u in ipairs(unknown) do
        if u.moment then r.moments[u.i] = x[c] * L else r.forces[u.i] = x[c] end
    end
    local at = {} -- everywhere, and on both sides of each jump
    for i = 0, 400 do at[#at + 1] = i / 400 end
    local function jump(p) at[#at + 1] = math.max(0, p - 1e-9) at[#at + 1] = math.min(1, p + 1e-9) end
    for _, l in ipairs(loads) do jump(l.a / L) jump(l.b / L) end
    for _, s in ipairs(supports) do jump(s[1] / L) end
    table.sort(at)
    for _, p in ipairs(at) do
        local V, M, y = -loaded(p, "shear"), -loaded(p, "moment"), -loaded(p, "deflection") + x[many - 1] * p + x[many]
        for c, u in ipairs(unknown) do
            V = V + (u.moment and 0 or past(p, u.x, 0)) * x[c]
            M = M + (u.moment and past(p, u.x, 0) or past(p, u.x, 1)) * x[c]
            y = y + deflection(p, u) * x[c]
        end
        r.points[#r.points + 1] = {x = p * L, V = V, M = M * L, y = y * L ^ 3 / EI}
    end
    for _, key in ipairs({"V", "M", "y"}) do
        local best = r.points[1]
        for _, p in ipairs(r.points) do if math.abs(p[key]) > math.abs(best[key]) * (1 + 1e-9) then best = p end end
        r[key] = best
    end
    return r
end

--- The supports from the form's values.
function beam.supports(v)
    local list = {}
    if v.left ~= "Free" then list[1] = {0, fixed = v.left == "Fixed"} end
    for word in items.plain(v.more):gmatch("[^,;%s]+") do
        local x = tonumber(word)
        if not x or x <= 0 or x >= v.length then return nil, "\"" .. word .. "\" is not a place between the ends of the beam." end
        list[#list + 1] = {x}
    end
    if v.right ~= "Free" then list[#list + 1] = {v.length, fixed = v.right == "Fixed"} end
    if #list > 12 then return nil, "At most 12 supports." end
    return list
end

local function short(x) return string.format("%.4g", math.abs(x) < 5e-5 and 0 or x) end

--- All results and the diagrams as a sketch, `v.width` wide, its upper left corner at 0, 0.
function beam.sketch(v)
    if not (v.length > 0) then error("The length must be more than 0.", 0) end
    if not (v.height > 0 and v.width > 0) then error("The drawing must be larger than 0.", 0) end
    local loads, why = beam.loads(v.loads, v.length)
    if not loads then error(why, 0) end
    local section, supports
    section, why = beam.section(v.section)
    if not section then error(why, 0) end
    supports, why = beam.supports(v)
    if not supports then error(why, 0) end
    if v.own and section.mass > 0 then loads[#loads + 1] = {q = section.mass * 9.81 / 1000, a = 0, b = v.length} end
    local r
    r, why = beam.solve(v.length, supports, loads, v.modulus * section.I)
    if not r then error(why, 0) end
    r.section, r.stress, r.supports = section, math.abs(r.M.M) / section.W, supports

    local s, h, k = sketch.new(), v.height, v.width / v.length
    -- The beam with its loads and supports.
    local y = -6 * h
    s:line(0, y, v.width, y, "wide")
    for _, l in ipairs(loads) do
        local down = (l.p or l.q) >= 0 and 1 or -1
        local function arrow(x, tall)
            local top = y + down * tall
            s:poly({{x, y}, {x, y + down * 0.8 * h}, {x, top}}, {widths = {{0, 0.3 * h}, {0, 0}}, style = "thin"})
        end
        local text = l.p and short(math.abs(l.p)) .. " N" or short(math.abs(l.q)) .. " N/mm"
        if l.p then
            arrow(l.a * k, 3.4 * h)
            s:text(l.a * k + 0.3 * h, y + down * 3 * h - (down < 0 and h or 0), text, h)
        else
            local count = math.max(2, math.floor((l.b - l.a) * k / (1.5 * h)))
            for i = 0, count do arrow((l.a + (l.b - l.a) * i / count) * k, 1.6 * h) end
            s:line(l.a * k, y + down * 1.6 * h, l.b * k, y + down * 1.6 * h, "thin")
            s:text((l.a + l.b) / 2 * k + 0.2 * h, y + down * 1.9 * h - (down < 0 and h or 0), text, h)
        end
    end
    for i, p in ipairs(supports) do
        local x = p[1] * k
        if p.fixed then
            local way = p[1] == 0 and -1 or 1
            s:line(x, y - 1.2 * h, x, y + 1.2 * h)
            for j = 0, 4 do s:line(x, y - 1.2 * h + j * 0.6 * h, x + way * 0.6 * h, y - 1.8 * h + j * 0.6 * h, "thin") end
        else
            s:poly({{x, y}, {x - 0.7 * h, y - 1.2 * h}, {x + 0.7 * h, y - 1.2 * h}}, {closed = true})
            s:line(x - h, y - 1.4 * h, x + h, y - 1.4 * h, "thin")
        end
        s:text(x - 0.7 * h, y - 3 * h, short(r.forces[i]) .. " N", h)
    end
    -- The diagrams, one under another; a moment that bends the beam downwards is drawn downwards.
    local tall = 5 * h
    for i, d in ipairs({{"V", "Shear", "N", 1, 1}, {"M", "Moment", "N m", -1, 1e-3}, {"y", "Deflection", "mm", 1, 1}}) do
        local key, name, unit, sign, scale = table.unpack(d)
        local zero = y - 6 * h - (i - 1) * (2 * tall + 3 * h) - tall
        local most = math.abs(r[key][key])
        local points = {}
        if key ~= "y" then points[1] = {0, zero} end
        for _, p in ipairs(r.points) do points[#points + 1] = {p.x * k, zero + (most > 0 and sign * p[key] / most * tall * 0.9 or 0)} end
        if key ~= "y" then points[#points + 1] = {v.width, zero} end
        s:poly(points, {style = key == "y" and "wide" or ""})
        s:line(0, zero, v.width, zero, "thin")
        s:text(0, zero + tall + 0.4 * h, name .. ": at most " .. short(r[key][key] * scale) .. " " .. unit .. " at " .. short(r[key].x) .. " mm", h)
    end
    local low = y - 6 * h - 3 * (2 * tall + 3 * h)
    s:text(0, low, "Section " .. section.name .. ": Ix " .. short(section.I / 1e4) .. " cm4, Wx " .. short(section.W / 1e3) .. " cm3, bending stress " ..
               short(r.stress) .. " N/mm2", h)
    s:hidden("LOADS", items.plain(v.loads))
    s:hidden("SECTION", section.name)
    s:hidden("MOMENT", short(r.M.M / 1000))
    s:hidden("STRESS", short(r.stress))
    s:hidden("DEFLECTION", short(r.y.y))
    return s, r
end

local function words(r)
    return "Largest moment " .. short(r.M.M / 1000) .. " N m, stress " .. short(r.stress) .. " N/mm2, deflection " .. short(r.y.y) .. " mm."
end

local last = {length = 2000, left = "Pinned", right = "Pinned", more = "", loads = "5000@1000", section = "IPE100", own = false, modulus = 210000,
              width = 150, height = 2.5}

function beam.command()
    local supports = {"Pinned", "Fixed", "Free"}
    local v = ask.form("Beam", {
        {key = "length", label = "Length, mm", type = "number", default = last.length},
        {key = "left", label = "Left end", type = "choice", choices = supports, default = last.left},
        {key = "right", label = "Right end", type = "choice", choices = supports, default = last.right},
        {key = "more", label = "More supports at", default = last.more},
        {key = "loads", label = "Loads, 5000@1000 or 2@0-1000", default = last.loads},
        {key = "section", label = "Section, IPE100 or I171W34.2", default = last.section},
        {key = "own", label = "Add its own weight", type = "check", default = last.own},
        {key = "modulus", label = "Elastic modulus, N/mm2", type = "number", default = last.modulus},
        {key = "width", label = "Width of the diagrams", type = "number", default = last.width},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values)
        local s, r = beam.sketch(values)
        return s:drawing("BEAM"), words(r)
    end)
    if not v then return end
    if not (v.modulus > 0) then cad.echo("The elastic modulus must be more than 0.") return end
    local ok, s, r = pcall(beam.sketch, v)
    if not ok then cad.echo(s) return end
    last = v
    local d = s:drawing("BEAM")
    local at = ask.point("Specify the upper left corner of the diagrams", {preview = d})
    if not at then return end
    cad.place(d, at)
    for i, p in ipairs(r.supports) do
        cad.echo("Support at " .. n(p[1]) .. " mm: " .. short(r.forces[i]) .. " N" .. (p.fixed and " and " .. short(r.moments[i] / 1000) .. " N m." or "."))
    end
    cad.echo(words(r))
end

return beam
