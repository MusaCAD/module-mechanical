-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SPRING: compression, extension and torsion springs of round wire and stacks of disc springs, from
-- the side, in section or simplified, with their rate, force and stress. The formulas are those of
-- EN 13906 for coil springs and of Almen and Laszlo for disc springs. Units: mm, N and N/mm2.

local clip = require "clip"
local grid = require "grid"
local items = require "items"
local session = require "session"
local sketch = require "sketch"

local spring = {}

spring.KINDS = {"Compression", "Extension", "Torsion", "Disc"}

-- Disc springs of DIN 2093 (now EN 16983), series A, B and C: outside diameter, inside diameter,
-- thickness t and free height l0.
local DISCS = {
    A = {
        {8, 4.2, 0.4, 0.6}, {10, 5.2, 0.5, 0.75}, {12.5, 6.2, 0.7, 1}, {14, 7.2, 0.8, 1.1}, {16, 8.2, 0.9, 1.25}, {18, 9.2, 1, 1.4},
        {20, 10.2, 1.1, 1.55}, {22.5, 11.2, 1.25, 1.75}, {25, 12.2, 1.5, 2.05}, {28, 14.2, 1.5, 2.15}, {31.5, 16.3, 1.75, 2.45},
        {35.5, 18.3, 2, 2.8}, {40, 20.4, 2.25, 3.15}, {45, 22.4, 2.5, 3.5}, {50, 25.4, 3, 4.1}, {56, 28.5, 3, 4.3}, {63, 31, 3.5, 4.9},
        {71, 36, 4, 5.6}, {80, 41, 5, 6.7}, {90, 46, 5, 7}, {100, 51, 6, 8.2}, {112, 57, 6, 8.5}, {125, 64, 8, 10.6}, {140, 72, 8, 11.2},
        {160, 82, 10, 13.5}, {180, 92, 10, 14}, {200, 102, 12, 16.2}, {225, 112, 12, 17}, {250, 127, 14, 19.6},
    },
    B = {
        {8, 4.2, 0.3, 0.55}, {10, 5.2, 0.4, 0.7}, {12.5, 6.2, 0.5, 0.85}, {14, 7.2, 0.5, 0.9}, {16, 8.2, 0.6, 1.05}, {18, 9.2, 0.7, 1.2},
        {20, 10.2, 0.8, 1.35}, {22.5, 11.2, 0.8, 1.45}, {25, 12.2, 0.9, 1.6}, {28, 14.2, 1, 1.8}, {31.5, 16.3, 1.25, 2.15},
        {35.5, 18.3, 1.25, 2.25}, {40, 20.4, 1.5, 2.65}, {45, 22.4, 1.75, 3.05}, {50, 25.4, 2, 3.4}, {56, 28.5, 2, 3.6}, {63, 31, 2.5, 4.25},
        {71, 36, 2.5, 4.5}, {80, 41, 3, 5.3}, {90, 46, 3.5, 6}, {100, 51, 3.5, 6.3}, {112, 57, 4, 7.2}, {125, 64, 5, 8.5}, {140, 72, 5, 9},
        {160, 82, 6, 10.5}, {180, 92, 6, 11.1}, {200, 102, 8, 13.6}, {225, 112, 8, 14.5}, {250, 127, 10, 17},
    },
    C = {
        {8, 4.2, 0.2, 0.45}, {10, 5.2, 0.25, 0.55}, {12.5, 6.2, 0.35, 0.8}, {14, 7.2, 0.35, 0.8}, {16, 8.2, 0.4, 0.9}, {18, 9.2, 0.45, 1.05},
        {20, 10.2, 0.5, 1.15}, {22.5, 11.2, 0.6, 1.4}, {25, 12.2, 0.7, 1.6}, {28, 14.2, 0.8, 1.8}, {31.5, 16.3, 0.8, 1.85},
        {35.5, 18.3, 0.9, 2.05}, {40, 20.4, 1, 2.3}, {45, 22.4, 1.25, 2.85}, {50, 25.4, 1.25, 2.85}, {56, 28.5, 1.5, 3.45},
        {63, 31, 1.8, 4.15}, {71, 36, 2, 4.6}, {80, 41, 2.25, 5.2}, {90, 46, 2.5, 5.7}, {100, 51, 2.7, 6.2}, {112, 57, 3, 6.9},
        {125, 64, 3.5, 8}, {140, 72, 3.8, 8.7}, {160, 82, 4.3, 9.9}, {180, 92, 4.8, 11}, {200, 102, 5.5, 12.5}, {225, 112, 6.5, 13.6},
        {250, 127, 7, 14.8},
    },
}

--- The names of the disc springs, such as "A50": the series and the outside diameter.
function spring.disc_sizes()
    local list = {}
    for _, series in ipairs({"A", "B", "C"}) do
        for _, row in ipairs(DISCS[series]) do list[#list + 1] = series .. items.number(row[1]) end
    end
    return list
end

local function disc(name)
    local series, de = name:match("^([ABC])([%d.]+)$")
    for _, row in ipairs(series and DISCS[series] or {}) do
        if row[1] == tonumber(de) then return {De = row[1], Di = row[2], t = row[3], l0 = row[4], h0 = row[4] - row[3], series = series} end
    end
end

--- The force of one disc pressed by s.
function spring.disc_force(p, s, E)
    local ratio = p.De / p.Di
    local k1 = ((ratio - 1) / ratio) ^ 2 / ((ratio + 1) / (ratio - 1) - 2 / math.log(ratio)) / math.pi
    local h, x = p.h0 / p.t, s / p.t
    return 4 * E / (1 - 0.3 ^ 2) * p.t ^ 4 / (k1 * p.De ^ 2) * x * ((h - x) * (h - x / 2) + 1)
end

-- What the ends of a compression spring add: turns without spring action, and wire in its length.
local ENDS = {Ground = {2, 2, 2}, Closed = {2, 3, 3}, Open = {0, 1, 1}}

--- What a spring does: a table of values, or nil and why it cannot be made. Without `force` it cannot
--- be loaded as asked, and `note` says why.
function spring.calculate(kind, v)
    local r = {}
    if kind == "Disc" then
        local p = disc(v.disc)
        if not p then return nil, v.disc .. " is not a disc spring of the standard." end
        for _, key in ipairs({"parallel", "series"}) do
            if not (v[key] >= 1 and v[key] <= 100 and v[key] == math.floor(v[key])) then return nil, "The discs are counted in whole numbers from 1 to 100." end
        end
        r.disc, r.length = p, v.series * (p.l0 + (v.parallel - 1) * p.t)
        r.flat = v.series * v.parallel * p.t
        if v.travel >= 0 and v.travel <= v.series * p.h0 then
            r.force = v.parallel * spring.disc_force(p, v.travel / v.series, v.modulus)
        else
            r.note = "This stack can be pressed by " .. items.number(tonumber(string.format("%.3f", v.series * p.h0))) .. " mm at most."
        end
        r.at = 0.75 * p.h0 * v.series
        r.most = v.parallel * spring.disc_force(p, 0.75 * p.h0, v.modulus)
        return r
    end
    local d, D, n = v.wire, v.mean, v.turns
    if not (d > 0 and D > d) then return nil, "The mean diameter must be more than the wire's." end
    if not (n >= 1 and n <= 200) then return nil, "The active turns are from 1 to 200." end
    r.index = D / d
    if r.index < 3 then return nil, "The mean diameter is at least 3 times the wire's, or the spring cannot be coiled." end
    if r.index > 25 then r.note = "The mean diameter is more than 25 times the wire's: the spring is hard to make." end
    local w = r.index
    if kind == "Torsion" then
        local moment = v.force
        r.length = (n + 1) * d
        r.rate = v.modulus * d ^ 4 / (3667 * D * n) -- N mm for each degree
        r.travel = moment / r.rate
        r.stress = (w + 0.07) / (w - 0.75) * 32 * moment / (math.pi * d ^ 3)
        return r
    end
    r.rate = v.modulus * d ^ 4 / (8 * D ^ 3 * n)
    r.factor = (w + 0.5) / (w - 0.75)
    local function stress(force) return r.factor * 8 * D * force / (math.pi * d ^ 3) end
    if kind == "Compression" then
        local ends = ENDS[v.ends]
        r.total = n + ends[1]
        r.length = v.length
        r.pitch = (v.length - ends[2] * d) / n
        r.solid = (n + ends[3]) * d
        if r.pitch < d * 1.0001 then return nil, "Pressed together these turns are " .. items.number(r.solid) .. " mm long: the spring must be longer." end
        r.travel = v.length - v.pressed
        r.solid_stress = stress(r.rate * (v.length - r.solid))
        if r.travel >= 0 and v.pressed >= r.solid - 1e-9 then
            r.force = r.rate * r.travel
            r.stress = stress(r.force)
        else
            r.note = "No force: the working length is between " .. items.number(r.solid) .. " and " .. items.number(v.length) .. " mm."
        end
        if r.force and v.length / D > 4 then r.note = "Longer than 4 times its mean diameter: let it run in a tube or on a pin, or it may buckle." end
    else
        r.total = n
        r.body = (n + 1) * d
        r.length = r.body + 2 * (D - d)
        r.travel = v.pressed - r.length
        if r.travel >= 0 then
            r.force = v.initial + r.rate * r.travel
            r.stress = stress(r.force)
        else
            r.note = "No force: the spring is " .. items.number(r.length) .. " mm long over its hooks, and the working length must be more."
        end
    end
    return r
end

-- The drawing of the coils: the wire goes from the top to the bottom in front and back up behind.
local function coils(s, v, axial, turns, view, length)
    local d, R = v.wire, v.mean / 2
    local window = clip.region({kind = "polyline", points = {
        {x = 0, y = -R - d}, {x = length, y = -R - d}, {x = length, y = R + d}, {x = 0, y = R + d}}})
    local function piece(p, style)
        for _, c in ipairs(clip.cut(p, window)) do
            local q = c[1]
            if c[2] ~= "out" then
                if #q == 4 then s:line(q[1], q[2], q[3], q[4], style)
                elseif math.abs(q[5]) > 2 * math.pi - 1e-9 then s:circle(q[1], q[2], q[3], style)
                else
                    local from, to = q[4], q[4] + q[5]
                    if to < from then from, to = to, from end
                    s:arc(q[1], q[2], q[3], from, to, style)
                end
            end
        end
    end
    -- The band of half a turn, from the wire's middle at a to its middle at b.
    local function band(ax, ay, bx, by)
        local l = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
        local nx, ny = -(by - ay) / l * d / 2, (bx - ax) / l * d / 2
        local angle = math.atan(ny, nx)
        return {
            sides = {{ax + nx, ay + ny, bx + nx, by + ny}, {ax - nx, ay - ny, bx - nx, by - ny}},
            caps = {{ax, ay, d / 2, angle, math.pi}, {bx, by, d / 2, angle, -math.pi}},
            region = clip.region({kind = "polyline", bulges = {0, -1, 0, -1}, points = {
                {x = ax + nx, y = ay + ny}, {x = bx + nx, y = by + ny}, {x = bx - nx, y = by - ny}, {x = ax - nx, y = ay - ny}}}),
        }
    end
    local halves = math.max(1, math.floor(2 * turns + 1e-9))
    local last = 2 * turns
    local function middle(i) return axial(math.min(i, last) / 2), (i % 2 == 0 and 1 or -1) * R end
    if view == "Simple" then
        local points = {}
        for i = 0, halves do points[#points + 1] = {middle(i)} end
        s:poly(points)
        return
    end
    local front, back = {}, {}
    for i = 0, halves - 1 do
        local ax, ay = middle(i)
        local bx, by = middle(i + 1)
        local b = band(ax, ay, bx, by)
        if i % 2 == 0 then front[#front + 1] = b else back[#back + 1] = b end
    end
    if view == "Side" then
        for _, b in ipairs(front) do
            for _, p in ipairs(b.sides) do piece(p) end
            for _, p in ipairs(b.caps) do piece(p) end
        end
        for i, b in ipairs(back) do -- seen only between the turns in front of it
            local seen = b.sides
            for _, f in ipairs({front[i], front[i + 1]}) do
                local rest = {}
                for _, p in ipairs(seen) do
                    for _, c in ipairs(clip.cut(p, f.region)) do if c[2] == "out" then rest[#rest + 1] = c[1] end end
                end
                seen = rest
            end
            for _, p in ipairs(seen) do piece(p) end
        end
    else -- cut through the axis: the cut wire, and the turns behind it
        local wire = {}
        for i = 0, halves do
            local x, y = middle(i)
            local disk = {}
            for k = 0, 23 do
                local a = k / 24 * 2 * math.pi
                disk[#disk + 1] = {math.max(0, math.min(length, x + d / 2 * math.cos(a))), y + d / 2 * math.sin(a)}
            end
            if x > -d / 2 + 1e-9 and x < length + d / 2 - 1e-9 then
                s:hatch({disk}, math.max(0.05, d / 12), 0)
                piece({x, y, d / 2, 0, 2 * math.pi})
                wire[#wire + 1] = clip.region({kind = "circle", center = {x = x, y = y}, radius = d / 2})
            end
        end
        for _, b in ipairs(back) do
            local seen = b.sides
            for _, w in ipairs(wire) do
                local rest = {}
                for _, p in ipairs(seen) do
                    for _, c in ipairs(clip.cut(p, w)) do if c[2] == "out" then rest[#rest + 1] = c[1] end end
                end
                seen = rest
            end
            for _, p in ipairs(seen) do piece(p) end
        end
    end
end

--- The spring as a sketch, its left end at 0, 0 and its axis along x.
function spring.sketch(kind, v)
    local r, why = spring.calculate(kind, v)
    if not r then error(why, 0) end
    local s = sketch.new()
    local n = items.number
    local name
    if kind == "Disc" then
        local p, x = r.disc, 0
        for i = 1, v.series do
            local up = i % 2 == 1 -- the discs of a stack stand back to back
            for j = 0, v.parallel - 1 do
                local at = x + j * p.t
                local outer, inner = up and at + p.h0 or at, up and at or at + p.h0
                if v.view == "Section" then
                    for _, side in ipairs({1, -1}) do
                        local loop = {{outer, side * p.De / 2}, {inner, side * p.Di / 2}, {inner + p.t, side * p.Di / 2}, {outer + p.t, side * p.De / 2}}
                        s:poly(loop, {closed = true})
                        s:hatch({loop}, math.max(0.05, p.t / 6), (i + j) % 2 * math.pi / 2)
                    end
                    s:line(inner, -p.Di / 2, inner, p.Di / 2)
                    s:line(inner + p.t, -p.Di / 2, inner + p.t, p.Di / 2)
                else -- the rim, and the cone where nothing lies on it
                    s:rectangle(outer, -p.De / 2, outer + p.t, p.De / 2)
                    if j == (up and 0 or v.parallel - 1) then
                        local rim, eye = up and outer or outer + p.t, up and inner or inner + p.t
                        for _, side in ipairs({1, -1}) do s:line(rim, side * p.De / 2, eye, side * p.Di / 2) end
                        if up and i == 1 or not up and i == v.series then s:line(eye, -p.Di / 2, eye, p.Di / 2) end
                    end
                end
            end
            x = x + p.l0 + (v.parallel - 1) * p.t
        end
        name = "Disc spring " .. p.series .. " " .. n(p.De) .. " x " .. n(p.Di) .. " x " .. n(p.t)
        s:hidden("STANDARD", "EN 16983 - " .. p.series .. " " .. n(p.De))
        s:hidden("COUNT", n(v.series * v.parallel))
    else
        local d, D = v.wire, v.mean
        if kind == "Compression" then
            local ground, ends = v.ends == "Ground", ENDS[v.ends]
            local dead = ends[1] / 2 -- turns at each end that lie on their neighbour
            coils(s, v, function(t)
                local x = ground and 0 or d / 2
                x = x + math.min(t, dead) * d
                if t > dead then x = x + math.min(t - dead, v.turns) * r.pitch end
                if t > dead + v.turns then x = x + (t - dead - v.turns) * d end
                return x
            end, r.total, v.view, v.length)
            if ground and v.view ~= "Simple" then
                for _, x in ipairs({0, v.length}) do s:line(x, -(D + d) / 2, x, (D + d) / 2) end
            end
        else
            coils(s, v, function(t) return d / 2 + t * d end, v.turns, v.view, (v.turns + 1) * d)
            if kind == "Extension" then
                local outer, inner = (D + d) / 2, (D - d) / 2
                for _, e in ipairs({{-inner, 1}, {r.body + inner, -1}}) do
                    local open = math.acos(math.min(1, inner / outer)) -- where the loop leaves the body
                    local turn = e[2] > 0 and 0 or math.pi
                    if v.view == "Simple" then s:circle(e[1], 0, D / 2)
                    else
                        s:arc(e[1], 0, outer, turn + open, turn + 2 * math.pi - open)
                        s:circle(e[1], 0, inner)
                    end
                end
            else -- the legs, straight out from the first and the last turn
                local far = D / 2 + v.leg
                for _, x in ipairs({0, r.length - d}) do
                    if v.view == "Simple" then s:line(x + d / 2, -D / 2, x + d / 2, -far)
                    else s:poly({{x, -D / 2}, {x, -far}, {x + d, -far}, {x + d, -D / 2}}) end
                end
            end
        end
        name = kind .. " spring " .. n(d) .. " x " .. n(D) .. " x " .. n(tonumber(string.format("%.2f", r.length)))
        s:hidden("STANDARD", "")
        s:hidden("TURNS", n(v.turns))
        s:hidden("RATE", string.format("%.4g", r.rate))
    end
    local over = 0.05 * r.length + 2
    local left, right = kind == "Extension" and -(v.mean) or 0, kind == "Extension" and r.body + v.mean or r.length
    s:line(left - over, 0, right + over, 0, "center")
    s:hidden("NAME", name)
    s:hidden("MATERIAL", v.material or "")
    return s, r, name
end

local DATA = {{tag = "WHAT", heading = "Spring"}, {tag = "VALUE", heading = ""}}

--- The rows of the spring's data.
function spring.rows(kind, v, r)
    local function f(x, digits) return items.number(tonumber(string.format("%." .. (digits or 2) .. "f", x))) end
    local rows = {}
    local function add(what, value) rows[#rows + 1] = {WHAT = what, VALUE = value} end
    if kind == "Disc" then
        add("Disc", r.disc.series .. " " .. f(r.disc.De) .. " x " .. f(r.disc.Di) .. " x " .. f(r.disc.t))
        add("Discs in parallel", f(v.parallel))
        add("Sets in series", f(v.series))
        add("Free length", f(r.length) .. " mm")
        if r.force then add("Force at " .. f(v.travel) .. " mm", f(r.force, 0) .. " N") end
        add("Force at 3/4 of its travel, " .. f(r.at) .. " mm", f(r.most, 0) .. " N")
        return rows
    end
    add("Wire diameter", f(v.wire) .. " mm")
    add("Mean coil diameter", f(v.mean) .. " mm")
    add("Active turns", f(v.turns))
    if kind == "Compression" then add("Turns in all", f(r.total)) end
    add(kind == "Torsion" and "Body length" or "Free length", f(r.length) .. " mm")
    if kind == "Torsion" then
        add("Rate", f(r.rate, 3) .. " N mm for each degree")
        add("Angle at " .. f(v.force) .. " N mm", f(r.travel) .. "%%d")
        add("Bending stress", f(r.stress, 0) .. " N/mm2")
    else
        add("Rate", f(r.rate, 3) .. " N/mm")
        if r.force then
            add("Force at " .. f(v.pressed) .. " mm", f(r.force, 1) .. " N")
            add("Shear stress at that force", f(r.stress, 0) .. " N/mm2")
        end
        if kind == "Compression" then
            add("Solid length", f(r.solid) .. " mm")
            add("Shear stress when solid", f(r.solid_stress, 0) .. " N/mm2")
        end
    end
    return rows
end

--- The spring's data in words, a line for each.
function spring.words(kind, v, r)
    local rows, lines = spring.rows(kind, v, r), {}
    for i = kind == "Compression" and 5 or 4, #rows do lines[#lines + 1] = rows[i].WHAT .. ": " .. rows[i].VALUE:gsub("%%%%d", "°") .. "." end
    lines[#lines + 1] = r.note
    return table.concat(lines, "\n")
end

local last = {kind = "Compression", wire = 2, mean = 16, turns = 6, length = 40, pressed = 25, ends = "Ground", initial = 0,
              force = 500, leg = 20, disc = "A50", parallel = 1, series = 4, travel = 1, shear = 81500, elastic = 206000,
              view = "Side", material = "Spring steel", angle = 0, data = false, height = 2.5}

function spring.command()
    -- Each kind has its own values; the ones it shares with the last kind stay.
    local function fields(v, key)
        local kind, list = v.kind, {}
        local function number(name, label, default, fresh)
            list[#list + 1] = {key = name, label = label, type = "number", default = default or last[name], fresh = fresh}
        end
        if kind == "Disc" then
            list[1] = {key = "disc", label = "Series and diameter", type = "choice", choices = spring.disc_sizes(), default = last.disc}
            number("parallel", "Discs in parallel")
            number("series", "Sets in series")
            number("travel", "Pressed by")
            number("modulus", "Elastic modulus, N/mm2", last.elastic, key == "kind")
        else
            number("wire", "Wire diameter")
            number("mean", "Mean coil diameter")
            number("turns", "Active turns")
            if kind == "Compression" then
                number("length", "Free length")
                number("pressed", "Working length", last.kind == kind and last.pressed or 0.7 * last.length, key == "kind")
                list[#list + 1] = {key = "ends", label = "Ends", type = "choice", choices = {"Ground", "Closed", "Open"}, default = last.ends}
            elseif kind == "Extension" then
                local wire, mean, turns = v.wire or last.wire, v.mean or last.mean, v.turns or last.turns
                number("pressed", "Working length over the hooks", last.kind == kind and last.pressed or (turns + 1) * wire + 2 * (mean - wire) + 10, key == "kind")
                number("initial", "Initial tension, N")
            else
                number("force", "Moment, N mm")
                number("leg", "Leg length")
            end
            number("modulus", kind == "Torsion" and "Elastic modulus, N/mm2" or "Shear modulus, N/mm2", kind == "Torsion" and last.elastic or last.shear,
                   key == "kind")
        end
        list[#list + 1] = {key = "view", label = "View", type = "choice", choices = {"Side", "Section", "Simple"}, default = last.view}
        list[#list + 1] = {key = "material", label = "Material", default = last.material}
        number("angle", "Angle")
        list[#list + 1] = {key = "data", label = "Data table", type = "check", default = last.data}
        number("height", "Text height of the table")
        return list
    end
    -- The spring, and what it does in words.
    local function drawing(values)
        local s, r = spring.sketch(values.kind, values)
        return s:drawing("SPRING_" .. values.kind:upper(), {angle = math.rad(values.angle)}), spring.words(values.kind, values, r)
    end
    local v = session.form("Spring", {{key = "kind", label = "Spring", choices = spring.KINDS, default = last.kind}}, fields, drawing)
    if not v then return end
    local kind = v.kind
    local r, why = spring.calculate(kind, v)
    if not r then cad.echo(why) return end
    for key, value in pairs(v) do last[key] = value end
    if kind == "Torsion" or kind == "Disc" then last.elastic = v.modulus else last.shear = v.modulus end
    local d = drawing(v)
    local at = ask.point("Specify the left end of the spring's axis", {preview = d})
    if not at then return end
    cad.place(d, at)
    for line in spring.words(kind, v, r):gmatch("[^\n]+") do cad.echo(line) end
    if v.data then
        local t = grid.draw(DATA, spring.rows(kind, v, r), v.height):drawing("SPRINGDATA")
        local corner = ask.point("Specify the upper left corner of the data table", {preview = t})
        if corner then cad.place(t, corner) end
    end
end

return spring
