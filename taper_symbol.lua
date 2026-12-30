-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- TAPERSYMBOL: the taper of a cone or the slope of a face with its ratio, on a leader, as ISO 3040
-- and ISO 129-1 show them. The ratio can be measured from the two lines of the cone, or from the
-- line of the slope and the way it is measured against.

local items = require "items"
local leader = require "leader"
local pick = require "pick"
local sketch = require "sketch"

local last = {kind = "Taper", towards = "Right", height = 3.5}

--- The rate from "1:50", "1:7,5" or "3%"; nil when it is not one.
local function rate(text)
    text = items.plain(text):gsub(",", ".")
    local a, b = text:match("^([%d.]+)%s*:%s*([%d.]+)$")
    a, b = tonumber(a), tonumber(b)
    if a and b and a > 0 and b > 0 then return a / b end
    local percent = tonumber(text:match("^([%d.]+)%s*%%$"))
    return percent and percent > 0 and percent / 100 or nil
end

--- The ratio in the usual way of writing: "1:50".
local function ratio(r)
    if not (r > 1e-6) then return "" end
    local n = 1 / r
    local whole = math.floor(n + 0.5)
    if math.abs(n - whole) < 0.005 * n and whole >= 1 then return "1:" .. items.number(whole) end
    return "1:" .. items.number(tonumber(string.format("%.3g", n)))
end

local function symbol(v, way)
    local h = v.height
    if not (h > 0 and h < 1e6) then error("The text height must be more than 0.", 0) end
    local s = sketch.new()
    local text = items.plain(v.ratio)
    local wide = 1.8 * h
    local width = cad.text_width(text, h) + wide + 1.2 * h
    local x, y = way and way.x or 0, way and way.y or 0
    if way then leader.draw(s, 0, 0, x, y, h) end
    -- The line the symbol stands on goes away from the arrow.
    local from = x < 0 and x - width or x
    s:line(from, y, from + width, y, "thin")
    local left, base = from + 0.3 * h, y + 0.25 * h
    local dir = v.towards == "Right" and 1 or -1 -- the way it gets smaller
    local a, b = left, left + wide
    if dir < 0 then a, b = b, a end
    if v.kind == "Taper" then
        s:poly({{a, base}, {b, base + 0.5 * h}, {a, base + h}}, {closed = true, style = "thin"})
    else
        s:poly({{a, base + h}, {a, base}, {b, base}}, {closed = true, style = "thin"})
    end
    s:value("RATIO", text, left + wide + 0.5 * h, base, h, {prompt = v.kind})
    s:hidden("KIND", v.kind)
    local r = rate(text)
    local angle = r and (v.kind == "Taper" and 2 * math.atan(r / 2) or math.atan(r))
    s:hidden("ANGLE", angle and string.format("%.4f", math.deg(angle)) or "")
    return s, angle
end

-- The unit vector along the line picked, or nil.
local function direction(prompt, ends)
    local a, b = pick.line(prompt, ends)
    if not a then return end
    return pick.way(a, b)
end

return function()
    local kind = ask.choice("Symbol", {"Taper", "Slope"}, last.kind)
    if not kind then return end
    local measured, towards = "1:10", last.towards
    local ax, ay = direction(kind == "Taper" and "Select one side of the cone to measure it, or Enter to type the taper"
                                 or "Select the sloping line to measure it, or Enter to type the slope", kind)
    if ax then
        local bx, by = 1, 0
        if kind == "Taper" then bx, by = direction("Select the other side of the cone", "The other side") end
        if not bx then cad.echo("Nothing was selected there.") return end
        local between = math.abs(math.atan(ax * by - ay * bx, ax * bx + ay * by))
        if between > math.pi / 2 then between = math.pi - between end
        local r = kind == "Taper" and 2 * math.tan(between / 2) or math.tan(between)
        if r < 1e-6 or r > 100 then cad.echo("These lines have no taper.") return end
        measured = ratio(r)
    end
    local v = ask.form(kind, {
        {key = "ratio", label = kind .. ", such as 1:50 or 3%", default = measured},
        {key = "towards", label = "Gets smaller to the", type = "choice", choices = {"Right", "Left"}, default = towards},
        {key = "height", label = "Text height", type = "number", default = last.height},
    }, function(values) values.kind = kind return (symbol(values, {x = 2 * values.height, y = 4 * values.height})):drawing("TAPER") end)
    if not v then return end
    v.kind = kind
    if not rate(v.ratio) then
        cad.echo("\"" .. items.plain(v.ratio) .. "\" is not a ratio: type it as 1:50 or 3%.")
        return
    end
    if not (v.height > 0 and v.height < 1e6) then cad.echo("The text height must be more than 0.") return end
    last = {kind = kind, towards = v.towards, height = v.height}
    local at, way = leader.ask("the surface", (symbol(v)):drawing("TAPER"))
    if not at then return end
    local s, angle = symbol(v, way)
    cad.place(s:drawing("TAPER"), at)
    cad.echo(kind .. " " .. items.plain(v.ratio) .. ": " .. string.format("%.3f", math.deg(angle)) .. " degrees" ..
                 (kind == "Taper" and " between the sides." or "."))
end
