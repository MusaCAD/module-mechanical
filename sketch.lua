-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- A drawing in the making: lines, arcs and values that become one block. A drawing keeps one block
-- of each name, so the name ends with a checksum of the shape: the same shape shares a block, and
-- another shape gets another.

local session = require "session"

local sketch = {}
sketch.__index = sketch

local THIN = 0.18 -- mm
local WIDE = 0.35 -- mm: the wide line of the same line group

function sketch.new() return setmetatable({items = {}, values = {}}, sketch) end

local function add(s, kind, style, ...)
    s.items[#s.items + 1] = {kind = kind, style = style or "", ...}
    return s
end

-- The styles: nothing for an outline, "thin", "wide", "center" for an axis, "hidden".
-- A line without a length is left out: two sizes can be the same, or a leader ends where it begins.
function sketch:line(x1, y1, x2, y2, style)
    if math.abs(x2 - x1) < 1e-9 and math.abs(y2 - y1) < 1e-9 then return self end
    return add(self, "line", style, x1, y1, x2, y2)
end
function sketch:circle(x, y, r, style) return add(self, "circle", style, x, y, r) end
function sketch:arc(x, y, r, from, to, style) return add(self, "arc", style, x, y, r, from, to) end
--- `points` is {{x, y}, ...}; the options are closed, bulges, width, widths and style.
function sketch:poly(points, options)
    options = options or {}
    return add(self, "poly", options.style, points, options)
end
function sketch:rectangle(x1, y1, x2, y2, style)
    return self:poly({{x1, y1}, {x2, y1}, {x2, y2}, {x1, y2}}, {closed = true, style = style})
end
--- A hatch inside loops of points.
function sketch:hatch(loops, scale, angle) return add(self, "hatch", "thin", loops, scale or 1, angle or 0) end
--- The inside of loops of points, filled.
function sketch:fill(loops) return add(self, "hatch", "thin", loops, 1, 0, "SOLID") end
--- A text that never changes.
function sketch:text(x, y, text, height) return add(self, "text", "", x, y, text, height) end
--- A value that can be changed in the drawing and read by other programs.
function sketch:value(tag, value, x, y, height, options)
    options = options or {}
    self.values[tag] = tostring(value)
    return add(self, "value", "", tag, x, y, height, options.align or "left", options.hidden or false, options.prompt or "")
end
--- A value nobody sees, for parts lists and other programs.
function sketch:hidden(tag, value, height) return self:value(tag, value, 0, 0, height or 2.5, {hidden = true}) end

--- Everything drawn again about the horizontal axis.
function sketch:mirror_down()
    for i = 1, #self.items do
        local e = self.items[i]
        if e.kind == "line" then self:line(e[1], -e[2], e[3], -e[4], e.style)
        elseif e.kind == "poly" then
            local points, bulges = {}, e[2].bulges and {} or nil
            for k, p in ipairs(e[1]) do points[k] = {p[1], -p[2]} end
            for k, b in ipairs(e[2].bulges or {}) do bulges[k] = -b end
            self:poly(points, {closed = e[2].closed, bulges = bulges, style = e.style})
        elseif e.kind == "arc" then self:arc(e[1], -e[2], e[3], -e[5], -e[4], e.style)
        elseif e.kind == "circle" then self:circle(e[1], -e[2], e[3], e.style)
        elseif e.kind == "hatch" then
            local loops = {}
            for k, loop in ipairs(e[1]) do
                loops[k] = {}
                for n, p in ipairs(loop) do loops[k][n] = {p[1], -p[2]} end
            end
            add(self, "hatch", e.style, loops, e[2], e[3], e[4])
        end
    end
    return self
end

--- All of another sketch, moved.
function sketch:add(other, dx, dy)
    dx, dy = dx or 0, dy or 0
    local function moved(points)
        local out = {}
        for i, p in ipairs(points) do out[i] = {p[1] + dx, p[2] + dy} end
        return out
    end
    for _, e in ipairs(other.items) do
        local c = {kind = e.kind, style = e.style, table.unpack(e)}
        if e.kind == "line" then c[1], c[2], c[3], c[4] = e[1] + dx, e[2] + dy, e[3] + dx, e[4] + dy
        elseif e.kind == "poly" then c[1] = moved(e[1])
        elseif e.kind == "hatch" then
            c[1] = {}
            for i, loop in ipairs(e[1]) do c[1][i] = moved(loop) end
        elseif e.kind == "value" then c[2], c[3] = e[2] + dx, e[3] + dy
        else c[1], c[2] = e[1] + dx, e[2] + dy end
        self.items[#self.items + 1] = c
    end
    for tag, v in pairs(other.values) do self.values[tag] = v end
    return self
end

-- FNV-1a over what the shape is made of.
local function checksum(items)
    local sum = 2166136261
    local function put(v)
        if type(v) == "number" then v = string.format("%.5f", v == 0 and 0.0 or v)
        elseif type(v) == "table" then
            local keys = {}
            for k in pairs(v) do keys[#keys + 1] = k end
            table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
            for _, k in ipairs(keys) do put(tostring(k)) put(v[k]) end
            v = ";"
        else v = tostring(v) end
        for i = 1, #v do sum = ((sum ~ v:byte(i)) * 16777619) & 0xFFFFFFFF end
    end
    put(items)
    return string.format("%08X", sum)
end

-- The dashes of an axis or a hidden line of some length, each as its start and end from 0 to 1. They
-- are drawn one by one: a block has no linetype scale of its own, and a short axis would come out
-- as one full line.
local function dashes(length, style)
    local out = {}
    if style == "center" then
        local n = math.max(2, math.min(40, math.floor((length + 5) / 17 + 0.5)))
        local long = 1 / (n + (n - 1) * 0.45)
        for i = 0, n - 1 do
            local from = i * 1.45 * long
            out[#out + 1] = {from, from + long}
            if i < n - 1 then out[#out + 1] = {from + 1.15 * long, from + 1.3 * long} end
        end
    else
        local n = math.max(2, math.min(80, math.floor((length + 1) / 4 + 0.5)))
        local dash = 1 / (n + (n - 1) * 0.35)
        for i = 0, n - 1 do out[#out + 1] = {i * 1.35 * dash, i * 1.35 * dash + dash} end
    end
    return out
end

--- Draws it into `d` as loose objects. Gives them.
function sketch:draw(d, dx, dy)
    dx, dy = dx or 0, dy or 0
    local out = {}
    local function moved(points)
        local list = {}
        for i, p in ipairs(points) do list[i] = {p[1] + dx, p[2] + dy} end
        return list
    end
    for _, e in ipairs(self.items) do
        local made
        local broken = e.style == "center" or e.style == "hidden"
        if broken and e.kind == "line" then
            local wide, high = e[3] - e[1], e[4] - e[2]
            for _, k in ipairs(dashes(math.sqrt(wide * wide + high * high), e.style)) do
                out[#out + 1] = d:line({e[1] + wide * k[1] + dx, e[2] + high * k[1] + dy}, {e[1] + wide * k[2] + dx, e[2] + high * k[2] + dy})
                out[#out].lineweight = THIN
            end
        elseif broken and (e.kind == "circle" or e.kind == "arc") then
            local from, turn = e[4] or 0, e[5] and (e[5] - e[4]) % (2 * math.pi) or 2 * math.pi
            for _, k in ipairs(dashes(e[3] * turn, e.style)) do
                out[#out + 1] = d:arc({e[1] + dx, e[2] + dy}, e[3], from + turn * k[1], from + turn * k[2])
                out[#out].lineweight = THIN
            end
        elseif e.kind == "line" then made = d:line({e[1] + dx, e[2] + dy}, {e[3] + dx, e[4] + dy})
        elseif e.kind == "circle" then made = d:circle({e[1] + dx, e[2] + dy}, e[3])
        elseif e.kind == "arc" then made = d:arc({e[1] + dx, e[2] + dy}, e[3], e[4], e[5])
        elseif e.kind == "poly" then made = d:polyline(moved(e[1]), e[2])
        elseif e.kind == "text" then made = d:text({e[1] + dx, e[2] + dy}, e[3], {height = e[4]})
        elseif e.kind == "value" then
            made = d:attribute({e[2] + dx, e[3] + dy}, e[1], self.loose and self.values[e[1]] or "",
                               {height = e[4], align = e[5], hidden = e[6], prompt = e[7]})
        elseif e.kind == "hatch" then
            local loops = {}
            for i, loop in ipairs(e[1]) do loops[i] = d:polyline(moved(loop), {closed = true}) end
            made = d:hatch(loops, {pattern = e[4], scale = e[2], angle = e[3]})
            for _, loop in ipairs(loops) do loop:delete() end
        end
        if made then
            if e.style == "wide" then made.lineweight = WIDE elseif e.style ~= "" then made.lineweight = THIN end
            out[#out + 1] = made
        end
    end
    return out
end

-- The blocks each new drawing has already.
local defined = setmetatable({}, {__mode = "k"})

--- Draws it into `d` as one block whose name begins with `prefix`, and puts it at x, y. The options
--- are angle and scale. Gives the reference.
function sketch:place(d, prefix, x, y, options)
    options = options or {}
    if session.recording() and not self.values[session.TAG] then
        self:value(session.TAG, "", 0, 0, 2.5, {hidden = true, prompt = "Values for MECHEDIT"})
    end
    local name = prefix .. "_" .. checksum(self.items)
    defined[d] = defined[d] or {}
    if not defined[d][name] then
        d:block(name, self:draw(d), {0, 0})
        defined[d][name] = true
    end
    return d:insert(name, {x or 0, y or 0}, {angle = options.angle, scale = options.scale, attributes = self.values})
end

--- A new drawing with it as a block at 0, 0.
function sketch:drawing(prefix, options)
    local d = cad.drawing()
    self:place(d, prefix, 0, 0, options)
    return d
end

return sketch
