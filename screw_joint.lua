-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SCREWJOINT: a whole screw connection in section: two plates with their holes, the bolt or screw,
-- washers and nut. The length of the screw comes from the plates. The parts are those of
-- STANDARDPART, so BALLOON and PARTSLIST know them.

local holes = require "holes"
local items = require "items"
local session = require "session"
local parts = require "standard_parts"
local sketch = require "sketch"
local n = items.number

local KINDS = {"Bolt", "Screw", "Socket", "Sunk", "Countersunk"}
local WHAT = {Bolt = "HexBolt", Screw = "HexScrew", Socket = "SocketScrew", Sunk = "SocketScrew", Countersunk = "CountersunkScrew"}
local last = {kind = "Bolt", size = "M10", first = 15, second = 15, washers = true, blind = true, material = "Steel 8.8", angle = -90}

-- The sizes a kind can be made in: the ones that every part and hole of it has.
local function sizes_of(kind)
    local list = {}
    local holed = {}
    for _, size in ipairs(holes.sizes(kind == "Sunk" and "Counterbore" or "Clearance")) do holed[size] = true end
    for _, size in ipairs(parts.sizes(WHAT[kind])) do
        if holed[size] and not parts.check("Washer", size) then list[#list + 1] = size end
    end
    return list
end

-- The joint along x: the first plate begins at x = 0. Gives the drawing and what was chosen.
local function joint(kind, v)
    if not (v.first > 0 and v.second > 0) then error("A plate must be thicker than 0.", 0) end
    local size, d = v.size, tonumber(v.size:match("%d+"))
    local part = WHAT[kind]
    local clear = holes.defaults("Clearance", size).diameter / 2
    local tapped = holes.defaults("Tapped", size)
    local pitch = d - tapped.diameter
    local both = v.first + v.second
    local washer = v.washers and kind ~= "Countersunk" and kind ~= "Sunk" and parts.thickness("Washer", size) or 0
    local s = sketch.new() -- the holes
    local top, start = 0, -washer -- where the clearance hole begins, and the screw's bearing face
    if kind == "Sunk" then
        local bore = holes.defaults("Counterbore", size)
        top, start = bore.head_depth, bore.head_depth
        if top >= v.first then error("The first plate is thinner than the counterbore.", 0) end
        for _, y in ipairs({1, -1}) do
            s:line(0, y * bore.head / 2, top, y * bore.head / 2)
            s:line(top, y * bore.head / 2, top, y * clear)
        end
    elseif kind == "Countersunk" then
        local sink = holes.defaults("Countersink", size)
        top, start = sink.head / 2 - clear, 0
        if top >= v.first then error("The first plate is thinner than the countersink.", 0) end
        for _, y in ipairs({1, -1}) do s:line(0, y * sink.head / 2, top, y * clear) end
    end
    local need, nut = nil, nil
    if kind == "Bolt" then
        nut = parts.thickness("HexNut", size)
        need = both + 2 * washer + nut + 2 * pitch -- two threads stand out of the nut
    else
        need = v.first - start + 1.25 * d -- so far into the second plate, enough in steel
    end
    local length, longest = parts.next_length(part, size, need)
    if not length then
        error(size .. " screws of this kind are at most " .. n(longest) .. " mm long; these plates need " .. n(math.ceil(need)) .. ".", 0)
    end
    local tip = start + length
    if kind == "Bolt" then
        for _, y in ipairs({1, -1}) do s:line(0, y * clear, both, y * clear) end
    else
        for _, y in ipairs({1, -1}) do
            s:line(top, y * clear, v.first, y * clear)
            s:line(v.first, y * clear, v.first, y * d / 2)
        end
        -- The thread goes on past the screw, and the drill past the thread.
        local thread, drill = tip + 2 * pitch, tip + 5 * pitch
        local through = not v.blind or drill + d / 3 > both
        if through then thread, drill = both, both end
        if tip > both - 1e-9 and through then
            -- the screw comes out on the far side
        else
            for _, y in ipairs({1, -1}) do
                s:line(tip - pitch, y * d / 2, thread, y * d / 2, "thin")
                s:line(tip, y * tapped.diameter / 2, drill, y * tapped.diameter / 2)
            end
            if not through then
                s:line(thread, -d / 2, thread, d / 2)
                s:line(drill, -tapped.diameter / 2, drill, tapped.diameter / 2, "thin")
                local point = drill + tapped.diameter / 2 * math.tan(math.rad(31))
                for _, y in ipairs({1, -1}) do s:line(drill, y * tapped.diameter / 2, point, 0) end
            end
        end
        if tip > both and v.blind then s.note = "The screw comes through the second plate." end
    end
    s:hidden("SIZE", size)
    s:hidden("CLAMPED", n(v.first))
    -- The parts, each at its place along the axis.
    local turn = math.rad(v.angle)
    local out = cad.drawing()
    local function put(what, long, x, material, covered)
        parts.sketch(what, size, long, "Side", material, covered):place(out, parts.prefix(what, size, long, "Side"), x * math.cos(turn), x * math.sin(turn),
                                                               {angle = turn})
    end
    s:place(out, "SCREWJOINT", 0, 0, {angle = turn})
    if washer > 0 then
        put("Washer", nil, -washer, "Steel 200 HV")
        if kind == "Bolt" then put("Washer", nil, both, "Steel 200 HV") end
    end
    put(part, length, start, v.material, nut and {both + washer - start, both + washer - start + nut})
    if nut then put("HexNut", nil, both + washer, "Steel 8") end
    return out, length, tip, both, s.note
end

return function()
    local function fields(v)
        local kind = v.kind
        local list = {
            {key = "size", label = "Thread", type = "choice", choices = sizes_of(kind), default = "M10"},
            {key = "first", label = "Thickness of the first plate", type = "number", default = last.first},
            {key = "second", label = "Thickness of the second plate", type = "number", default = last.second},
        }
        for _, known in ipairs(list[1].choices) do if known == last.size then list[1].default = known end end
        if kind ~= "Sunk" and kind ~= "Countersunk" then list[#list + 1] = {key = "washers", label = "Washers", type = "check", default = last.washers} end
        if kind ~= "Bolt" then list[#list + 1] = {key = "blind", label = "Tapped hole ends in the plate", type = "check", default = last.blind} end
        list[#list + 1] = {key = "material", label = "Material of the screw", default = last.material}
        list[#list + 1] = {key = "angle", label = "Angle, -90 for a screw from above", type = "number", default = last.angle}
        return list
    end
    local function words(v, length, tip, both, note)
        return parts.name(WHAT[v.kind], v.size, length) .. (v.kind == "Bolt" and ", " .. n(tip - both) .. " mm out of the second plate."
                                                               or ", " .. n(tip - v.first) .. " mm into the second plate.") .. (note and "\n" .. note or "")
    end
    local v = session.form("Screw Joint", {{key = "kind", label = "Joint", choices = KINDS, default = last.kind}}, fields, function(values)
        local d, length, tip, both, note = joint(values.kind, values)
        return d, words(values, length, tip, both, note)
    end)
    if not v then return end
    local ok, d, length, tip, both, note = pcall(joint, v.kind, v)
    if not ok then cad.echo(d) return end
    for key, value in pairs(v) do last[key] = value end
    local at = ask.point("Specify the axis at the face of the first plate", {preview = d})
    if not at then return end
    cad.place(d, at)
    for line in words(v, length, tip, both, note):gmatch("[^\n]+") do cad.echo(line) end
end
