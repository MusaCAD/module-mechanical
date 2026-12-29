-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- FITTOLERANCE: a tolerance class or a fit on a dimension, with its limits from ISO 286-1.

local items = require "items"
local limits = require "limits"
local sketch = require "sketch"

local fit = {}

local CLASS, WITH_LIMITS, ONLY_LIMITS, SIZES = "Class", "ClassAndLimits", "Limits", "Sizes"
local last = {class = "H7", show = WITH_LIMITS, height = 3.5}

--- "H7/g6", "H7" or "g6" as the hole's and the shaft's class. nil and the reason when it is not one.
function fit.split(text)
    text = items.plain(text):gsub("%s", "")
    local first, second = text:match("^(.-)/(.*)$")
    first = first or text
    local function hole(c) return c == c:upper() end
    for _, c in ipairs({first, second}) do
        if not limits.parse(c) then return nil, "\"" .. c .. "\" is not a tolerance class, such as H7 or g6." end
    end
    if not second then
        if hole(first) then return first, nil end
        return nil, nil, first
    end
    if not hole(first) then first, second = second, first end
    if not hole(first) or hole(second) then return nil, "A fit is a hole and a shaft, such as H7/g6." end
    return first, nil, second
end

--- What a fit gives: "Clearance", "Transition" or "Interference", and the largest and the smallest
--- clearance in micrometres, below 0 for an interference.
function fit.kind(hole_upper, hole_lower, shaft_upper, shaft_lower)
    local most, least = hole_upper - shaft_lower, hole_lower - shaft_upper
    return least >= 0 and "Clearance" or most <= 0 and "Interference" or "Transition", most, least
end

-- The tolerance zones about the zero line, beside the form.
local function picture(size, hole, shaft)
    local zones, high, low = {}, 0, 0
    for _, c in ipairs({hole or false, shaft or false}) do
        if c then
            local upper, lower = limits.deviations(c, size)
            if not upper then error(lower, 0) end
            zones[#zones + 1] = {class = c, upper = upper, lower = lower}
            high, low = math.max(high, upper), math.min(low, lower)
        end
    end
    local scale, h = 40 / math.max(high - low, 1), 3
    local s = sketch.new()
    s:line(-6, 0, 30 * #zones + 4, 0, "center")
    s:text(-6, 1, items.number(size), h)
    for i, z in ipairs(zones) do
        local x = 30 * (i - 1) + 14
        s:rectangle(x, z.lower * scale, x + 12, z.upper * scale)
        s:hatch({{{x, z.lower * scale}, {x + 12, z.lower * scale}, {x + 12, z.upper * scale}, {x, z.upper * scale}}}, 1,
                i == 1 and 0 or math.pi / 2)
        s:text(x, high * scale + 6, z.class, h * 1.2)
        s:text(x - 11, z.upper * scale - h / 2, limits.text(z.upper), h * 0.8)
        s:text(x - 11, z.lower * scale - (math.abs(z.upper - z.lower) * scale < 1.2 * h and 1.5 * h or h / 2), limits.text(z.lower), h * 0.8)
    end
    if #zones == 2 then
        local kind, most, least = fit.kind(zones[1].upper, zones[1].lower, zones[2].upper, zones[2].lower)
        s:text(-6, low * scale - 9, kind .. " " .. limits.text(least) .. " to " .. limits.text(most), h)
    end
    local d = cad.drawing()
    s:draw(d)
    return d
end

-- What a dimension says without the class that is on it.
local function without_class(text)
    if text:find("\n") then return "<>" end -- the largest and the smallest size
    text = text:gsub("%s*%b()$", "")
    local base, class = text:match("^(.-)%s*([%a%d/]+)$")
    if base and class and fit.split(class) or base and class and select(3, fit.split(class)) then text = base end
    return text == "" and "<>" or text
end

--- The tolerance class at the end of a dimension's text; nil when it has none.
function fit.class_of(text)
    text = text:gsub("%s*%b()$", "")
    local class = text:match("([%a]+%d+/[%a]+%d+)$") or text:match("[%s>](%a%a?%d%d?)$")
    if not class then return end
    local hole, _, shaft = fit.split(class)
    return (hole or shaft) and class or nil
end

-- The size and class as a block of their own, for a place that has no dimension.
local function note(size, class, show, upper, lower, h)
    local s = sketch.new()
    local words = "%%c" .. items.number(size)
    if show == SIZES then words = words .. "" elseif show ~= ONLY_LIMITS then words = words .. " " .. class end
    local at = 0
    if show ~= SIZES then
        s:value("TEXT", words, 0, 0, h, {prompt = "Size and class"})
        at = cad.text_width("Ø" .. words:sub(4), h) + 0.4 * h
    end
    local small = 0.7 * h
    if show == SIZES then
        s:value("UPPER", string.format("%%%%c%.3f", size + upper / 1000), 0, 0.75 * h, h, {prompt = "Largest size"})
        s:value("LOWER", string.format("%%%%c%.3f", size + lower / 1000), 0, -0.75 * h, h, {prompt = "Smallest size"})
    elseif show ~= CLASS then
        s:value("UPPER", limits.text(upper), at, 0.55 * h, small, {prompt = "Upper deviation"})
        s:value("LOWER", limits.text(lower), at, -0.35 * h, small, {prompt = "Lower deviation"})
    end
    s:hidden("SIZE", items.number(size), h)
    s:hidden("CLASS", class, h)
    return s:drawing("FIT")
end

function fit.command()
    local at = ask.point("Specify a point on the dimension, or Enter to type a size")
    local dimension, g, size
    if at then
        local drawing = cad.current()
        dimension = drawing:nearest(at, {"dimension"})
        g = dimension and dimension.geometry
        if not g or g.type == "angular" then
            cad.echo("There is no dimension of a length here.")
            return
        end
        size = math.floor(g.measurement * 1e6 + 0.5) / 1e6
    end
    local fields = {
        {key = "class", label = "Class (H7, g6) or fit (H7/g6)", default = g and fit.class_of(g.text) or last.class},
        {key = "show", label = "Show", type = "choice", choices = {CLASS, WITH_LIMITS, ONLY_LIMITS, SIZES}, default = last.show},
    }
    if not size then
        table.insert(fields, 1, {key = "size", label = "Size", type = "number", default = last.size or 25})
        fields[#fields + 1] = {key = "height", label = "Text height", type = "number", default = last.height}
    end
    local v = ask.form("Tolerance or Fit", fields, function(values)
        local hole, why, shaft = fit.split(values.class)
        if why then error(why, 0) end
        return picture(size or values.size, hole, shaft)
    end)
    if not v then return end
    size = size or v.size
    local hole, why, shaft = fit.split(v.class)
    if why then cad.echo(why) return end
    local class = hole and shaft and hole .. "/" .. shaft or hole or shaft
    local upper, lower = limits.deviations(hole or shaft, size)
    if not upper then cad.echo(lower) return end
    if hole and shaft then
        local shaft_upper, shaft_lower = limits.deviations(shaft, size)
        if not shaft_upper then cad.echo(shaft_lower) return end
        local kind, most, least = fit.kind(upper, lower, shaft_upper, shaft_lower)
        cad.echo(items.number(size) .. " " .. hole .. " " .. limits.text(upper) .. " " .. limits.text(lower) .. ", " .. shaft ..
                     " " .. limits.text(shaft_upper) .. " " .. limits.text(shaft_lower) .. ". " .. kind .. " " .. limits.text(least) ..
                     " to " .. limits.text(most) .. ".")
        if v.show ~= CLASS then cad.echo("Two classes have no one pair of limits: only the fit is shown.") end
        v.show = CLASS
    else
        cad.echo(items.number(size) .. " " .. class .. " " .. limits.text(upper) .. " " .. limits.text(lower) .. ", from " ..
                     string.format("%.3f", size + lower / 1000) .. " to " .. string.format("%.3f", size + upper / 1000) .. ".")
    end
    last.class, last.size = class, size
    if not hole or not shaft then last.show = v.show end
    if dimension then
        -- The whole label is written here: a dimension's text override is the label, and the
        -- deviations need three decimals whatever the dimension style says.
        local base = without_class(g.text)
        local deviations = "(" .. limits.text(upper) .. "/" .. limits.text(lower) .. ")"
        local text
        if v.show == CLASS then text = base .. " " .. class
        elseif v.show == WITH_LIMITS then text = base .. " " .. class .. " " .. deviations
        elseif v.show == ONLY_LIMITS then text = base .. " " .. deviations
        else
            local prefix = base:match("^(.-)<>") or ""
            text = prefix .. string.format("%.3f", size + upper / 1000) .. "\n" .. prefix .. string.format("%.3f", size + lower / 1000)
        end
        cad.set_dimension(dimension, {text = text, tolerance = "none"})
        return
    end
    last.height = v.height
    local d = note(size, class, v.show, upper, lower, v.height)
    local place = ask.point("Specify the place of the text", {preview = d})
    if place then cad.place(d, place) end
end

return fit
