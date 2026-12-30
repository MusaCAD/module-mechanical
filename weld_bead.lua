-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- WELDBEAD: the weld itself as it is seen: its ripples along a joint, whole or in lengths, or its
-- end as a filled triangle in a corner. WELDSYMBOL says what the weld is.

local items = require "items"
local pick = require "pick"
local sketch = require "sketch"

local last = {width = 5, pitch = 2.5, length = 0, gap = 0, side = "Middle", size = 5, face = "Flat"}

-- The ripples from 0, 0 to `length` along x.
local function bead(v, length)
    if not (v.width > 0 and v.pitch > 0) then error("The width and the pitch must be more than 0.", 0) end
    if length / v.pitch > 2000 then error("That is more than 2000 ripples: use a larger pitch.", 0) end
    local s = sketch.new()
    local low = v.side == "Left" and 0 or v.side == "Right" and -v.width or -v.width / 2
    local x, welds = 0, 0
    local run = v.length > 0 and v.length or length
    while x < length - 1e-9 and welds < 2000 do
        local stop = math.min(x + run, length)
        local n = math.max(1, math.floor((stop - x) / v.pitch + 1e-6))
        for i = 0, n do
            local at = x + (stop - x) * i / n
            s:poly({{at, low}, {at, low + v.width}}, {bulges = {0.3, 0}, style = "thin"})
        end
        welds = welds + 1
        x = stop + (v.length > 0 and v.gap or 0)
        if v.length <= 0 then break end
    end
    s:hidden("WIDTH", items.number(v.width))
    s:hidden("LENGTH", items.number(run))
    s:hidden("COUNT", items.number(welds))
    return s
end

-- A fillet weld from its end: the corner at 0, 0, its legs `size` long on the axes.
local function fillet(v)
    if not (v.size > 0) then error("The size must be more than 0.", 0) end
    local s, z = sketch.new(), v.size
    local rise = v.face == "Convex" and 0.12 * z or v.face == "Concave" and -0.12 * z or 0
    local loop, n = {{0, 0}, {z, 0}}, rise == 0 and 1 or 16
    for i = 1, n - 1 do -- the curved face, along the line from leg to leg
        local t = i / n
        local bow = 4 * t * (1 - t) * rise / math.sqrt(2)
        loop[#loop + 1] = {z * (1 - t) + bow, z * t + bow}
    end
    loop[#loop + 1] = {0, z}
    s:poly(loop, {closed = true})
    s:fill({loop})
    s:hidden("SIZE", items.number(z))
    return s
end

return function()
    local kind = ask.choice("Weld", {"Bead", "End"}, last.kind or "Bead")
    if not kind then return end
    last.kind = kind
    if kind == "Bead" then
        local a = ask.point("Specify the start of the weld")
        if not a then return end
        local b = ask.point("Specify the end of the weld", {from = a})
        if not b then return end
        local ux, uy, length = pick.way(a, b)
        if not ux then return end
        local v = ask.form("Weld Bead", {
            {key = "width", label = "Width", type = "number", default = last.width},
            {key = "pitch", label = "Between the ripples", type = "number", default = last.pitch},
            {key = "side", label = "Side of the line", type = "choice", choices = {"Middle", "Left", "Right"}, default = last.side},
            {key = "length", label = "Length of each weld, 0 for all", type = "number", default = last.length},
            {key = "gap", label = "Gap between the welds", type = "number", default = last.gap},
        }, function(values) return bead(values, length):drawing("WELDBEAD") end)
        if not v then return end
        if v.length > 0 and v.gap < 0 then cad.echo("The gap cannot be less than 0.") return end
        local ok, s = pcall(bead, v, length)
        if not ok then cad.echo(s) return end
        for key, value in pairs(v) do last[key] = value end
        cad.place(s:drawing("WELDBEAD", {angle = math.atan(uy, ux)}), a)
    else
        local v = ask.form("Weld End", {
            {key = "size", label = "Leg length z", type = "number", default = last.size},
            {key = "face", label = "Face", type = "choice", choices = {"Flat", "Convex", "Concave"}, default = last.face},
        }, function(values) return fillet(values):drawing("WELDBEAD_END") end)
        if not v then return end
        local ok, s = pcall(fillet, v)
        if not ok then cad.echo(s) return end
        last.size, last.face = v.size, v.face
        local corner = ask.point("Specify the corner of the joint")
        if not corner then return end
        local to = ask.point("Specify a point in the corner's open side", {from = corner})
        if not to then return end
        local ux, uy = pick.way(corner, to)
        if not ux then return end
        -- The open side is one of four quarters.
        local angle = math.floor(math.atan(uy, ux) / (math.pi / 2)) * math.pi / 2
        cad.place(s:drawing("WELDBEAD_END", {angle = angle}), corner)
    end
end
