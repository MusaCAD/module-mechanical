-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- What a command was answered goes into the blocks it draws, in one hidden value. MECHEDIT reads it
-- back and runs the command again: the points answer themselves, and the form opens with its values.
-- So a command does nothing for this: it asks with `ask` and draws with `cad` as always, and both
-- go through here while one is at work.

local items = require "items"

local session = {TAG = "MECHFORM"}

local host = {point = ask.point, object = ask.object, choice = ask.choice, number = ask.number, text = ask.text, form = ask.form,
              live = ask.live_form, place = cad.place}
local commands = {} -- the ones that can be changed later, by name
local now           -- the one at work: its name, answers, places, and `old` when it draws something again

-- Commands whose leader is a loose line beside the block.
local LOOSE_LEADER = {SURFTEXTURE = true, WELDSYMBOL = true}
-- Text fields that people also change in the attribute editor, under the same tag.
local SAME_TAG = {name = true, material = true, label = true, steps = true, motion = true, letter = true, a = true, b = true, c = true}

-- Numbers in the forms of symbols between points that do not grow with the symbol.
local NO_LENGTH = {angle = true, number = true, count = true}

-- ---- The record ----

local function escaped(text)
    return (text:gsub("[%c~|&=%%\\^{}]", function(c) return string.format("~%02X", c:byte()) end))
end
local function plain(text) return (text:gsub("~(%x%x)", function(x) return string.char(tonumber(x, 16)) end)) end

local function sum_of(text)
    local sum = 2166136261
    for i = 1, #text do sum = ((sum ~ text:byte(i)) * 16777619) & 0xFFFFFFFF end
    return sum
end

local function encoded(v)
    if type(v) == "number" then return "n" .. string.format("%.10g", v) end
    if type(v) == "boolean" then return v and "b1" or "b0" end
    return "s" .. escaped(tostring(v))
end
local function decoded(text)
    local kind, rest = text:sub(1, 1), text:sub(2)
    if kind == "n" then return tonumber(rest) end
    if kind == "b" then return rest == "1" end
    return plain(rest)
end

-- Where a block is: its place, angle, scale and whether it is a mirror image.
local function frame_of(r, dx, dy)
    return {x = r.position.x + (dx or 0), y = r.position.y + (dy or 0), angle = r.angle, scale = math.abs(r.scale_factor),
            mirrored = r.mirrored or false}
end
-- A point as the block sees it, and back.
local function inward(f, p)
    local x, y, c, s = p.x - f.x, p.y - f.y, math.cos(f.angle), math.sin(f.angle)
    local u, v = (x * c + y * s) / f.scale, (-x * s + y * c) / f.scale
    return {x = u, y = f.mirrored and -v or v}
end
local function outward(f, p)
    local u, v = p.x * f.scale, (f.mirrored and -p.y or p.y) * f.scale
    local c, s = math.cos(f.angle), math.sin(f.angle)
    return {x = f.x + u * c - v * s, y = f.y + u * s + v * c}
end

-- One drawing of the run is `place`, put at the point with the number `at`. `drawn` is the angle the
-- block had before it was turned like the one it replaced.
local function record(name, id, place, at, frame, drawn, answers)
    local out = {"1", name, id, string.format("%d,%d", place, at),
                 string.format("%.10g,%.10g,%.10g,%.10g,%d,%.10g", frame.x, frame.y, frame.angle, frame.scale, frame.mirrored and 1 or 0, drawn)}
    for _, a in ipairs(answers) do
        if a.kind == "point" then
            local p = a.at and inward(frame, a.at)
            out[#out + 1] = string.format("p%s%s%s", a.sum, a.view and "v" or "-", p and string.format("%.10g,%.10g", p.x, p.y) or "")
        elseif a.kind == "form" then
            local list = {}
            for key, value in pairs(a.values) do list[#list + 1] = key .. "=" .. encoded(value) end
            table.sort(list)
            out[#out + 1] = "f" .. table.concat(list, "&")
        else
            out[#out + 1] = "a" .. a.sum .. (a.value == nil and "" or encoded(a.value))
        end
    end
    return table.concat(out, "|")
end

-- The record in a block of the drawing; nil when it has none that can be read.
local function read(r)
    local text = r:attributes()[session.TAG]
    if not text then return end
    local parts = {}
    for part in (text .. "|"):gmatch("(.-)|") do parts[#parts + 1] = part end
    if parts[1] ~= "1" or not commands[parts[2]] or not parts[5] then return end
    local place, point = parts[4]:match("^(%d+),(%d+)$")
    local x, y, angle, scale, mirrored, drawn = parts[5]:match("^([^,]+),([^,]+),([^,]+),([^,]+),(%d),([^,]+)$")
    x, y, angle, scale, drawn = tonumber(x), tonumber(y), tonumber(angle), tonumber(scale), tonumber(drawn)
    if not (place and x and y and angle and scale and drawn) then return end
    local out = {object = r, name = parts[2], id = parts[3], place = tonumber(place), point = tonumber(point), answers = {}, now = frame_of(r),
                 was = {x = x, y = y, angle = angle, scale = scale, mirrored = mirrored == "1"}, drawn = drawn}
    out.flipped = out.now.mirrored ~= out.was.mirrored
    out.turn = out.flipped and out.now.angle + angle or out.now.angle - angle -- the same for all blocks of one copy
    for i = 6, #parts do
        local kind, rest = parts[i]:sub(1, 1), parts[i]:sub(2)
        local a = {}
        if kind == "p" then
            a.kind, a.sum, a.view = "point", rest:sub(1, 4), rest:sub(5, 5) == "v"
            local u, v = rest:sub(6):match("^([^,]+),([^,]+)$")
            if tonumber(u) and tonumber(v) then a.inside = {x = tonumber(u), y = tonumber(v)} end
        elseif kind == "f" then
            a.kind, a.values = "form", {}
            for key, value in rest:gmatch("([^&=]+)=([^&]*)") do a.values[key] = decoded(value) end
        else
            a.kind, a.sum = "answer", rest:sub(1, 4)
            if #rest > 4 then a.value = decoded(rest:sub(5)) end
        end
        out.answers[i - 5] = a
    end
    return out
end

-- ---- Asking ----

local function key_of(prompt) return string.format("%04X", sum_of(prompt) & 0xFFFF) end

-- The answer given the last time to this question, once.
local function before(kind, fits)
    for _, a in ipairs(now.old and now.old.answers or {}) do
        if a.kind == kind and not a.used and fits(a) then
            a.used = true
            return a
        end
    end
end
local function keep(a) now.answers[#now.answers + 1] = a end

function ask.point(prompt, options)
    if not now then return host.point(prompt, options) end
    local sum, view = key_of(prompt), options ~= nil and options.preview ~= nil and options.from == nil
    local a = before("point", function(a) return a.sum == sum or (view and a.view) end)
    local p
    if a then p = a.at else p = host.point(prompt, options) end
    keep {kind = "point", sum = sum, view = view, at = p}
    return p
end

-- The point of a line that is nearest to `p`; `p` for other objects.
local function on_line(e, p)
    local g = e.geometry
    if g.kind ~= "line" then return p end
    local dx, dy = g.b.x - g.a.x, g.b.y - g.a.y
    local t = ((p.x - g.a.x) * dx + (p.y - g.a.y) * dy) / math.max(dx * dx + dy * dy, 1e-300)
    t = math.max(0, math.min(1, t))
    return {x = g.a.x + t * dx, y = g.a.y + t * dy}
end

if host.object then
    function ask.object(prompt, kinds)
        if not now then return host.object(prompt, kinds) end
        local sum, a = key_of(prompt), nil
        a = before("point", function(a) return a.sum == sum end)
        local e, p, d
        if a then
            if not a.at then keep {kind = "point", sum = sum} return end
            d = now.old.drawing
            -- Where the symbol went, or where it was when it was moved alone.
            for _, at in ipairs({a.at, a.first}) do
                local found, far = d:nearest(at, kinds)
                if found and far < 1e-6 * (1 + math.abs(at.x) + math.abs(at.y)) then e, p = found, at break end
            end
            p = p or a.at
        else
            e, p, d = host.object(prompt, kinds)
            -- Kept as a point of the object itself: it is found again there.
            if e then p = on_line(e, p) end
        end
        keep {kind = "point", sum = sum, at = p}
        return e, p, d
    end
end

for _, kind in ipairs({"choice", "number", "text"}) do
    ask[kind] = function(prompt, ...)
        if not now then return host[kind](prompt, ...) end
        local sum = key_of(prompt)
        local a = before("answer", function(a) return a.sum == sum end)
        local value
        if a then value = a.value else value = host[kind](prompt, ...) end
        keep {kind = "answer", sum = sum, value = value}
        return value
    end
end

local function one_of(list, value)
    for _, c in ipairs(list) do if c == value then return true end end
    return false
end

-- The fields with these values as their defaults, where they fit.
local function with_values(fields, values)
    for _, f in ipairs(fields) do
        local value, kind = values[f.key], f.type or "text"
        if value ~= nil and not f.fresh and
            ((kind == "number" and type(value) == "number") or (kind == "check" and type(value) == "boolean") or
             (kind == "text" and type(value) == "string") or (kind == "choice" and one_of(f.choices, value))) then
            f.default = value
        end
    end
    return fields
end

-- What the form held the last time, with what was done to the block since.
local function old_values()
    local a = before("form", function() return true end)
    if not a then return end
    local values = {}
    for key, value in pairs(a.values) do values[key] = value end
    local old = now.old
    for tag, value in pairs(old.object:attributes()) do
        if SAME_TAG[tag:lower()] and type(values[tag:lower()]) == "string" then values[tag:lower()] = value end
    end
    if not old.simple then -- its lengths are not a scale of the block's
        for key, value in pairs(values) do
            if type(value) == "number" and not NO_LENGTH[key] then values[key] = tonumber(string.format("%.8g", value * old.now.scale / old.was.scale)) + 0.0 end
        end
    end
    if type(values.angle) == "number" then
        local turned = math.deg(old.now.angle - old.was.angle)
        values.angle = (values.angle + turned + 180) % 360 - 180
        values.angle = tonumber(string.format("%.8g", values.angle)) + 0.0
        now.turned = true
    end
    return values
end

local function kept(values)
    if now and values then
        local copy = {}
        for key, value in pairs(values) do copy[key] = value end
        keep {kind = "form", values = copy}
    end
    return values
end

function ask.form(title, fields, draw)
    if now then
        now.asked = true
        fields = with_values(fields, old_values() or {})
    end
    return kept(host.form(title, fields, draw))
end

--- Whether the fields of a form can follow its values.
session.live = host.live ~= nil

--- A form that begins with what is drawn: `kinds` are choices, and fields(values, key) gives the
--- other fields for the values, after the one with this key changed. A field keeps its value then,
--- unless it is marked fresh. The window changes with the kind; an older Musa CAD asks for the
--- kinds first, at the command line.
function session.form(title, kinds, fields, draw)
    local function all(values, key)
        local v, list = {}, {}
        for k, value in pairs(values) do v[k] = value end
        for _, kind in ipairs(kinds) do
            if not one_of(kind.choices, v[kind.key]) then v[kind.key] = kind.default end
            list[#list + 1] = {key = kind.key, label = kind.label, type = "choice", choices = kind.choices, default = v[kind.key], remakes = true}
        end
        local rest = fields(v, key)
        if key then with_values(rest, v) end
        table.move(rest, 1, #rest, #list + 1, list)
        return list
    end
    local old = now and old_values()
    if now then now.asked = true end
    if host.live then
        return kept(host.live(title, function(values, key)
            if key then return all(values, key) end
            return all(old or {}, old and "")
        end, draw))
    end
    local chosen = {}
    for _, kind in ipairs(kinds) do
        chosen[kind.key] = old and old[kind.key] or host.choice(kind.label, kind.choices, kind.default)
        if not chosen[kind.key] then return end
    end
    local rest = fields(old or chosen)
    if old then with_values(rest, old) end
    local function complete(values)
        for key, value in pairs(chosen) do values[key] = value end
        return values
    end
    local values = host.form(title, rest, draw and function(values) return draw(complete(values)) end)
    return kept(values and complete(values))
end

-- ---- Drawing ----

--- The last answer was not used, and the question comes again.
function session.again() if now then now.answers[#now.answers] = nil end end

--- The hidden value for the record, among the parts of a block that is drawn without a sketch.
--- Gives the block's name: one with the value is another block.
function session.add(d, parts, name)
    if not now then return name end
    parts[#parts + 1] = d:attribute({0, 0}, session.TAG, "", {height = 2.5, hidden = true, prompt = "Values for MECHEDIT"})
    return name .. "_M"
end

--- Whether what is drawn gets the record.
function session.recording() return now ~= nil end

function cad.place(d, at)
    if not now then return host.place(d, at) end
    now.places[#now.places + 1] = {d = d, at = at or {x = 0, y = 0}}
end

local function near(a, b, slack) return math.abs(a.x - b.x) + math.abs(a.y - b.y) <= slack end

-- A loose line from one point to another.
local function line_between(drawing, from, to)
    local slack = 1e-5 * (1 + math.abs(from.x - to.x) + math.abs(from.y - to.y))
    local space = drawing:space()
    for _, o in ipairs(drawing:objects()) do
        if o.space == space then
            local g = o.geometry
            local points = g.kind == "line" and {g.a, g.b} or g.kind == "polyline" and not g.closed and g.points or {}
            if #points > 1 and near(points[#points], to, slack) then
                for i = 1, math.min(#points - 1, 2) do if near(points[i], from, slack) then return o end end
            end
        end
    end
end

-- The blocks one run drew that are still there, and the points it was given, as they are now.
local function gather(drawing, picked)
    local all, mains = {}, {}
    for _, r in ipairs(drawing:references("*")) do
        if r.space == picked.object.space then
            local o = r == picked.object and picked or read(r)
            if o and o.id == picked.id and o.name == picked.name then
                all[#all + 1] = o
                local first = o.answers[1]
                for _, a in ipairs(o.answers) do if a.kind == "point" and a.inside then first = a break end end
                o.origin = first and first.inside and outward(o.now, first.inside) or o.now
                if o.place == 1 then mains[#mains + 1] = o end
            end
        end
    end
    -- A copy of it has the same record: everything belongs to the nearest one, and of two at one
    -- place to the one that is turned the same way.
    local function together(a, b)
        return near(a.origin, b.origin, 1e-6 * (1 + math.abs(a.origin.x) + math.abs(a.origin.y))) and a.flipped == b.flipped and
                   math.abs(math.sin((a.turn - b.turn) / 2)) < 1e-6
    end
    local function nearest(o)
        local best, far = nil, math.huge
        for _, m in ipairs(mains) do
            local d = math.sqrt((m.origin.x - o.origin.x) ^ 2 + (m.origin.y - o.origin.y) ^ 2)
            if d < far - 1e-6 or (d < far + 1e-6 and together(o, m)) then best, far = m, d end
        end
        return best
    end
    local main = picked.place == 1 and picked or nearest(picked) or picked
    local old = {object = main.object, drawing = drawing, answers = main.answers, now = main.now, was = main.was, drawn = main.drawn, parts = {}, erase = {}}
    local count = 0
    for _, o in ipairs(all) do
        local of = nearest(o)
        if o == main or o == picked or (of and together(of, main)) then
            old.parts[#old.parts + 1] = o
            old.erase[#old.erase + 1] = o.object
        end
    end
    for _, a in ipairs(old.answers) do
        if a.kind == "point" then
            count = count + 1
            if a.inside then
                a.at, a.first = outward(main.now, a.inside), outward(main.was, a.inside)
                -- What was placed there may have been moved by itself, as a table is.
                for _, o in ipairs(old.parts) do
                    local own = o.place > 1 and o.point == count and o.answers
                    if own then
                        local n = 0
                        for _, b in ipairs(own) do
                            if b.kind == "point" then
                                n = n + 1
                                if n == count and b.inside then a.at = outward(o.now, b.inside) end
                            end
                        end
                    end
                end
            end
        end
    end
    -- Placed by one point: a turn or a scale of the block is not in its answers.
    old.simple = true
    count = 0
    for _, a in ipairs(old.answers) do
        if a.kind == "point" then
            count = count + 1
            local own = false
            for _, o in ipairs(old.parts) do own = own or o.point == count end
            old.simple = old.simple and (own or not a.inside or (a.view and count > 1))
        end
    end
    if LOOSE_LEADER[main.name] then
        local tip, place
        for _, a in ipairs(old.answers) do
            if a.kind == "point" and a.at then if not tip then tip = a elseif not place then place = a end end
        end
        if tip and place then
            local line = line_between(drawing, tip.at, place.at)
            if not line then -- the symbol was moved alone: the arrow stays where it points
                line = line_between(drawing, tip.first, place.first)
                if line then tip.at = tip.first end
            end
            old.erase[#old.erase + 1] = line
        end
    end
    return old
end

-- Turns, scales and mirrors what was drawn as the old block was. The angle is there already when
-- the form has asked for it. Gives how far it was turned.
local function adjust(d, part, turned)
    local turn, scale = turned and 0 or part.now.angle - part.drawn, part.now.scale
    for _, o in ipairs(d:objects()) do
        if part.now.mirrored and o.geometry.kind == "block" then
            local p = outward({x = 0, y = 0, angle = o.angle + turn, scale = scale, mirrored = true},
                              inward({x = 0, y = 0, angle = o.angle, scale = 1}, o.position))
            d:insert(o.block, p, {angle = o.angle + turn, scale = scale * o.scale_factor, mirrored = true, attributes = o:attributes()})
            o:delete()
        else
            if math.abs(scale - 1) > 1e-9 then o:scale(scale, {0, 0}) end
            if math.abs(turn) > 1e-9 then o:rotate(turn, {0, 0}) end
        end
    end
    return turn
end

-- Puts everything into the drawing, with the record in each block.
local function finish(run)
    local old = run.old
    local points = {}
    for _, a in ipairs(run.answers) do if a.kind == "point" then points[#points + 1] = a end end
    for n, p in ipairs(run.places) do
        p.point, p.turn = 0, 0
        for i, a in ipairs(points) do if a.at and rawequal(a.at, p.at) then p.point = i end end
        if old and n == 1 then
            if old.simple then p.turn = adjust(p.d, old, run.turned) end
        elseif old then -- a table has a place and a look of its own
            for _, o in ipairs(old.parts) do if o.place == n then p.turn = adjust(p.d, o) break end end
        end
    end
    local first = run.places[1]
    local at = {x = first.at.x or first.at[1], y = first.at.y or first.at[2]}
    local id = string.format("%08X", sum_of(record(run.name, "", 0, 0, {x = at.x, y = at.y, angle = 0, scale = 1}, 0, run.answers)))
    local parts = {}
    for n, p in ipairs(run.places) do
        local x, y = p.at.x or p.at[1], p.at.y or p.at[2]
        local layer = old and old.object.layer
        if layer and layer ~= "0" then
            p.d:add_layer(layer)
            for _, o in ipairs(p.d:objects()) do if o.layer == "0" then o.layer = layer end end
        end
        for _, r in ipairs(p.d:references("*")) do
            if r:attributes()[session.TAG] then
                r:attribute(session.TAG, record(run.name, id, n, p.point, frame_of(r, x, y), r.angle - p.turn, run.answers))
            end
            if items.is_part(r.block) then parts[#parts + 1] = {block = r.block, values = r:attributes()} end
        end
    end
    for _, p in ipairs(run.places) do host.place(p.d, p.at) end
    if old then
        cad.erase(old.erase)
        local before_it = {}
        for _, o in ipairs(old.parts) do
            if items.is_part(o.object.block) then before_it[#before_it + 1] = {block = o.object.block, values = o.object:attributes()} end
        end
        require("balloon_tools").follow(old.drawing, before_it, parts)
    end
end

-- Runs a command; `old` when it draws something again.
local function run(name, old)
    now = {name = name, answers = {}, places = {}, old = old}
    commands[name]()
    local done = now
    now = nil
    if #done.places > 0 then finish(done)
    elseif old and not done.asked then cad.echo("What this points at is not there any more. Erase it and draw it again.") end
end

--- The command, so that what it draws can be changed with MECHEDIT.
function session.command(name, command)
    commands[name] = command
    return function() run(name) end
end
--- A command whose drawing is not changed that way.
function session.other(command)
    return function()
        now = nil -- one that was stopped
        return command()
    end
end

--- MECHEDIT: the form of something in the drawing again, with its values.
function session.edit()
    now = nil
    if not host.object then cad.echo("This needs a newer Musa CAD.") return end
    local object, at, drawing = host.object("Select what to change", {"block"})
    if not at then return end
    local found = object and read(object)
    if not found then -- inside its outline is as good as on a line
        local space, smallest = drawing:space(), math.huge
        for _, r in ipairs(drawing:references("*")) do
            if r.space == space then
                local ok, low, high = pcall(r.bounds, r)
                if ok and low and at.x >= low.x and at.x <= high.x and at.y >= low.y and at.y <= high.y then
                    local area = (high.x - low.x) * (high.y - low.y)
                    if area < smallest then
                        local o = read(r)
                        if o then found, smallest = o, area end
                    end
                end
            end
        end
    end
    if not found then
        cad.echo(object and "This has no form of this module. ATTEDIT changes the values of a block." or "Nothing of this module is there.")
        return
    end
    run(found.name, gather(drawing, found))
end

return session
