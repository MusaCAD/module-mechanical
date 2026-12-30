-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- HIDEBEHIND: a part in front hides what is behind it: lines that cross its outline are cut there,
-- and what is inside becomes hidden lines or goes away.

local clip = require "clip"

local last = "Hidden"

local function same(a, b) return a and b and a.id == b.id end

return function()
    if not ask.object then
        cad.echo("This command needs a newer Musa CAD.")
        return
    end
    local front, _, drawing = ask.object("Select the closed outline in front, or Enter to pick its corners")
    local outline
    if front then
        outline = clip.region(front.geometry)
        if not outline then
            cad.echo("An outline is a circle, an ellipse or a closed polyline. JOIN makes one from lines and arcs.")
            return
        end
    else
        local points, before = {}, nil
        while true do
            local p = ask.point(before and "Specify the next corner, or Enter to end" or "Specify the first corner", {from = before})
            if not p then break end
            points[#points + 1] = p
            before = p
        end
        if #points < 3 then return end
        outline = clip.region({kind = "polyline", points = points})
        drawing = cad.current()
    end

    -- What is behind: the objects picked, or everything that crosses the outline.
    local behind = {}
    while true do
        local o = ask.object(#behind == 0 and "Select an object behind it, or Enter for all that cross the outline"
                                 or "Select the next object behind it, or Enter to end")
        if not o then break end
        local known = same(o, front)
        for _, b in ipairs(behind) do known = known or same(o, b) end
        if not known then behind[#behind + 1] = o end
    end
    local picked = #behind > 0
    if not picked then
        local space = drawing:space()
        for _, o in ipairs(drawing:objects()) do
            local ok, low, high = pcall(o.bounds, o)
            if ok and low and o.space == space and not same(o, front) and low.x < outline.high[1] and high.x > outline.low[1] and
                low.y < outline.high[2] and high.y > outline.low[2] then
                behind[#behind + 1] = o
            end
        end
    end
    local how = ask.choice("Draw what is behind as", {"Hidden", "Nothing"}, last)
    if not how then return end
    last = how

    local d, old, uncut = cad.drawing(), {}, 0
    for _, o in ipairs(behind) do
        local pieces = clip.pieces(o.geometry)
        if not pieces then
            local kind = o.geometry.kind
            if kind == "block" or kind == "other" then uncut = uncut + 1 end
        else
            local parts, sides = {}, {}
            for _, p in ipairs(pieces) do
                for _, c in ipairs(clip.cut(p, outline)) do
                    parts[#parts + 1] = c
                    sides[c[2]] = true
                end
            end
            -- Not picked: what lies all inside belongs to the part in front.
            if sides["in"] and (picked or sides.out) then
                old[#old + 1] = o
                for _, c in ipairs(parts) do
                    if c[2] ~= "in" or how == "Hidden" then
                        local new = clip.same_look(d, clip.draw(d, c[1]), o)
                        if c[2] == "in" then
                            new.linetype = "HIDDEN"
                            new.lineweight = 0.18
                        end
                    end
                end
            end
        end
    end
    if #old == 0 then
        cad.echo("Nothing that can be cut goes behind this outline." .. (uncut > 0 and " Blocks and hatches are left as they are." or ""))
        return
    end
    cad.erase(old)
    cad.place(d, {0, 0})
    cad.echo(#old .. (#old == 1 and " object goes" or " objects go") .. " behind the outline." ..
                 (uncut > 0 and " " .. uncut .. (uncut == 1 and " block or hatch was" or " blocks or hatches were") .. " left as they are." or ""))
end
