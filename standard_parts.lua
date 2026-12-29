-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- STANDARDPART: bolts, screws, nuts and washers with their sizes from the ISO standards, seen from
-- the side or from above. Each part is one block whose hidden values say what it is, so BALLOON
-- fills in the name and PARTSLIST counts it.

local items = require "items"
local sketch = require "sketch"

local parts = {}

-- ISO 4014 and ISO 4017, by thread size: pitch, head height k, across flats s, thread length b for
-- lengths to 125, to 200 and over 200, and the lengths of ISO 4014 from and to.
local BOLTS = {
    M3 = {0.5, 2, 5.5, 12, 18, 31, 20, 30}, M4 = {0.7, 2.8, 7, 14, 20, 33, 25, 40},
    M5 = {0.8, 3.5, 8, 16, 22, 35, 25, 50}, M6 = {1, 4, 10, 18, 24, 37, 30, 60},
    M8 = {1.25, 5.3, 13, 22, 28, 41, 40, 80}, M10 = {1.5, 6.4, 16, 26, 32, 45, 45, 100},
    M12 = {1.75, 7.5, 18, 30, 36, 49, 50, 120}, M16 = {2, 10, 24, 38, 44, 57, 65, 160},
    M20 = {2.5, 12.5, 30, 46, 52, 65, 80, 200}, M24 = {3, 15, 36, 54, 60, 73, 90, 240},
    M30 = {3.5, 18.7, 46, 66, 72, 85, 110, 300}, M36 = {4, 22.5, 55, 0, 84, 97, 140, 360},
    M42 = {4.5, 26, 65, 0, 96, 109, 160, 440}, M48 = {5, 30, 75, 0, 108, 121, 180, 480},
}
-- ISO 4762: head diameter dk, socket across flats s, socket depth t, thread length b, the lengths
-- from and to, and the longest one threaded all the way. The head is as high as the thread is wide.
local SOCKET = {
    M3 = {5.5, 2.5, 1.3, 18, 5, 30, 20}, M4 = {7, 3, 2, 20, 6, 40, 25}, M5 = {8.5, 4, 2.5, 22, 8, 50, 25},
    M6 = {10, 5, 3, 24, 10, 60, 30}, M8 = {13, 6, 4, 28, 12, 80, 35}, M10 = {16, 8, 5, 32, 16, 100, 40},
    M12 = {18, 10, 6, 36, 20, 120, 50}, M14 = {21, 12, 7, 40, 25, 140, 55}, M16 = {24, 14, 8, 44, 25, 160, 60},
    M20 = {30, 17, 10, 52, 30, 200, 70}, M24 = {36, 19, 12, 60, 40, 200, 80}, M30 = {45, 22, 15.5, 72, 45, 200, 100},
    M36 = {54, 27, 19, 84, 55, 200, 110},
}
-- ISO 4032: pitch, across flats s and the height m.
local NUTS = {
    M3 = {0.5, 5.5, 2.4}, M4 = {0.7, 7, 3.2}, M5 = {0.8, 8, 4.7}, M6 = {1, 10, 5.2}, M8 = {1.25, 13, 6.8},
    M10 = {1.5, 16, 8.4}, M12 = {1.75, 18, 10.8}, M14 = {2, 21, 12.8}, M16 = {2, 24, 14.8}, M18 = {2.5, 27, 15.8},
    M20 = {2.5, 30, 18}, M22 = {2.5, 34, 19.4}, M24 = {3, 36, 21.5}, M27 = {3, 41, 23.8}, M30 = {3.5, 46, 25.6},
    M33 = {3.5, 50, 28.7}, M36 = {4, 55, 31}, M42 = {4.5, 65, 34}, M48 = {5, 75, 38},
}
-- ISO 7089: hole d1, outside d2 and thickness h.
local WASHERS = {
    M3 = {3.2, 7, 0.5}, M4 = {4.3, 9, 0.8}, M5 = {5.3, 10, 1}, M6 = {6.4, 12, 1.6}, M8 = {8.4, 16, 1.6},
    M10 = {10.5, 20, 2}, M12 = {13, 24, 2.5}, M16 = {17, 30, 3}, M20 = {21, 37, 3}, M24 = {25, 44, 4},
    M30 = {31, 56, 4}, M36 = {37, 66, 5},
}
-- Deep groove ball bearings, ISO 15 dimension series 10, 02 and 03: bore d, outside D and width B.
local BEARINGS = {
    ["6000"] = {10, 26, 8}, ["6001"] = {12, 28, 8}, ["6002"] = {15, 32, 9}, ["6003"] = {17, 35, 10}, ["6004"] = {20, 42, 12},
    ["6005"] = {25, 47, 12}, ["6006"] = {30, 55, 13}, ["6007"] = {35, 62, 14}, ["6008"] = {40, 68, 15}, ["6009"] = {45, 75, 16},
    ["6010"] = {50, 80, 16},
    ["6200"] = {10, 30, 9}, ["6201"] = {12, 32, 10}, ["6202"] = {15, 35, 11}, ["6203"] = {17, 40, 12}, ["6204"] = {20, 47, 14},
    ["6205"] = {25, 52, 15}, ["6206"] = {30, 62, 16}, ["6207"] = {35, 72, 17}, ["6208"] = {40, 80, 18}, ["6209"] = {45, 85, 19},
    ["6210"] = {50, 90, 20},
    ["6300"] = {10, 35, 11}, ["6301"] = {12, 37, 12}, ["6302"] = {15, 42, 13}, ["6303"] = {17, 47, 14}, ["6304"] = {20, 52, 15},
    ["6305"] = {25, 62, 17}, ["6306"] = {30, 72, 19}, ["6307"] = {35, 80, 21}, ["6308"] = {40, 90, 23}, ["6309"] = {45, 100, 25},
    ["6310"] = {50, 110, 27},
}
-- The preferred lengths of bolts and screws.
local LENGTHS = {5, 6, 8, 10, 12, 16, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 80, 90, 100, 110, 120, 130, 140, 150, 160,
                 180, 200, 220, 240, 260, 280, 300, 320, 340, 360, 380, 400, 420, 440, 460, 480, 500}

parts.KINDS = {"HexBolt", "HexScrew", "SocketScrew", "HexNut", "Washer", "Bearing"}
local STANDARD = {HexBolt = "ISO 4014", HexScrew = "ISO 4017", SocketScrew = "ISO 4762", HexNut = "ISO 4032", Washer = "ISO 7089",
                  Bearing = "ISO 15"}
local NAME = {HexBolt = "Hexagon head bolt", HexScrew = "Hexagon head screw", SocketScrew = "Hexagon socket head cap screw",
              HexNut = "Hexagon nut", Washer = "Plain washer", Bearing = "Deep groove ball bearing"}
local TABLE = {HexBolt = BOLTS, HexScrew = BOLTS, SocketScrew = SOCKET, HexNut = NUTS, Washer = WASHERS, Bearing = BEARINGS}

local function width(size) return tonumber(size:match("^M(%d+)$")) or tonumber(size) end
local function pitch(size) return (BOLTS[size] or NUTS[size])[1] end

--- The sizes a kind of part comes in, small first.
function parts.sizes(kind)
    local list = {}
    for size in pairs(TABLE[kind]) do list[#list + 1] = size end
    table.sort(list, function(a, b) return width(a) < width(b) end)
    return list
end

--- Whether a part of this kind needs a length.
function parts.has_length(kind) return kind ~= "HexNut" and kind ~= "Washer" and kind ~= "Bearing" end

--- The lengths from and to that the standard gives for a size; nil when it has no lengths.
function parts.length_range(kind, size)
    local row = TABLE[kind][size]
    if kind == "HexBolt" then return row[7], row[8]
    elseif kind == "HexScrew" then return math.max(2 * width(size), 6), math.min(row[8], 200)
    elseif kind == "SocketScrew" then return row[5], row[6] end
end

--- How far the thread goes from the end; the whole length for a screw threaded all the way.
function parts.thread_length(kind, size, length)
    local row = TABLE[kind][size]
    if kind == "HexBolt" then
        local b = length <= 125 and row[4] or length <= 200 and row[5] or row[6]
        return math.min(b, length)
    elseif kind == "SocketScrew" then
        return length <= row[7] and length or row[4]
    end
    return length
end

--- Why the part cannot be drawn, or nil.
function parts.check(kind, size, length)
    local row = TABLE[kind] and TABLE[kind][size]
    if not row then return size .. " is not a size of " .. (STANDARD[kind] or kind) .. "." end
    if parts.has_length(kind) then
        local from, to = parts.length_range(kind, size)
        if not (length and length >= from and length <= to) then
            return STANDARD[kind] .. " has " .. size .. " from " .. from .. " to " .. to .. " mm long" ..
                       (kind == "HexBolt" and length and length < from and "; a shorter one is a HexScrew, ISO 4017." or ".")
        end
        if kind == "HexBolt" and row[4] == 0 and length <= 125 then return "ISO 4014 has no " .. size .. " this short." end
    end
end

--- The name, such as "Hexagon head bolt M8 x 40".
function parts.name(kind, size, length)
    return NAME[kind] .. " " .. size .. (parts.has_length(kind) and " x " .. items.number(length) or "")
end

-- A hexagon across flats s with two corners on the y axis, as the side view shows it across corners.
local function hexagon(s, x, y)
    local r = s / math.sqrt(3)
    local points = {}
    for i = 0, 5 do
        local a = math.pi / 2 + i * math.pi / 3
        points[#points + 1] = {x + r * math.cos(a), y + r * math.sin(a)}
    end
    return points
end

-- The shank of a bolt or screw from x = 0 to the length, threaded at its end.
local function shank(s, d, p, length, thread)
    local minor = d - 1.22687 * p
    local start = length - thread
    local cut = (d - minor) / 2
    s:line(0, d / 2, length - cut, d / 2)
    s:line(0, -d / 2, length - cut, -d / 2)
    s:line(length - cut, d / 2, length, minor / 2)
    s:line(length - cut, -d / 2, length, -minor / 2)
    s:line(length, minor / 2, length, -minor / 2)
    s:line(math.max(start, 0), minor / 2, length, minor / 2, "thin")
    s:line(math.max(start, 0), -minor / 2, length, -minor / 2, "thin")
    if start > 0 then s:line(start, d / 2, start, -d / 2) end
end

-- Thread seen from the end: the major diameter, with three quarters of the minor in thin line for an
-- outside thread; an inside one has the minor diameter whole and three quarters of the major.
local function thread_end(s, d, p, inside)
    if inside then
        s:circle(0, 0, (d - 1.0825 * p) / 2)
        s:arc(0, 0, d / 2, 0, 1.5 * math.pi, "thin")
    else
        s:circle(0, 0, d / 2)
        s:arc(0, 0, (d - 1.22687 * p) / 2, 0, 1.5 * math.pi, "thin")
    end
end

-- A hexagon head or nut from the side, across corners: x from `from` to `to`.
local function hex_side(s, sf, from, to)
    local e = 2 * sf / math.sqrt(3)
    s:rectangle(from, -e / 2, to, e / 2)
    s:line(from, e / 4, to, e / 4)
    s:line(from, -e / 4, to, -e / 4)
end

--- The part as a sketch at 0, 0: a bolt's or a screw's bearing face, a nut's or a washer's face.
function parts.sketch(kind, size, length, view, material)
    local why = parts.check(kind, size, length)
    if why then error(why, 0) end
    local row, d = TABLE[kind][size], width(size)
    local s = sketch.new()
    local reach -- how far the centre lines go
    if kind == "HexBolt" or kind == "HexScrew" then
        local p, k, sf = row[1], row[2], row[3]
        if view == "Top" then
            s:poly(hexagon(sf, 0, 0), {closed = true})
            s:circle(0, 0, sf / 2, "thin")
            reach = sf / math.sqrt(3)
        else
            hex_side(s, sf, -k, 0)
            shank(s, d, p, length, parts.thread_length(kind, size, length))
            s:line(-k - 2, 0, length + 2, 0, "center")
        end
    elseif kind == "SocketScrew" then
        local dk, sf, t = row[1], row[2], row[3]
        if view == "Top" then
            s:circle(0, 0, dk / 2)
            s:poly(hexagon(sf, 0, 0), {closed = true})
            reach = dk / 2
        else
            s:rectangle(-d, -dk / 2, 0, dk / 2)
            local e = 2 * sf / math.sqrt(3)
            s:line(-d, e / 2, -d + t, e / 2, "hidden")
            s:line(-d, -e / 2, -d + t, -e / 2, "hidden")
            s:line(-d + t, e / 2, -d + t + e / 2 * math.tan(math.rad(30)), 0, "hidden")
            s:line(-d + t, -e / 2, -d + t + e / 2 * math.tan(math.rad(30)), 0, "hidden")
            shank(s, d, pitch(size), length, parts.thread_length(kind, size, length))
            s:line(-d - 2, 0, length + 2, 0, "center")
        end
    elseif kind == "HexNut" then
        local p, sf, m = row[1], row[2], row[3]
        if view == "Top" then
            s:poly(hexagon(sf, 0, 0), {closed = true})
            s:circle(0, 0, sf / 2, "thin")
            thread_end(s, d, p, true)
            reach = sf / math.sqrt(3)
        else
            hex_side(s, sf, 0, m)
            local minor = d - 1.0825 * p
            s:line(0, minor / 2, m, minor / 2, "hidden")
            s:line(0, -minor / 2, m, -minor / 2, "hidden")
            s:line(-2, 0, m + 2, 0, "center")
        end
    elseif kind == "Bearing" then
        local bore, outside, b = row[1], row[2], row[3]
        local pitch_r = (bore + outside) / 4
        local ball = 0.32 * (outside - bore) / 2
        if view == "Top" then
            s:circle(0, 0, outside / 2)
            s:circle(0, 0, bore / 2)
            s:circle(0, 0, pitch_r + 0.6 * ball, "thin")
            s:circle(0, 0, pitch_r - 0.6 * ball, "thin")
            s:circle(0, 0, pitch_r, "center")
            reach = outside / 2
        else
            -- In section: the rings, hatched each its own way, and the ball between them.
            local shoulder = 0.6 * ball
            local cut = math.sqrt(ball * ball - shoulder * shoulder)
            local function groove(points, centre_y, from, to)
                for i = 0, 12 do
                    local a = from + (to - from) * i / 12
                    points[#points + 1] = {ball * math.cos(a), centre_y + ball * math.sin(a)}
                end
                return points
            end
            local lift = math.atan(shoulder, cut)
            for _, side in ipairs({1, -1}) do
                local yc = side * pitch_r
                local outer = {{-b / 2, side * outside / 2}, {b / 2, side * outside / 2}, {b / 2, yc + side * shoulder}}
                local inner = {{-b / 2, side * bore / 2}, {b / 2, side * bore / 2}, {b / 2, yc - side * shoulder}}
                if side > 0 then
                    groove(outer, yc, lift, math.pi - lift)
                    groove(inner, yc, -lift, -math.pi + lift)
                else
                    groove(outer, yc, -lift, -math.pi + lift)
                    groove(inner, yc, lift, math.pi - lift)
                end
                outer[#outer + 1] = {-b / 2, yc + side * shoulder}
                inner[#inner + 1] = {-b / 2, yc - side * shoulder}
                s:poly(outer, {closed = true})
                s:poly(inner, {closed = true})
                s:hatch({outer}, 0.5, 0)
                s:hatch({inner}, 0.5, math.pi / 2)
                s:circle(0, yc, ball)
                s:line(-b / 2 - 2, yc, b / 2 + 2, yc, "center")
            end
            s:line(-b / 2 - 3, 0, b / 2 + 3, 0, "center")
        end
    else
        local d1, d2, h = row[1], row[2], row[3]
        if view == "Top" then
            s:circle(0, 0, d2 / 2)
            s:circle(0, 0, d1 / 2)
            reach = d2 / 2
        else
            s:rectangle(0, -d2 / 2, h, -d1 / 2)
            s:rectangle(0, d1 / 2, h, d2 / 2)
            s:line(-2, 0, h + 2, 0, "center")
        end
    end
    if reach then
        s:line(-reach - 2, 0, reach + 2, 0, "center")
        s:line(0, -reach - 2, 0, reach + 2, "center")
    end
    s:hidden("NAME", parts.name(kind, size, length))
    s:hidden("STANDARD", STANDARD[kind] .. " - " .. size .. (parts.has_length(kind) and " x " .. items.number(length) or ""))
    s:hidden("MATERIAL", material or "")
    s:hidden("SIZE", size)
    s:hidden("LENGTH", parts.has_length(kind) and items.number(length) or "")
    return s
end

--- The block's name: what the part is, and the view.
function parts.prefix(kind, size, length, view)
    return "PART_" .. STANDARD[kind]:gsub(" ", "") .. "_" .. size .. (parts.has_length(kind) and "x" .. items.number(length) or "") ..
               "_" .. view
end

-- The next preferred length that the standard has, from `wanted` up.
local function nearest_length(kind, size, wanted)
    local from, to = parts.length_range(kind, size)
    if not from then return end
    for _, l in ipairs(LENGTHS) do
        if l >= from and l <= to and l >= (wanted or 0) then return l end
    end
    return to
end

local last = {kind = "HexBolt", size = "M8", length = 40, view = "Side", material = "Steel 8.8", angle = 0}
local MATERIAL = {HexBolt = "Steel 8.8", HexScrew = "Steel 8.8", SocketScrew = "Steel 12.9", HexNut = "Steel 8", Washer = "Steel 200 HV",
                  Bearing = ""}

function parts.command()
    local kind = ask.choice("Part", parts.KINDS, last.kind)
    if not kind then return end
    local sizes = parts.sizes(kind)
    local size = last.size
    if not TABLE[kind][size] then size = kind == "Bearing" and "6204" or "M8" end
    local fields = {
        {key = "size", label = "Size", type = "choice", choices = sizes, default = size},
    }
    if parts.has_length(kind) then
        fields[#fields + 1] = {key = "length", label = "Length", type = "number", default = nearest_length(kind, size, last.length)}
    end
    fields[#fields + 1] = {key = "view", label = "View", type = "choice", choices = {"Side", "Top"}, default = last.view}
    fields[#fields + 1] = {key = "material", label = "Material", default = kind == last.kind and last.material or MATERIAL[kind]}
    fields[#fields + 1] = {key = "angle", label = "Angle", type = "number", default = last.angle}
    local v = ask.form(STANDARD[kind] .. " " .. NAME[kind], fields, function(values)
        return parts.sketch(kind, values.size, values.length, values.view, values.material)
            :drawing(parts.prefix(kind, values.size, values.length, values.view), {angle = math.rad(values.angle)})
    end)
    if not v then return end
    local why = parts.check(kind, v.size, v.length)
    if why then cad.echo(why) return end
    last = {kind = kind, size = v.size, length = v.length or last.length, view = v.view, material = v.material, angle = v.angle}
    local d = parts.sketch(kind, v.size, v.length, v.view, items.plain(v.material))
        :drawing(parts.prefix(kind, v.size, v.length, v.view), {angle = math.rad(v.angle)})
    local at = ask.point("Specify the insertion point", {preview = d})
    if at then
        cad.place(d, at)
        cad.echo(parts.name(kind, v.size, v.length) .. ", " .. STANDARD[kind] .. ".")
    end
end

return parts
