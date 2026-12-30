-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SHAFT: a stepped shaft from left to right, typed as diameter x length for each step, such as
-- "30x40, 40x60k, M30x35". "M" makes a step a thread, with its pitch between the two for a fine one, a
-- "k" after it puts a keyway on it. "30-40x50" is a taper, "H30x20" a hexagon and "S30x20" a square,
-- both across flats. The ends get a chamfer and the shoulders a fillet.

local items = require "items"
local keyway = require "keyway"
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
        local kind, d, rest, k = t:match("^([MmHhSs]?)([%d%.]+)([%-x][%-x%d%.]+)([Kk]?)$")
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
        local step = {d = d, to = to or d, length = l, key = k ~= ""}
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
        -- How far it reaches from the axis: a hexagon is seen across its corners, a square across its flats.
        step.r1 = step.flats == 6 and d / math.sqrt(3) or d / 2
        step.r2 = step.flats == 6 and step.r1 or step.to / 2
        steps[#steps + 1] = step
    end
    if #steps == 0 then return nil, "Type at least one step, such as 40x60." end
    if #steps > 40 then return nil, "A shaft has at most 40 steps." end
    return steps
end

--- The shaft as a sketch, its axis on y = 0 from x = 0 to its length.
function shaft.sketch(v)
    local steps, why = shaft.parse(v.steps)
    if not steps then error(why, 0) end
    local c, rf = v.chamfer or 0, v.fillet or 0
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
        if b > a then top:line(a, radius(a), b, radius(b)) end
        if f_left > 0 then top:arc(x1 + f_left, r1 + f_left, f_left, math.pi, 1.5 * math.pi) end
        if f_right > 0 then top:arc(x2 - f_right, r2 + f_right, f_right, 1.5 * math.pi, 2 * math.pi) end
        -- The ends.
        if not left then
            top:line(x1, r1 - c, a, radius(a))
            s:line(x1, -(r1 - c), x1, r1 - c)
            if c > 0 then s:line(a, -radius(a), a, radius(a)) end
        end
        if not right then
            top:line(b, radius(b), x2, r2 - c)
            s:line(x2, -(r2 - c), x2, r2 - c)
            if c > 0 then s:line(b, -radius(b), b, radius(b)) end
        end
        -- The shoulder to the next step: the edge of the larger one, across all of it.
        if right and (right ~= r2 or r1 ~= r2 or steps[i + 1].r1 ~= steps[i + 1].r2 or st.flats ~= steps[i + 1].flats or st.thread ~= steps[i + 1].thread) then
            local big = math.max(r2, right)
            s:line(x2, -big, x2, big)
        end
        if st.flats == 6 then
            for _, side in ipairs({1, -1}) do s:line(x1, side * r1 / 2, x2, side * r1 / 2) end
        elseif st.flats == 4 then -- two thin diagonals say that the face is flat
            s:line(x1, -r1, x2, r1, "thin")
            s:line(x1, r1, x2, -r1, "thin")
        end
        local r = r1
        if st.thread then
            local minor = st.d - 1.22687 * st.thread
            local from = left and x1 + st.thread or x1 + c
            local to = right and x2 - st.thread or x2 - c
            s:line(from, minor / 2, to, minor / 2, "thin")
            s:line(from, -minor / 2, to, -minor / 2, "thin")
            -- Where the thread ends, beside a shoulder.
            if left then s:line(from, -r, from, r) end
            if right then s:line(to, -r, to, r) end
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
    s:line(-3, 0, x + 3, 0, "center")
    s:hidden("NAME", v.name or "Shaft")
    s:hidden("MATERIAL", v.material or "")
    s:hidden("STEPS", items.plain(v.steps))
    return s, x
end

local last = {steps = "30x40, 40x60k, 50x10, 40x30, M30x35", chamfer = 1, fillet = 1, name = "Shaft", material = "Steel C45", angle = 0}

local function words(steps, length) return steps .. (steps == 1 and " step, " or " steps, ") .. items.number(length) .. " mm long." end

function shaft.command()
    local v = ask.form("Shaft", {
        {key = "steps", label = "Steps, diameter x length", default = last.steps},
        {key = "chamfer", label = "Chamfer at the ends", type = "number", default = last.chamfer},
        {key = "fillet", label = "Fillet at the shoulders", type = "number", default = last.fillet},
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
