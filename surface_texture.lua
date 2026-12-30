-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- SURFTEXTURE: the surface texture symbol, with the values where ISO 1302:2002 puts them:
--
--          c
--         ______
--        /  a
--   \   /
--  e \ / d  b
--
-- a, b: the requirements, c: how the surface is made, d: the lay, e: the machining allowance.
-- For lettering of height h the bar is 1.4 h above the surface and the line on top 3 h above it.

local session = require "session"

local ROOT3 = math.sqrt(3) -- both legs stand at 60 degrees

local ANY, REQUIRED, NOT_PERMITTED = "Any", "Required", "Forbidden"
-- One word each: a space ends an answer at the command line.
local ON_SURFACE, WITH_LEADER = "Surface", "Leader"
local KIND_NAMES = {[ANY] = "ANY", [REQUIRED] = "MRR", [NOT_PERMITTED] = "NMR"}

-- What was last used, shown again the next time.
local last = {
    kind = REQUIRED, a = "Ra 3.2", b = "", c = "", d = "None", e = "",
    around = false, place = ON_SURFACE, height = 3.5,
}

-- The standard wants two spaces between a parameter and its value: "Ra  3.2".
local function requirement(text)
    text = text:match("^%s*(.-)%s*$")
    return (text:gsub("^(.-%a[%w]*) +(%d[%d.,]*)$", "%1  %2"))
end

local function plain(text) return text:match("^%s*(.-)%s*$") end

-- Draws the symbol for the values into a new drawing with its tip at 0, 0. Gives the drawing.
-- `turn` is its angle. All of it is one block with the values as attributes.
local function symbol(v, turn, shift)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("the text height must be more than 0", 0) end
    local a, b = requirement(v.a), requirement(v.b)
    local c, e = plain(v.c), plain(v.e)
    local lay = v.d == "None" and "" or v.d
    local low, high = 1.4 * h, 3 * h
    local top = high / ROOT3
    local gap = 0.4 * h
    local ring = v.around and 0.4 * h or 0
    local function width(text) return text == "" and 0 or cad.text_width(text, h) end

    local places = {}
    local right = top + 2 * h
    local function value(tag, text, x, y, prompt)
        if text == "" then return end
        places[#places + 1] = {tag = tag, text = text, x = x, y = y, prompt = prompt}
        if x >= top then right = math.max(right, x + width(text) + gap / 2) end
    end
    local first = top + math.max(gap / 2, ring > 0 and ring + gap / 2 or 0)
    local lay_x = 1.2 * h / ROOT3 + gap
    value("A", a, first, high - 1.4 * h, "Requirement")
    value("B", b, math.max(first, lay == "" and 0 or lay_x + width(lay) + gap), 0.2 * h, "Second requirement")
    value("C", c, first, high + 0.6 * h, "Production method")
    value("LAY", lay, lay_x, 0.2 * h, "Lay")
    value("ALLOWANCE", e, -1.2 * h / ROOT3 - gap - width(e), 0.2 * h, "Machining allowance")

    local d = cad.drawing()
    local parts = {d:polyline({{-low / ROOT3, low}, {0, 0}, {top, high}, {right, high}})}
    if v.kind == REQUIRED then
        parts[#parts + 1] = d:line({-low / ROOT3, low}, {low / ROOT3, low})
    elseif v.kind == NOT_PERMITTED then
        parts[#parts + 1] = d:circle({0, low * 2 / 3}, low / 3)
    end
    if v.around then parts[#parts + 1] = d:circle({top, high}, ring) end

    -- A drawing keeps one block of each name, so symbols of another shape need another name.
    local name = {"SURFTEXTURE", KIND_NAMES[v.kind], string.format("%g", h), string.format("%.0f", right / h * 100)}
    if v.around then name[2] = name[2] .. "O" end
    local values = {}
    for _, p in ipairs(places) do
        parts[#parts + 1] = d:attribute({p.x, p.y}, p.tag, p.text, {height = h, prompt = p.prompt})
        name[#name + 1] = p.tag:sub(1, 1) .. (p.x < top and p.tag ~= "A" and string.format("%.0f", math.abs(p.x) / h * 100) or "")
        if p.tag == "B" and p.x > first then name[#name] = name[#name] .. string.format("%.0f", p.x / h * 100) end
        values[p.tag] = p.text
    end
    local block = session.add(d, parts, table.concat(name, "_"))
    d:block(block, parts, {0, 0})
    d:insert(block, shift or {0, 0}, {angle = turn or 0, attributes = values})
    return d
end

-- A leader from the symbol's tip back to the surface, with an open arrow on the surface.
local function add_leader(d, from, h)
    local length = math.sqrt(from.x ^ 2 + from.y ^ 2)
    local ux, uy = from.x / length, from.y / length
    local size, half = h, math.tan(math.rad(15)) * h
    d:polyline({
        {ux * size - uy * half, uy * size + ux * half}, {0, 0},
        {ux * size + uy * half, uy * size - ux * half}, {0, 0}, from,
    })
end

-- An angle at which the values can be read from the bottom or from the right of the sheet.
local function readable(angle)
    angle = math.atan(math.sin(angle), math.cos(angle))
    return angle > -math.pi / 2 + 1e-6 and angle <= math.pi / 2 + 1e-6
end

return function()
    local v = ask.form("Surface Texture", {
        {key = "kind", label = "Removal of material", type = "choice", choices = {ANY, REQUIRED, NOT_PERMITTED}, default = last.kind},
        {key = "a", label = "Requirement (a)", default = last.a},
        {key = "b", label = "Second requirement (b)", default = last.b},
        {key = "c", label = "Production method (c)", default = last.c},
        {key = "d", label = "Lay (d)", type = "choice", choices = {"None", "=", "⟂", "X", "M", "C", "R", "P"}, default = last.d},
        {key = "e", label = "Machining allowance (e)", default = last.e},
        {key = "around", label = "All surfaces around the outline", type = "check", default = last.around},
        {key = "place", label = "Put it on", type = "choice", choices = {ON_SURFACE, WITH_LEADER}, default = last.place},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, symbol)
    if not v then return end
    local upright = symbol(v)
    last = v

    if v.place == WITH_LEADER then
        local tip = ask.point("Specify a point on the surface")
        if not tip then return end
        local at = ask.point("Specify the place of the symbol", {from = tip, preview = upright})
        if not at then return end
        local d = symbol(v, 0, {at.x - tip.x, at.y - tip.y})
        if at.x ~= tip.x or at.y ~= tip.y then add_leader(d, {x = at.x - tip.x, y = at.y - tip.y}, v.height) end
        cad.place(d, tip)
        return
    end

    local at = ask.point("Specify a point on the surface", {preview = upright})
    if not at then return end
    while true do
        local out = ask.point("Specify a point straight out from the surface, or Enter for upright", {from = at})
        local turn = out and (out.x ~= at.x or out.y ~= at.y) and math.atan(out.y - at.y, out.x - at.x) - math.pi / 2 or 0
        if readable(turn) then
            cad.place(symbol(v, turn), at)
            return
        end
        session.again()
        cad.echo("The values would be upside down. Point another way, or start again and choose a leader.")
    end
end
