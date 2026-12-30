-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- BELTDRIVE: a chain or a belt round two wheels and any idlers, with its length. The number of links or
-- the length can be given too, and then the distance between the wheels follows from it.

local items = require "items"
local pulley = require "pulley"
local session = require "session"
local sketch = require "sketch"
local sprocket = require "sprocket"
local n = items.number

local drive = {KINDS = {"Chain", "VBelt", "FlatBelt"}}
local TURN = 2 * math.pi

-- The height of a V-belt.
local HEIGHT = {Z = 6, A = 8, B = 11, C = 14, D = 19, E = 23}

local function short(x, digits) return n(tonumber(string.format("%." .. (digits or 2) .. "f", x))) end

-- The idlers from their text, "17@200:-60, 21@300:80": size, and place from the first wheel.
local function idlers(text)
    local out = {}
    for token in items.plain(text):gmatch("[^,;]+") do
        local size, x, y = token:gsub("%s", ""):match("^([%d.]+)@(%-?[%d.]+):(%-?[%d.]+)$")
        size, x, y = tonumber(size), tonumber(x), tonumber(y)
        if not (size and x and y and size > 0) then
            return nil, "\"" .. items.plain(token) .. "\" is not an idler: type its size and its place from the first wheel, such as 17@200:-60."
        end
        out[#out + 1] = {size = size, x = x, y = y}
    end
    return out
end

-- The radius of a wheel at the pitch line and what lies on it for each radian; nil and why.
local function measure(kind, v, size)
    if kind == "Chain" then
        local g, why = sprocket.sizes(v.chain, size, v.strands)
        if not g then return nil, why end
        return {r = g.d / 2, per = size * g.p / TURN, outline = g.da / 2}
    end
    if kind == "VBelt" then
        local g, why = pulley.sizes(v.belt, size, 1)
        if not g then return nil, why end
        return {r = size / 2, per = size / 2, outline = g.outside / 2}
    end
    if not (size > v.thickness) then return nil, "A wheel must be larger than the belt is thick." end
    return {r = size / 2, per = size / 2, outline = (size - v.thickness) / 2}
end

-- The straight run from one wheel to the next: its direction, length and ends. The belt goes round
-- counter-clockwise, with an inside wheel on its left.
local function run(a, b, grow)
    grow = grow or 0
    local ra, rb = a.side * a.r + grow, b.side * b.r + grow
    local dx, dy = b.x - a.x, b.y - a.y
    local far = math.sqrt(dx * dx + dy * dy)
    if far <= math.abs(ra - rb) then return end
    local angle = math.atan(dy, dx) + math.asin((ra - rb) / far)
    local nx, ny = math.sin(angle), -math.cos(angle)
    return {angle = angle, length = math.sqrt(far * far - (ra - rb) ^ 2),
            x1 = a.x + ra * nx, y1 = a.y + ra * ny, x2 = b.x + rb * nx, y2 = b.y + rb * ny}
end

-- All of it for one distance between the wheels: the wheels in order, the runs and the length.
local function loop(first, second, others, a)
    first.x, first.y, first.side, second.x, second.y, second.side = 0, 0, 1, a, 0, 1
    local below, above = {}, {}
    for _, w in ipairs(others) do
        local from, to = first, second
        if w.y > 0 then from, to = second, first end
        local r = run(from, to)
        if not r then return nil, "The wheels lie inside each other." end
        -- Outside the straight run it presses inwards, and inside it outwards.
        local off = (w.x - r.x1) * math.sin(r.angle) - (w.y - r.y1) * math.cos(r.angle)
        w.side, w.flipped = off > 0 and -1 or 1, false
        if math.abs(off) >= w.r then return nil, "The idler at " .. n(w.x) .. ":" .. n(w.y) .. " does not touch it." end
        table.insert(w.y > 0 and above or below, w)
    end
    table.sort(below, function(p, q) return p.x < q.x end)
    table.sort(above, function(p, q) return p.x > q.x end)
    local order = {first}
    for _, w in ipairs(below) do order[#order + 1] = w end
    order[#order + 1] = second
    for _, w in ipairs(above) do order[#order + 1] = w end
    for i = 1, #order do
        for k = i + 1, #order do
            local p, q = order[i], order[k]
            if (p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 <= (p.r + q.r) ^ 2 then return nil, "The wheels are too close together." end
        end
    end
    -- Two idlers close together change the run between them. The side of one is then taken from its real
    -- neighbours: where it does not touch, the way round would be a whole turn too long.
    for _ = 0, #others do
        local out, turned, loose = {order = order, runs = {}, length = 0}, 0, nil
        for i, w in ipairs(order) do
            local r = run(w, order[i % #order + 1])
            out.runs[i] = r
            out.length = out.length + r.length
        end
        for i, w in ipairs(order) do
            local before = out.runs[(i - 2) % #order + 1]
            w.wrap = ((out.runs[i].angle - before.angle) * w.side) % TURN
            if w.wrap > TURN - 1e-9 then w.wrap = 0 end
            turned = turned + w.side * w.wrap
            out.length = out.length + w.wrap * w.per
            if w ~= first and w ~= second and (not loose or w.wrap > loose.wrap) then loose = w end
        end
        if math.abs(turned - TURN) < 1e-6 then return out end
        if not loose then return nil, "The wheels are too close together." end
        if loose.flipped then return nil, "The idler at " .. n(loose.x) .. ":" .. n(loose.y) .. " does not touch it." end
        loose.side, loose.flipped = -loose.side, true
    end
    return nil, "The idlers do not touch it."
end

--- The drive with these values: the loop, its length, links and distance `a`; nil and why.
function drive.calculate(kind, v)
    local first, why = measure(kind, v, v.first)
    if not first then return nil, why end
    local second
    second, why = measure(kind, v, v.second)
    if not second then return nil, why end
    local others
    others, why = idlers(v.idlers)
    if not others then return nil, why end
    for i, o in ipairs(others) do
        local m
        m, why = measure(kind, v, o.size)
        if not m then return nil, why end
        m.x, m.y = o.x, o.y
        others[i] = m
    end
    local pitch = kind == "Chain" and sprocket.sizes(v.chain, v.first, v.strands).p or 1
    local function fitted(wanted) -- the distance for this length: it grows with the distance
        local low = first.r + second.r
        local high = math.max(low, wanted / 2)
        local shortest = loop(first, second, {}, low * (1 + 1e-9))
        if #others == 0 and shortest.length >= wanted then return nil, "It is too short to go round these wheels." end
        local good
        for _ = 1, 80 do
            local middle = (low + high) / 2
            local l = loop(first, second, others, middle)
            if l then good = l end
            -- Where an idler does not touch, the length without it says which way to go.
            l = l or loop(first, second, {}, middle)
            if not l or l.length < wanted then low = middle else high = middle end
        end
        if good then good = loop(first, second, others, high) end
        if not good or math.abs(good.length - wanted) > 1e-6 * wanted then
            return nil, "This length does not fit round these wheels."
        end
        return high
    end
    local r = {kind = kind, pitch = pitch}
    local a = v.distance
    if v.length < 0 then return nil, "The length cannot be less than 0." end
    if v.length > 0 then
        if kind == "Chain" and v.length ~= math.floor(v.length) then return nil, "The number of links is a whole number." end
        a, why = fitted(v.length * pitch)
        if not a then return nil, why end
    elseif not (a > 0) then
        return nil, "The distance must be more than 0."
    end
    local l
    l, why = loop(first, second, others, a)
    if not l then return nil, why end
    r.loop, r.a, r.length, r.links = l, a, l.length, l.length / pitch
    r.wraps = {first.wrap, second.wrap}
    if kind == "Chain" then
        if v.length > 0 then
            r.count = v.length
        else -- the next even number of links, for one that closes without a cranked link
            r.count = 2 * math.ceil(r.links / 2 - 1e-6)
            r.fits = fitted(r.count * pitch)
            l = loop(first, second, others, a) -- the wheels were moved to try it
            r.loop = l
        end
    end
    r.ratio = kind == "Chain" and v.second / v.first or second.r / first.r
    if v.speed > 0 then
        r.second = v.speed / r.ratio
        r.belt = first.per * TURN * v.speed / 60000
    end
    return r
end

--- What it comes to, a line for each.
function drive.words(kind, v, r)
    local lines = {}
    local function say(text) lines[#lines + 1] = text end
    if kind == "Chain" then
        if v.length > 0 then
            say(n(r.count) .. " links, " .. short(r.length) .. " mm: the wheels are " .. short(r.a) .. " mm apart.")
            if r.count % 2 == 1 then say("An odd number of links needs a cranked link.") end
        else
            say(short(r.links) .. " links at " .. n(r.a) .. " mm.")
            if r.fits then say(n(r.count) .. " links fit at " .. short(r.fits) .. " mm.") end
        end
    else
        say("Length at the pitch line " .. short(r.length, 1) .. " mm, the wheels " .. short(r.a) .. " mm apart.")
    end
    say("Angles of contact " .. short(math.deg(r.wraps[1]), 1) .. "° and " .. short(math.deg(r.wraps[2]), 1) .. "°.")
    if math.min(r.wraps[1], r.wraps[2]) < math.rad(120) - 1e-9 then say("Less than 120° is little: move the wheels apart or add an idler.") end
    say("Ratio " .. short(r.ratio, 3) .. "." .. (r.second and " The second wheel turns at " .. short(r.second, 1) .. " 1/min, the " ..
            (kind == "Chain" and "chain" or "belt") .. " runs at " .. short(r.belt) .. " m/s." or ""))
    return table.concat(lines, "\n")
end

-- The closed line that runs beside the pitch line, `grow` further out.
local function beside(l, grow)
    local points, bulges = {}, {}
    for i, w in ipairs(l.order) do
        local r = run(w, l.order[i % #l.order + 1], grow)
        if w.side * w.r + grow == 0 or not r then return end
        points[#points + 1], bulges[#bulges + 1] = {r.x1, r.y1}, 0
        local next = l.order[i % #l.order + 1]
        points[#points + 1], bulges[#bulges + 1] = {r.x2, r.y2}, next.side * math.tan(next.wrap / 4)
    end
    return points, bulges
end

--- The drive as a sketch with the first wheel at 0, 0. Gives the result too.
function drive.sketch(kind, v)
    local r, why = drive.calculate(kind, v)
    if not r then error(why, 0) end
    local s = sketch.new()
    local out, inside, name, standard, code
    if kind == "Chain" then
        local g = sprocket.sizes(v.chain, v.first, v.strands)
        out, inside = g.plate / 2, g.plate / 2
        code = v.chain .. "-" .. n(v.strands)
        name, standard = "Roller chain " .. code .. " x " .. n(r.count), "ISO 606 - " .. code .. " x " .. n(r.count)
    elseif kind == "VBelt" then
        out = pulley.sizes(v.belt, v.first, 1).above
        inside = HEIGHT[v.belt] - out
        code = v.belt
        name, standard = "V-belt " .. v.belt .. " " .. short(r.length, 0), "ISO 4184 - " .. v.belt .. " " .. short(r.length, 0)
    else
        out, inside, code = v.thickness / 2, v.thickness / 2, "FLAT"
        name, standard = "Flat belt " .. n(v.thickness) .. " x " .. short(r.length, 0), ""
    end
    for _, grow in ipairs({out, -inside}) do
        local points, bulges = beside(r.loop, grow)
        if points then s:poly(points, {closed = true, bulges = bulges}) end
    end
    for i, w in ipairs(r.loop.order) do -- the pitch line
        local from, to = r.loop.runs[(i - 2) % #r.loop.order + 1], r.loop.runs[i]
        s:line(to.x1, to.y1, to.x2, to.y2, "center")
        if w.wrap > 1e-6 then
            local a, b = from.angle - w.side * math.pi / 2, to.angle - w.side * math.pi / 2
            if w.side < 0 then a, b = b, a end
            s:arc(w.x, w.y, w.r, a, b, "center")
        end
        if v.wheels then
            s:circle(w.x, w.y, w.outline, "thin")
            local over = w.outline + 0.03 * w.outline + 2
            s:line(w.x - over, w.y, w.x + over, w.y, "center")
            s:line(w.x, w.y - over, w.x, w.y + over, "center")
        end
    end
    s:hidden("NAME", name)
    s:hidden("STANDARD", standard)
    s:hidden("MATERIAL", "")
    s:hidden("LENGTH", short(r.count and r.count * r.pitch or r.length, 1))
    s:hidden("CENTRES", short(r.a))
    return s, r, (kind == "Chain" and "CHAIN_" or "BELT_") .. code
end

local last = {kind = "Chain", chain = "08B", strands = 1, belt = "A", thickness = 3, distance = 400, length = 0, idlers = "", speed = 0,
              wheels = true, angle = 0, sizes = {Chain = {19, 57}, VBelt = {125, 250}, FlatBelt = {100, 200}}}

function drive.command()
    local function fields(v, key)
        local kind, list = v.kind, {}
        local fresh = key == "kind"
        local function number(name, label, default) list[#list + 1] = {key = name, label = label, type = "number", default = default} return list[#list] end
        local teeth = kind == "Chain"
        if teeth then
            list[1] = {key = "chain", label = "Chain of ISO 606", type = "choice", choices = sprocket.CHAINS, default = last.chain}
            number("strands", "Strands", last.strands)
        elseif kind == "VBelt" then
            list[1] = {key = "belt", label = "Belt section", type = "choice", choices = pulley.BELTS, default = last.belt}
        else
            number("thickness", "Belt thickness", last.thickness)
        end
        number("first", teeth and "Teeth of the first wheel" or "Pitch diameter, first", last.sizes[kind][1]).fresh = fresh
        number("second", teeth and "Teeth of the second wheel" or "Pitch diameter, second", last.sizes[kind][2]).fresh = fresh
        number("distance", "Distance between the wheels", last.distance)
        number("length", teeth and "Links, 0 to work out" or "Belt length, 0 to work out", last.kind == kind and last.length or 0).fresh = fresh
        list[#list + 1] = {key = "idlers", label = "Idlers, size@x:y", default = last.kind == kind and last.idlers or "", fresh = fresh}
        number("speed", "Turns a minute, 0 for none", last.speed)
        list[#list + 1] = {key = "wheels", label = "Outline of the wheels", type = "check", default = last.wheels}
        number("angle", "Angle", last.angle)
        return list
    end
    local function drawing(values)
        local s, r, prefix = drive.sketch(values.kind, values)
        return s:drawing(prefix, {angle = math.rad(values.angle)}), drive.words(values.kind, values, r)
    end
    local v = session.form("Chain and Belt Drive", {{key = "kind", label = "Drive", choices = drive.KINDS, default = last.kind}}, fields, drawing)
    if not v then return end
    local ok, d, words = pcall(drawing, v)
    if not ok then cad.echo(d) return end
    last.sizes[v.kind] = {v.first, v.second}
    for key, value in pairs(v) do if last[key] ~= nil then last[key] = value end end
    local at = ask.point("Specify the middle of the first wheel", {preview = d})
    if not at then return end
    cad.place(d, at)
    for line in words:gmatch("[^\n]+") do cad.echo((line:gsub("°", " degrees"))) end
end

return drive
