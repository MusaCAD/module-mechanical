-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SHAFT: a stepped shaft from left to right, typed as diameter x length for each step, such as
-- "30x40, 40x60k, M30x35". "M" makes a step a thread, with its pitch between the two for a fine one, a
-- "k" after it puts a keyway on it. "30-40x50" is a taper, "H30x20" a hexagon and "S30x20" a square,
-- both across flats. An "r" cuts the groove of a retaining ring at the free end of a step. The ends get
-- a chamfer and the shoulders a fillet. A bore is typed the same way, from the left end, and is shown
-- with hidden lines or with the upper half of the shaft cut.

local items = require "items"
local keyway = require "keyway"
local parts = require "standard_parts"
local sketch = require "sketch"

local shaft = {}

local PITCH = {
    M3 = 0.5, M4 = 0.7, M5 = 0.8, M6 = 1, M8 = 1.25, M10 = 1.5, M12 = 1.75, M14 = 2, M16 = 2, M18 = 2.5, M20 = 2.5,
    M22 = 2.5, M24 = 3, M27 = 3, M30 = 3.5, M33 = 3.5, M36 = 4, M39 = 4, M42 = 4.5, M45 = 4.5, M48 = 5, M52 = 5,
    M56 = 5.5, M60 = 5.5, M64 = 6,
}

--- The steps of a shaft from the text: {d, length, to (the diameter at its right end), thread (the
--- pitch), key, flats (6 or 4)}. nil and why when it is not one.
function shaft.parse(text)
    local steps = {}
    for token in items.plain(text):gmatch("[^,;]+") do
        local t = token:gsub("%s", ""):gsub("[X*]", "x")
        local kind, d, rest, k = t:match("^([MmHhSs]?)([%d%.]+)([%-x][%-x%d%.]+)([KkRr]*)$")
        local to, fine, l
        if rest then
            to, l = rest:match("^%-([%d%.]+)x([%d%.]+)$")
            if not to then fine, l = rest:match("^x([%d%.]+)x([%d%.]+)$") end
            l = l or rest:match("^x([%d%.]+)$")
        end
        kind, d, l, to, fine = (kind or ""):upper(), tonumber(d), tonumber(l), tonumber(to), tonumber(fine)
        if not d or not l or d <= 0 or l <= 0 or (to and (to <= 0 or kind ~= "")) or (fine and kind ~= "M") then
            return nil, "\"" .. token:gsub("^%s+", "") .. "\" is not a step: type its diameter x length, such as 40x60."
        end
        local step = {d = d, to = to or d, length = l, key = k:lower():find("k") ~= nil, ring = k:lower():find("r") ~= nil}
        if kind == "M" then
            step.thread = fine or PITCH["M" .. items.number(d)]
            if not step.thread then return nil, "M" .. items.number(d) .. " is not a metric coarse thread. Type its pitch too, such as M35x1.5x20." end
            if step.thread >= d / 3 then return nil, "The pitch of M" .. items.number(d) .. "x" .. items.number(step.thread) .. " is too large." end
            if step.key then return nil, "A thread cannot have a keyway." end
        elseif kind ~= "" then
            step.flats = kind == "H" and 6 or 4
        end
        if step.key and (step.flats or to) then return nil, "Only a round step can have a keyway." end
        if step.key and not keyway.key(d) then return nil, "ISO 773 has no key for a shaft of " .. items.number(d) .. " mm." end
        if step.ring then
            if step.flats or to or step.thread then return nil, "Only a round step can have a groove for a ring." end
            step.groove = parts.ring_groove(d)
            if not step.groove then return nil, "DIN 471 has no ring for a shaft of " .. items.number(d) .. " mm." end
        end
        -- How far it reaches from the axis: a hexagon is seen across its corners, a square across its flats.
        step.r1 = step.flats == 6 and d / math.sqrt(3) or d / 2
        step.r2 = step.flats == 6 and step.r1 or step.to / 2
        steps[#steps + 1] = step
    end
    if #steps == 0 then return nil, "Type at least one step, such as 40x60." end
    if #steps > 40 then return nil, "A shaft has at most 40 steps." end
    for i, step in ipairs(steps) do
        if step.groove then
            -- The free end: where no larger step follows. The right one, but the left one of the first step.
            local left = not steps[i - 1] or steps[i - 1].r2 < step.r1
            local right = not steps[i + 1] or steps[i + 1].r1 < step.r2
            if not left and not right then return nil, "A ring does not go over the larger steps beside " .. items.number(step.d) .. "." end
            step.groove_left = left and (i == 1 or not right)
            if #steps == 1 then step.groove_left = false end
            if step.length <= 2 * (step.groove.edge + step.groove.width) then
                return nil, "The step of " .. items.number(step.d) .. " is too short for its ring groove."
            end
        end
    end
    return steps
end

-- The bore as {d, length, r1, r2} from the left end; nil and why when it does not fit in the shaft.
local function bore_of(text, steps)
    if items.plain(text) == "" then return {} end
    local bore, why = shaft.parse(text)
    if not bore then return nil, why end
    local total, x = 0, 0
    for _, st in ipairs(steps) do total = total + st.length end
    for i, b in ipairs(bore) do
        if b.flats or b.key or b.ring then return nil, "A bore is round: type its steps such as 20x30, M16x25 or 30-20x15." end
        local from, to, at = x, x + b.length, 0
        if to > total + 1e-9 then return nil, "The bore is longer than the shaft." end
        for _, st in ipairs(steps) do -- the shaft must be thicker where it is bored
            local a, z = math.max(at, from), math.min(at + st.length, to)
            if z > a + 1e-9 then
                for _, p in ipairs({a, z}) do
                    local inside = b.r1 + (b.r2 - b.r1) * (p - from) / b.length
                    local solid = st.flats and st.d / 2 or st.r1 + (st.r2 - st.r1) * (p - at) / st.length
                    if st.groove then solid = st.groove.d / 2 end
                    if inside >= solid - 1e-9 then return nil, "The bore of " .. items.number(b.d) .. " leaves no wall in the shaft." end
                end
            end
            at = at + st.length
        end
        x = to
    end
    return bore, nil, math.abs(x - total) < 1e-9
end

--- The shaft as a sketch, its axis on y = 0 from x = 0 to its length.
function shaft.sketch(v)
    local steps, why = shaft.parse(v.steps)
    if not steps then error(why, 0) end
    local bore, short, through = bore_of(v.bore, steps)
    if not bore then error(short, 0) end
    local cut = v.view == "Section" -- the upper half
    if cut then
        for _, st in ipairs(steps) do if st.key then error("Draw a keyway in the side view: the section would cut it.", 0) end end
    end
    local c, rf = v.chamfer or 0, v.fillet or 0
    local wall = {} -- the outline above the cut, for its hatch
    local s = sketch.new()
    local top = sketch.new() -- the upper outline, drawn again below the axis
    local x = 0
    local n = #steps
    for i, st in ipairs(steps) do
        local r1, r2 = st.r1, st.r2
        local round = not st.flats and r1 == r2
        local x1, x2 = x, x + st.length
        local left = i > 1 and steps[i - 1].r2 or nil
        local right = i < n and steps[i + 1].r1 or nil
        local function radius(at) return r1 + (r2 - r1) * (at - x1) / st.length end
        -- Where the straight part of this step's outline starts and ends.
        local a, b = x1, x2
        if not left and c > 0 then a = x1 + c end
        if not right and c > 0 then b = x2 - c end
        -- A fillet where this step is the smaller one at a shoulder.
        local f_left = round and left and left > r1 and math.min(rf, left - r1, st.length / 2) or 0
        local f_right = round and right and right > r2 and math.min(rf, right - r2, st.length / 2) or 0
        a, b = a + f_left, b - f_right
        local g = st.groove
        if g then
            local g1 = st.groove_left and x1 + g.edge or x2 - g.edge - g.width
            local g2, rg = g1 + g.width, g.d / 2
            top:line(a, r1, g1, r1):line(g1, r1, g1, rg):line(g1, rg, g2, rg):line(g2, rg, g2, r1):line(g2, r1, b, r1)
            for _, e in ipairs({g1, g2}) do s:line(e, -r1, e, cut and 0 or r1) end
            st.g1, st.g2 = g1, g2
        elseif b > a then top:line(a, radius(a), b, radius(b)) end
        do -- the same outline as points
            local function put(px, py) wall[#wall + 1] = {px, py} end
            if left then
                if f_left > 0 then
                    for k = 0, 6 do
                        local t = math.pi + k / 6 * math.pi / 2
                        put(x1 + f_left + f_left * math.cos(t), r1 + f_left + f_left * math.sin(t))
                    end
                else put(x1, r1) end
            else
                put(x1, r1 - c)
                put(a, radius(a))
            end
            if g then put(st.g1, r1) put(st.g1, g.d / 2) put(st.g2, g.d / 2) put(st.g2, r1) end
            if right then
                if f_right > 0 then
                    for k = 0, 6 do
                        local t = 1.5 * math.pi + k / 6 * math.pi / 2
                        put(x2 - f_right + f_right * math.cos(t), r2 + f_right + f_right * math.sin(t))
                    end
                else put(x2, r2) end
            else
                put(b, radius(b))
                put(x2, r2 - c)
            end
        end
        if f_left > 0 then top:arc(x1 + f_left, r1 + f_left, f_left, math.pi, 1.5 * math.pi) end
        if f_right > 0 then top:arc(x2 - f_right, r2 + f_right, f_right, 1.5 * math.pi, 2 * math.pi) end
        -- The ends.
        if not left then
            top:line(x1, r1 - c, a, radius(a))
            s:line(x1, -(r1 - c), x1, r1 - c)
            if c > 0 then s:line(a, -radius(a), a, cut and 0 or radius(a)) end
        end
        if not right then
            top:line(b, radius(b), x2, r2 - c)
            s:line(x2, -(r2 - c), x2, r2 - c)
            if c > 0 then s:line(b, -radius(b), b, cut and 0 or radius(b)) end
        end
        -- The shoulder to the next step: the edge of the larger one, across all of it.
        if right and (right ~= r2 or r1 ~= r2 or steps[i + 1].r1 ~= steps[i + 1].r2 or st.flats ~= steps[i + 1].flats or st.thread ~= steps[i + 1].thread) then
            local big = math.max(r2, right)
            s:line(x2, -big, x2, cut and 0 or big)
            if cut and math.abs(right - r2) > 1e-9 then -- the outline between the two, above the fillet
                local small = math.min(r2, right)
                local rounded = f_right > 0 and f_right or not steps[i + 1].flats and steps[i + 1].r1 == steps[i + 1].r2 and right < r2 and
                                    math.min(rf, r2 - right, steps[i + 1].length / 2) or 0
                s:line(x2, small + rounded, x2, big)
            end
        end
        if st.flats == 6 then
            for _, side in ipairs(cut and {-1} or {1, -1}) do s:line(x1, side * r1 / 2, x2, side * r1 / 2) end
        elseif st.flats == 4 then -- two thin diagonals say that the face is flat
            if not cut then -- the cut goes through the flat
                s:line(x1, -r1, x2, r1, "thin")
                s:line(x1, r1, x2, -r1, "thin")
            end
        end
        local r = r1
        if st.thread then
            local minor = st.d - 1.22687 * st.thread
            local from = left and x1 + st.thread or x1 + c
            local to = right and x2 - st.thread or x2 - c
            s:line(from, minor / 2, to, minor / 2, "thin")
            s:line(from, -minor / 2, to, -minor / 2, "thin")
            -- Where the thread ends, beside a shoulder.
            local function finish(at)
                s:line(at, -r, at, cut and 0 or r)
                if cut then s:line(at, minor / 2, at, r) end
            end
            if left then finish(from) end
            if right then finish(to) end
        end
        if st.key then
            local k = keyway.key(st.d)
            local l = math.max(k.b * 1.5, math.floor(st.length * 0.7 / 2 + 0.5) * 2)
            local mid, half = (x1 + x2) / 2, k.b / 2
            local straight = l / 2 - half
            s:poly({{mid - straight, half}, {mid + straight, half}, {mid + straight, -half}, {mid - straight, -half}},
                   {closed = true, bulges = {0, -1, 0, -1}})
        end
        x = x2
    end
    top:mirror_down()
    s:add(top)
    -- The bore: hidden from the side, and open in the cut half.
    local length, at, deepest = x, 0, 0
    local inner = {}
    for i, b in ipairs(bore) do
        local to = at + b.length
        local r1, r2 = b.r1, b.r2
        if b.thread then r1 = (b.d - 1.08253 * b.thread) / 2 r2 = r1 end
        for _, side in ipairs(cut and {1} or {1, -1}) do -- the cut half shows it, so the other one does not
            s:line(at, side * r1, to, side * r2, cut and "" or "hidden")
            if b.thread then s:line(at, side * b.d / 2, to, side * b.d / 2, cut and "thin" or "hidden") end
        end
        local next = bore[i + 1]
        local after = next and (next.thread and (next.d - 1.08253 * next.thread) / 2 or next.r1) or 0
        if next or not through then
            local far = math.max(r2, after)
            s:line(to, cut and 0 or -far, to, far, cut and "" or "hidden")
        end
        inner[#inner + 1] = {at, r1}
        inner[#inner + 1] = {to, r2}
        at, deepest = to, to
    end
    if cut then
        local loop = {}
        for _, p in ipairs(wall) do
            local z = loop[#loop]
            if not z or math.abs(z[1] - p[1]) + math.abs(z[2] - p[2]) > 1e-9 then loop[#loop + 1] = p end
        end
        if not through then
            loop[#loop + 1] = {length, 0}
            loop[#loop + 1] = {deepest, 0}
        end
        for i = #inner, 1, -1 do loop[#loop + 1] = inner[i] end
        s:hatch({loop}, math.max(0.1, length / 60), 0)
    end
    s:line(-3, 0, x + 3, 0, "center")
    s:hidden("NAME", v.name or "Shaft")
    s:hidden("MATERIAL", v.material or "")
    s:hidden("STEPS", items.plain(v.steps))
    if #bore > 0 then s:hidden("BORE", items.plain(v.bore)) end
    return s, x
end

local last = {steps = "30x40, 40x60k, 50x10, 40x30, M30x35", chamfer = 1, fillet = 1, name = "Shaft", material = "Steel C45", bore = "", view = "Side", angle = 0}

local function words(steps, length) return steps .. (steps == 1 and " step, " or " steps, ") .. items.number(length) .. " mm long." end

function shaft.command()
    local v = ask.form("Shaft", {
        {key = "steps", label = "Steps, diameter x length", default = last.steps},
        {key = "chamfer", label = "Chamfer at the ends", type = "number", default = last.chamfer},
        {key = "fillet", label = "Fillet at the shoulders", type = "number", default = last.fillet},
        {key = "bore", label = "Bore from the left, empty for none", default = last.bore},
        {key = "view", label = "View", type = "choice", choices = {"Side", "Section"}, default = last.view},
        {key = "name", label = "Name", default = last.name},
        {key = "material", label = "Material", default = last.material},
        {key = "angle", label = "Angle", type = "number", default = last.angle},
    }, function(values)
        local s, length = shaft.sketch(values)
        return s:drawing("SHAFT", {angle = math.rad(values.angle)}), words(#shaft.parse(values.steps), length)
    end)
    if not v then return end
    local steps, why = shaft.parse(v.steps)
    if not steps then cad.echo(why) return end
    local fits
    fits, why = pcall(shaft.sketch, v)
    if not fits then cad.echo(why) return end
    if v.chamfer >= steps[1].length or v.chamfer >= steps[#steps].length then cad.echo("The chamfer is longer than the end step.") return end
    if v.chamfer < 0 or v.fillet < 0 then cad.echo("The chamfer and the fillet cannot be less than 0.") return end
    if v.chamfer >= math.min(steps[1].d, steps[#steps].to) / 2 then cad.echo("The chamfer is as large as the end.") return end
    last = v
    local s, length = shaft.sketch(v)
    local d = s:drawing("SHAFT", {angle = math.rad(v.angle)})
    local at = ask.point("Specify the left end of the axis", {preview = d})
    if not at then return end
    cad.place(d, at)
    cad.echo(words(#steps, length))
end

return shaft
