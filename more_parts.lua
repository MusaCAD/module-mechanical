-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- More kinds of parts for STANDARDPART. Each has its standard, name, material, the size to start
-- with, a table of sizes, `range` for the lengths from and to when it has a length, and `draw`,
-- which adds the view to a sketch. `draw` gives how far the centre lines go from above, or nothing
-- when it drew them itself. `h` are the shapes that standard_parts.lua shares.

local items = require "items"
local n = items.number

local more = {}

more.ORDER = {"CheeseScrew", "SlottedScrew", "ThinNut", "SlottedNut", "SpringWasher", "TaperPin", "ClevisPin", "InnerCirclip",
              "WoodruffKey", "ORing", "RollerBearing", "AngularBearing", "ThrustBearing"}

local PITCH = {["M1.6"] = 0.35, M2 = 0.4, ["M2.5"] = 0.45, M3 = 0.5, M4 = 0.7, M5 = 0.8, M6 = 1, M8 = 1.25, M10 = 1.5, M12 = 1.75,
               M14 = 2, M16 = 2, M18 = 2.5, M20 = 2.5, M22 = 2.5, M24 = 3, M27 = 3, M30 = 3.5, M33 = 3.5, M36 = 4, M39 = 4, M42 = 4.5, M48 = 5}

-- The shank of a slotted screw: threaded all the way when it is short.
local function slotted_thread(d, length)
    local b, short = d <= 3 and 25 or 38, d <= 3 and 30 or 40
    return length <= short and length or b
end

local function slot_from_above(s, r, width)
    local x = math.sqrt(r * r - width * width / 4)
    s:line(-x, width / 2, x, width / 2)
    s:line(-x, -width / 2, x, -width / 2)
end

more.CheeseScrew = {
    standard = "ISO 1207", name = "Slotted cheese head screw", material = "Steel 4.8", start = "M5",
    -- Head diameter dk and height k, slot width n and depth t, and the lengths from and to.
    table = {
        ["M1.6"] = {3, 1.1, 0.4, 0.45, 2, 16}, M2 = {3.8, 1.4, 0.5, 0.6, 3, 20}, ["M2.5"] = {4.5, 1.8, 0.6, 0.7, 3, 25},
        M3 = {5.5, 2, 0.8, 0.85, 4, 30}, M4 = {7, 2.6, 1.2, 1.1, 5, 40}, M5 = {8.5, 3.3, 1.2, 1.3, 6, 50},
        M6 = {10, 3.9, 1.6, 1.6, 8, 60}, M8 = {13, 5, 2, 2, 10, 80}, M10 = {16, 6, 2.5, 2.4, 12, 80},
    },
    range = function(row) return row[5], row[6] end,
    draw = function(s, row, d, length, view, h, size)
        local r, k, w, t = row[1] / 2, row[2], row[3], row[4]
        if view == "Top" then
            s:circle(0, 0, r)
            slot_from_above(s, r, w)
            return r
        end
        s:poly({{0, r}, {-k, r}, {-k, w / 2}, {-k + t, w / 2}, {-k + t, -w / 2}, {-k, -w / 2}, {-k, -r}, {0, -r}}, {closed = true})
        h.shank(s, d, PITCH[size], length, slotted_thread(d, length))
        s:line(-k - 2, 0, length + 2, 0, "center")
    end,
}

more.SlottedScrew = {
    standard = "ISO 2009", name = "Slotted countersunk head screw", material = "Steel 4.8", start = "M5",
    -- Head diameter at the sharp edge, height k, slot width n and depth t, and the lengths from and
    -- to, measured from the top of the head.
    table = {
        ["M1.6"] = {3.6, 1, 0.4, 0.5, 2.5, 16}, M2 = {4.4, 1.2, 0.5, 0.6, 3, 20}, ["M2.5"] = {5.5, 1.5, 0.6, 0.75, 4, 25},
        M3 = {6.3, 1.65, 0.8, 0.85, 5, 30}, M4 = {9.4, 2.7, 1.2, 1.3, 6, 40}, M5 = {10.4, 2.7, 1.2, 1.4, 8, 50},
        M6 = {12.6, 3.3, 1.6, 1.6, 8, 60}, M8 = {17.3, 4.65, 2, 2.3, 10, 80}, M10 = {20, 5, 2.5, 2.6, 12, 80},
    },
    range = function(row) return row[5], row[6] end,
    draw = function(s, row, d, length, view, h, size)
        local r, k, w, t = row[1] / 2, row[2], row[3], row[4]
        if view == "Top" then
            s:circle(0, 0, r)
            slot_from_above(s, r, w)
            return r
        end
        s:poly({{k, d / 2}, {0, r}, {0, w / 2}, {t, w / 2}, {t, -w / 2}, {0, -w / 2}, {0, -r}, {k, -d / 2}}, {closed = true})
        h.shank(s, d, PITCH[size], length, math.min(length - k, slotted_thread(d, length)), k)
        s:line(-2, 0, length + 2, 0, "center")
    end,
}

more.ThinNut = {
    standard = "ISO 4035", name = "Hexagon thin nut", material = "Steel 04", start = "M8",
    -- Height m and across flats s.
    table = {
        ["M1.6"] = {1, 3.2}, M2 = {1.2, 4}, ["M2.5"] = {1.6, 5}, M3 = {1.8, 5.5}, M4 = {2.2, 7}, M5 = {2.7, 8}, M6 = {3.2, 10}, M8 = {4, 13},
        M10 = {5, 16}, M12 = {6, 18}, M14 = {7, 21}, M16 = {8, 24}, M18 = {9, 27}, M20 = {10, 30}, M22 = {11, 34}, M24 = {12, 36},
        M27 = {13.5, 41}, M30 = {15, 46}, M33 = {16.5, 50}, M36 = {18, 55}, M42 = {21, 65}, M48 = {24, 75},
    },
    draw = function(s, row, d, _, view, h, size) return h.nut(s, d, PITCH[size], row[2], row[1], view) end,
}

more.SlottedNut = {
    standard = "DIN 935", name = "Slotted hexagon nut", material = "Steel 8", start = "M10",
    -- Whole height, height under the slots, slot width, across flats, split pin, and the diameter
    -- of the crown, which only the larger ones have.
    table = {
        M4 = {5, 3.2, 1.2, 7, 1}, M5 = {6, 4, 1.4, 8, 1.2}, M6 = {7.5, 5, 2, 10, 1.6}, M8 = {9.5, 6.5, 2.5, 13, 2}, M10 = {12, 8, 2.8, 17, 2.5},
        M12 = {15, 10, 3.5, 19, 3.2, 17}, M14 = {16, 11, 3.5, 22, 3.2, 19}, M16 = {19, 13, 4.5, 24, 4, 22}, M18 = {21, 15, 4.5, 27, 4, 25},
        M20 = {22, 16, 4.5, 30, 4, 28}, M22 = {26, 18, 5.5, 32, 5, 30}, M24 = {27, 19, 5.5, 36, 5, 34}, M27 = {30, 22, 5.5, 41, 5, 38},
        M30 = {33, 24, 7, 46, 6.3, 42}, M33 = {35, 26, 7, 50, 6.3, 46}, M36 = {38, 29, 7, 55, 6.3, 50}, M39 = {40, 31, 7, 60, 6.3, 55},
        M42 = {46, 34, 9, 65, 8, 58}, M48 = {50, 38, 9, 75, 8, 65},
    },
    draw = function(s, row, d, _, view, h, size)
        local m, w, slot, sf, crown = row[1], row[2], row[3], row[4], row[6]
        if view == "Top" then
            s:poly(h.hexagon(sf, 0, 0), {closed = true})
            if crown then s:circle(0, 0, crown / 2) end
            h.thread_end(s, d, PITCH[size], true)
            local from, to = d / 2, crown and crown / 2 or sf / 2
            for i = 0, 5 do -- a slot in the middle of each flat
                local a = i * math.pi / 3
                local c, q = math.cos(a), math.sin(a)
                local far = crown and math.sqrt(to * to - slot * slot / 4) or to
                for _, side in ipairs({slot / 2, -slot / 2}) do
                    s:line(from * c - side * q, from * q + side * c, far * c - side * q, far * q + side * c)
                end
            end
            return sf / math.sqrt(3)
        end
        local e = 2 * sf / math.sqrt(3)
        local y = sf / 2 * math.sin(math.pi / 3) -- the slots to the sides, seen at 60 degrees
        local half = slot / 4
        local top = crown and crown / 2 or e / 2
        if crown then
            h.hex_side(s, sf, 0, w)
            y = crown / 2 * math.sin(math.pi / 3)
        else
            s:line(0, -e / 2, 0, e / 2)
            for _, side in ipairs({1, -1}) do
                s:line(0, side * e / 2, w, side * e / 2)
                s:line(0, side * e / 4, w, side * e / 4)
                s:line(w, side * e / 4, m, side * e / 4)
            end
        end
        -- The battlements: slot floors at w, the rest up to m.
        local edges = {{-top, -y - half}, {-y + half, -slot / 2}, {slot / 2, y - half}, {y + half, top}}
        for i, b in ipairs(edges) do
            if b[2] > b[1] then s:poly({{w, b[1]}, {m, b[1]}, {m, b[2]}, {w, b[2]}}) end
            if i < #edges then s:line(w, b[2], w, edges[i + 1][1]) end
        end
        s:line(-2, 0, m + 2, 0, "center")
    end,
    own = function(row) return {SPLIT_PIN = "ISO 1234 - " .. n(row[5])} end,
}

more.SpringWasher = {
    standard = "DIN 127", name = "Spring lock washer", material = "Spring steel", start = "M8",
    -- Hole, outside, and the width and thickness of its section.
    table = {
        M3 = {3.1, 6.2, 1.3, 0.8}, M4 = {4.1, 7.6, 1.5, 0.9}, M5 = {5.1, 9.2, 1.8, 1.2}, M6 = {6.1, 11.8, 2.5, 1.6}, M8 = {8.1, 14.8, 3, 2},
        M10 = {10.2, 18.1, 3.5, 2.2}, M12 = {12.2, 21.1, 4, 2.5}, M14 = {14.2, 24.1, 4.5, 3}, M16 = {16.2, 27.4, 5, 3.5},
        M18 = {18.2, 29.4, 5, 3.5}, M20 = {20.2, 33.6, 6, 4}, M22 = {22.5, 35.9, 6, 4}, M24 = {24.5, 40, 7, 5}, M27 = {27.5, 43, 7, 5},
        M30 = {30.5, 48.2, 8, 6}, M36 = {36.5, 58.2, 10, 6},
    },
    draw = function(s, row, _, _, view)
        local inner, wide, t = row[1] / 2, row[3], row[4]
        local r = inner + wide -- the largest outside diameter of the table has a tolerance in it
        if view == "Top" then
            s:circle(0, 0, inner)
            s:circle(0, 0, r)
            local lean = 0.25 * t
            for _, x in ipairs({-0.15 * wide, 0.15 * wide}) do
                s:line(x - lean, math.sqrt(inner ^ 2 - (x - lean) ^ 2), x + lean, math.sqrt(r ^ 2 - (x + lean) ^ 2))
            end
            return r
        end
        -- Pressed flat, with its slit towards the viewer.
        s:rectangle(0, -r, t, r)
        local lean, gap = 0.35 * t, 0.15 * wide
        s:line(0, -lean - gap, t, lean - gap)
        s:line(0, -lean + gap, t, lean + gap)
        s:line(-2, 0, t + 2, 0, "center")
    end,
}

more.TaperPin = {
    standard = "ISO 2339", name = "Taper pin", material = "Steel", start = "6",
    -- The height a of the round ends, and the lengths from and to. The size is the small end's
    -- diameter; the pin gets 1 mm thicker over 50.
    table = {
        ["0.6"] = {0.08, 4, 8}, ["0.8"] = {0.1, 5, 12}, ["1"] = {0.12, 6, 16}, ["1.2"] = {0.16, 6, 20}, ["1.5"] = {0.2, 8, 24},
        ["2"] = {0.25, 10, 35}, ["2.5"] = {0.3, 10, 35}, ["3"] = {0.4, 12, 45}, ["4"] = {0.5, 14, 55}, ["5"] = {0.63, 18, 60},
        ["6"] = {0.8, 22, 90}, ["8"] = {1, 22, 120}, ["10"] = {1.2, 26, 160}, ["12"] = {1.6, 32, 180}, ["16"] = {2, 40, 200},
        ["20"] = {2.5, 45, 200}, ["25"] = {3, 50, 200}, ["30"] = {4, 55, 200}, ["40"] = {5, 60, 200}, ["50"] = {6.3, 65, 200},
    },
    lengths = "pins",
    range = function(row) return row[2], row[3] end,
    draw = function(s, row, d, length, view)
        local a, small, large = row[1], d / 2, d / 2 + length / 100
        if view == "Top" then
            s:circle(0, 0, large)
            s:circle(0, 0, small)
            return large
        end
        s:poly({{a, -small}, {length - a, -large}, {length - a, large}, {a, small}}, {closed = true, bulges = {0, a / large, 0, a / small}})
        s:line(a, -small, a, small)
        s:line(length - a, -large, length - a, large)
        s:line(-2, 0, length + 2, 0, "center")
    end,
}

more.ClevisPin = {
    standard = "ISO 2341", name = "Clevis pin with head", material = "Steel", start = "10",
    -- Head diameter dk and height k, the hole for the split pin d1 and its distance from the end,
    -- the chamfer c of the end and e of the head, and the lengths from and to.
    table = {
        ["3"] = {5, 1, 0.8, 1.6, 1, 0.5, 6, 30}, ["4"] = {6, 1, 1, 2.2, 1, 0.5, 8, 40}, ["5"] = {8, 1.6, 1.2, 2.9, 2, 1, 10, 50},
        ["6"] = {10, 2, 1.6, 3.2, 2, 1, 12, 60}, ["8"] = {14, 3, 2, 3.5, 2, 1, 16, 80}, ["10"] = {18, 4, 3.2, 4.5, 2, 1, 20, 100},
        ["12"] = {20, 4, 3.2, 5.5, 3, 1.6, 24, 120}, ["14"] = {22, 4, 4, 6, 3, 1.6, 28, 140}, ["16"] = {25, 4.5, 4, 6, 3, 1.6, 32, 160},
        ["18"] = {28, 5, 5, 7, 3, 1.6, 35, 180}, ["20"] = {30, 5, 5, 8, 4, 2, 40, 200}, ["22"] = {33, 5.5, 5, 8, 4, 2, 45, 200},
        ["24"] = {36, 6, 6.3, 9, 4, 2, 50, 200}, ["27"] = {40, 6, 6.3, 9, 4, 2, 55, 200}, ["30"] = {44, 8, 8, 10, 4, 2, 60, 200},
        ["33"] = {47, 8, 8, 10, 4, 2, 65, 200}, ["36"] = {50, 8, 8, 10, 4, 2, 70, 200}, ["40"] = {55, 8, 8, 10, 4, 2, 80, 200},
        ["45"] = {60, 9, 10, 12, 4, 2, 90, 200}, ["50"] = {66, 9, 10, 12, 4, 2, 100, 200},
    },
    lengths = "pins",
    range = function(row) return row[7], row[8] end,
    draw = function(s, row, d, length, view)
        local r, k, hole, le, c, e = row[1] / 2, row[2], row[3], row[4], row[5], row[6]
        if view == "Top" then
            s:circle(0, 0, r)
            s:circle(0, 0, r - e)
            return r
        end
        -- The chamfer c along the pin, at 15 degrees to it.
        local tip = d / 2 - c * math.tan(math.rad(15))
        s:poly({{0, r}, {-k + math.min(e, k), r}, {-k, r - e}, {-k, -(r - e)}, {-k + math.min(e, k), -r}, {0, -r}}, {closed = true})
        s:poly({{0, d / 2}, {length - c, d / 2}, {length, tip}, {length, -tip}, {length - c, -d / 2}, {0, -d / 2}})
        s:line(length - c, -d / 2, length - c, d / 2)
        s:circle(length - le, 0, hole / 2)
        s:line(length - le, -hole / 2 - 1, length - le, hole / 2 + 1, "center")
        s:line(-k - 2, 0, length + 2, 0, "center")
    end,
    own = function(row) return {SPLIT_PIN = "ISO 1234 - " .. n(row[3])} end,
}

more.InnerCirclip = {
    standard = "DIN 472", name = "Retaining ring for bores", material = "Spring steel", start = "20",
    -- By the bore: thickness s, outside diameter d3 when free, lug height a, width b at the back,
    -- lug hole d5, groove diameter d2 and width m.
    table = {
        ["8"] = {0.8, 8.7, 2.4, 1.1, 1, 8.4, 0.9}, ["9"] = {0.8, 9.8, 2.5, 1.3, 1, 9.4, 0.9}, ["10"] = {1, 10.8, 3.2, 1.4, 1.2, 10.4, 1.1},
        ["11"] = {1, 11.8, 3.3, 1.5, 1.2, 11.4, 1.1}, ["12"] = {1, 13, 3.4, 1.7, 1.5, 12.5, 1.1}, ["13"] = {1, 14.1, 3.6, 1.8, 1.5, 13.6, 1.1},
        ["14"] = {1, 15.1, 3.7, 1.9, 1.7, 14.6, 1.1}, ["15"] = {1, 16.2, 3.7, 2, 1.7, 15.7, 1.1}, ["16"] = {1, 17.3, 3.8, 2, 1.7, 16.8, 1.1},
        ["17"] = {1, 18.3, 3.9, 2.1, 1.7, 17.8, 1.1}, ["18"] = {1, 19.5, 4.1, 2.2, 2, 19, 1.1}, ["19"] = {1, 20.5, 4.1, 2.2, 2, 20, 1.1},
        ["20"] = {1, 21.5, 4.2, 2.3, 2, 21, 1.1}, ["21"] = {1, 22.5, 4.2, 2.4, 2, 22, 1.1}, ["22"] = {1, 23.5, 4.2, 2.5, 2, 23, 1.1},
        ["24"] = {1.2, 25.9, 4.4, 2.6, 2, 25.2, 1.3}, ["25"] = {1.2, 26.9, 4.5, 2.7, 2, 26.2, 1.3}, ["26"] = {1.2, 27.9, 4.7, 2.8, 2, 27.2, 1.3},
        ["28"] = {1.2, 30.1, 4.8, 2.9, 2, 29.4, 1.3}, ["30"] = {1.2, 32.1, 4.8, 3, 2, 31.4, 1.3}, ["31"] = {1.2, 33.4, 5.2, 3.2, 2.5, 32.7, 1.3},
        ["32"] = {1.2, 34.4, 5.4, 3.2, 2.5, 33.7, 1.3}, ["34"] = {1.5, 36.5, 5.4, 3.3, 2.5, 35.7, 1.6}, ["35"] = {1.5, 37.8, 5.4, 3.4, 2.5, 37, 1.6},
        ["36"] = {1.5, 38.8, 5.4, 3.5, 2.5, 38, 1.6}, ["37"] = {1.5, 39.8, 5.5, 3.6, 2.5, 39, 1.6}, ["38"] = {1.5, 40.8, 5.5, 3.7, 2.5, 40, 1.6},
        ["40"] = {1.75, 43.5, 5.8, 3.9, 2.5, 42.5, 1.85}, ["42"] = {1.75, 45.5, 5.9, 4.1, 2.5, 44.5, 1.85}, ["45"] = {1.75, 48.5, 6.2, 4.3, 2.5, 47.5, 1.85},
        ["47"] = {1.75, 50.5, 6.4, 4.4, 2.5, 49.5, 1.85}, ["48"] = {1.75, 51.5, 6.4, 4.5, 2.5, 50.5, 1.85}, ["50"] = {2, 54.2, 6.5, 4.6, 2.5, 53, 2.15},
        ["52"] = {2, 56.2, 6.7, 4.7, 2.5, 55, 2.15}, ["55"] = {2, 59.2, 6.8, 5, 2.5, 58, 2.15}, ["56"] = {2, 60.2, 6.8, 5.1, 2.5, 59, 2.15},
        ["58"] = {2, 62.2, 6.9, 5.2, 2.5, 61, 2.15}, ["60"] = {2, 64.2, 7.3, 5.4, 2.5, 63, 2.15}, ["62"] = {2, 66.2, 7.3, 5.5, 2.5, 65, 2.15},
        ["63"] = {2, 67.2, 7.3, 5.6, 2.5, 66, 2.15}, ["65"] = {2.5, 69.2, 7.6, 5.8, 3, 68, 2.65}, ["68"] = {2.5, 72.5, 7.8, 6.1, 3, 71, 2.65},
        ["70"] = {2.5, 74.5, 7.8, 6.2, 3, 73, 2.65}, ["72"] = {2.5, 76.5, 7.8, 6.4, 3, 75, 2.65}, ["75"] = {2.5, 79.5, 7.8, 6.6, 3, 78, 2.65},
    },
    size_text = function(size, row) return size .. " x " .. n(row[1]) end,
    draw = function(s, row, _, _, view)
        local t, a, b, d5, r = row[1], row[3], row[4], row[5], row[6] / 2 -- in its groove
        if view == "Top" then
            local open = math.asin(math.min(0.9, math.max(0.12 * r, d5 * 0.45) / (r - a)))
            local inner, outer, count = {}, {}, 48
            for i = 0, count do
                local u = open + (2 * math.pi - 2 * open) * i / count
                local w = a + (b - a) * (1 - math.cos(u)) / 2
                local angle = math.pi / 2 + u
                outer[#outer + 1] = {r * math.cos(angle), r * math.sin(angle)}
                inner[#inner + 1] = {(r - w) * math.cos(angle), (r - w) * math.sin(angle)}
            end
            for i = #inner, 1, -1 do outer[#outer + 1] = inner[i] end
            s:poly(outer, {closed = true})
            for _, side in ipairs({1, -1}) do
                local angle = math.pi / 2 - side * (open + 1.1 * d5 / (r - a / 2))
                s:circle((r - a / 2) * math.cos(angle), (r - a / 2) * math.sin(angle), d5 / 2)
            end
            return r
        end
        s:rectangle(-t / 2, r - a, t / 2, r) -- a lug above, the back below
        s:rectangle(-t / 2, -r, t / 2, -r + b)
        s:line(-t / 2 - 2, 0, t / 2 + 2, 0, "center")
    end,
    own = function(row) return {GROOVE = "%%c" .. n(row[6]) .. " x " .. n(row[7]) .. " H13"} end,
}

more.WoodruffKey = {
    standard = "ISO 3912", name = "Woodruff key", material = "Steel C45", start = "5x6.5x16",
    -- Width, height, diameter, the depth of the keyway in the shaft and in the hub, and the shafts
    -- over and up to for a key that carries torque.
    table = {
        ["1x1.4x4"] = {1, 1.4, 4, 1, 0.6, 3, 4}, ["1.5x2.6x7"] = {1.5, 2.6, 7, 2, 0.8, 4, 5}, ["2x2.6x7"] = {2, 2.6, 7, 1.8, 1, 5, 6},
        ["2x3.7x10"] = {2, 3.7, 10, 2.9, 1, 6, 7}, ["2.5x3.7x10"] = {2.5, 3.7, 10, 2.7, 1.2, 7, 8}, ["3x5x13"] = {3, 5, 13, 3.8, 1.4, 8, 10},
        ["3x6.5x16"] = {3, 6.5, 16, 5.3, 1.4, 10, 12}, ["4x6.5x16"] = {4, 6.5, 16, 5, 1.8, 12, 14}, ["4x7.5x19"] = {4, 7.5, 19, 6, 1.8, 14, 16},
        ["5x6.5x16"] = {5, 6.5, 16, 4.5, 2.3, 16, 18}, ["5x7.5x19"] = {5, 7.5, 19, 5.5, 2.3, 18, 20}, ["5x9x22"] = {5, 9, 22, 7, 2.3, 20, 22},
        ["6x9x22"] = {6, 9, 22, 6.5, 2.8, 22, 25}, ["6x10x25"] = {6, 10, 25, 7.5, 2.8, 25, 28}, ["8x11x28"] = {8, 11, 28, 8, 3.3, 28, 32},
        ["10x13x32"] = {10, 13, 32, 10, 3.3, 32, 38},
    },
    order = function(a, b) return a[6] < b[6] end,
    size_text = function(_, row) return n(row[1]) .. " x " .. n(row[2]) .. " x " .. n(row[3]) end,
    draw = function(s, row, _, _, view)
        local b, h, r = row[1], row[2], row[3] / 2
        local half = math.sqrt(r * r - (h - r) ^ 2)
        if view == "Top" then
            s:rectangle(-half, -b / 2, half, b / 2)
            s:line(-half - 2, 0, half + 2, 0, "center")
            return
        end
        -- Its flat top at y = 0, the round side in the shaft.
        s:poly({{-half, 0}, {half, 0}}, {closed = true, bulges = {0, -(h - 0) / half}})
        s:line(0, 2, 0, -h - 2, "center")
    end,
    own = function(row)
        return {KEYWAY = n(row[1]) .. " N9/JS9, depth " .. n(row[4]) .. " in the shaft, " .. n(row[5]) .. " in the hub",
                SHAFT = n(row[6]) .. " - " .. n(row[7])}
    end,
}

more.ORing = {
    standard = "ISO 3601", name = "O-ring", material = "NBR 70", start = "3.55", label = "Inside diameter",
    -- The sizes are the sections; the length is the inside diameter.
    table = {["1.8"] = {1.8}, ["2.65"] = {2.65}, ["3.55"] = {3.55}, ["5.3"] = {5.3}, ["7"] = {7}},
    range = function() return 1.8, 700 end,
    lengths = "any", first = 30,
    size_text = function(size, _, length) return n(length) .. " x " .. size end,
    draw = function(s, row, _, length, view)
        local r, inner = row[1] / 2, length / 2
        if view == "Top" then
            s:circle(0, 0, inner)
            s:circle(0, 0, inner + 2 * r)
            return inner + 2 * r
        end
        for _, y in ipairs({inner + r, -inner - r}) do -- cut through its axis
            local disk = {}
            for i = 0, 31 do disk[#disk + 1] = {r * math.cos(i * math.pi / 16), y + r * math.sin(i * math.pi / 16)} end
            s:circle(0, y, r)
            s:hatch({disk}, math.max(0.05, r / 5), 0)
        end
        s:line(0, inner, 0, -inner)
        s:line(-r - 2, 0, r + 2, 0, "center")
    end,
}

-- Bearings of one bore and series share their outside measures, whatever rolls in them: the
-- tables are filled from the deep groove ones by standard_parts.lua.

-- Two rings cut through the axis, and what is between them. `ring` draws each: its points for the
-- upper half, turned over for the lower one.
local function halves(s, loops, hatch)
    for _, side in ipairs({1, -1}) do
        for i, loop in ipairs(loops) do
            local points = {}
            for k, p in ipairs(loop) do points[k] = {p[1], side * p[2]} end
            s:poly(points, {closed = true})
            s:hatch({points}, hatch, (i - 1) * math.pi / 2)
        end
    end
end

local function rings_from_above(s, bore, outside, low, high)
    s:circle(0, 0, outside / 2)
    s:circle(0, 0, bore / 2)
    s:circle(0, 0, high, "thin")
    s:circle(0, 0, low, "thin")
    s:circle(0, 0, (low + high) / 2, "center")
    return outside / 2
end

more.RollerBearing = {
    standard = "ISO 15", name = "Cylindrical roller bearing", material = "", start = "NU204", table = {}, from = "NU",
    draw = function(s, row, _, _, view)
        local ri, ro, b = row[1] / 2, row[2] / 2, row[3] / 2
        local gap = ro - ri
        local middle, roller = (ri + ro) / 2, 0.27 * gap -- half the roller's diameter
        local wide = math.min(0.62 * b, 1.1 * roller)
        if view == "Top" then return rings_from_above(s, row[1], row[2], middle - 0.6 * roller, middle + 0.6 * roller) end
        local track, rib = middle + roller, middle + 0.45 * roller
        halves(s, {
            {{-b, ro}, {b, ro}, {b, rib}, {wide, rib}, {wide, track}, {-wide, track}, {-wide, rib}, {-b, rib}},
            {{-b, ri}, {b, ri}, {b, middle - roller}, {-b, middle - roller}},
        }, 0.5)
        for _, side in ipairs({1, -1}) do
            s:rectangle(-wide, side * middle - roller, wide, side * middle + roller)
            s:line(-b - 2, side * middle, b + 2, side * middle, "center")
        end
        s:line(-b - 3, 0, b + 3, 0, "center")
    end,
}

more.AngularBearing = {
    standard = "ISO 15", name = "Angular contact ball bearing", material = "", start = "7204", table = {}, from = "7",
    draw = function(s, row, _, _, view)
        local ri, ro, b = row[1] / 2, row[2] / 2, row[3] / 2
        local middle, ball = (ri + ro) / 2, 0.3 * (ro - ri)
        if view == "Top" then return rings_from_above(s, row[1], row[2], middle - 0.6 * ball, middle + 0.6 * ball) end
        -- One shoulder of each ring is cut away, on opposite sides, so the ball carries at a slant.
        local tall, low = 0.45 * ball, 0.92 * ball
        local function groove(sign, right_shoulder, left_shoulder)
            local points = {}
            local from, to = math.asin(right_shoulder / ball), math.pi - math.asin(left_shoulder / ball)
            for i = 0, 14 do
                local a = from + (to - from) * i / 14
                points[#points + 1] = {ball * math.cos(a), middle + sign * ball * math.sin(a)}
            end
            return points
        end
        local outer = {{-b, ro}, {b, ro}, {b, middle + low}}
        for _, p in ipairs(groove(1, low, tall)) do outer[#outer + 1] = p end
        outer[#outer + 1] = {-b, middle + tall}
        local inner = {{-b, ri}, {b, ri}, {b, middle - tall}}
        for _, p in ipairs(groove(-1, tall, low)) do inner[#inner + 1] = p end
        inner[#inner + 1] = {-b, middle - low}
        halves(s, {outer, inner}, 0.5)
        for _, side in ipairs({1, -1}) do
            s:circle(0, side * middle, ball)
            local c, q = 1.35 * ball * math.sin(math.rad(40)), 1.35 * ball * math.cos(math.rad(40))
            s:line(-c, side * (middle + q), c, side * (middle - q), "center")
        end
        s:line(-b - 3, 0, b + 3, 0, "center")
    end,
}

more.ThrustBearing = {
    standard = "ISO 104", name = "Thrust ball bearing", material = "", start = "51104",
    -- Bore, outside diameter and height: single direction, dimension series 11 and 12.
    table = {
        ["51100"] = {10, 24, 9}, ["51101"] = {12, 26, 9}, ["51102"] = {15, 28, 9}, ["51103"] = {17, 30, 9}, ["51104"] = {20, 35, 10},
        ["51105"] = {25, 42, 11}, ["51106"] = {30, 47, 11}, ["51107"] = {35, 52, 12}, ["51108"] = {40, 60, 13}, ["51109"] = {45, 65, 14},
        ["51110"] = {50, 70, 14},
        ["51200"] = {10, 26, 11}, ["51201"] = {12, 28, 11}, ["51202"] = {15, 32, 12}, ["51203"] = {17, 35, 12}, ["51204"] = {20, 40, 14},
        ["51205"] = {25, 47, 15}, ["51206"] = {30, 52, 16}, ["51207"] = {35, 62, 18}, ["51208"] = {40, 68, 19}, ["51209"] = {45, 73, 20},
        ["51210"] = {50, 78, 22},
    },
    draw = function(s, row, _, _, view)
        local ri, ro, h = row[1] / 2, row[2] / 2, row[3]
        local middle, ball = (ri + ro) / 2, 0.3 * h
        if view == "Top" then
            s:circle(0, 0, ro)
            s:circle(0, 0, ri)
            return ro
        end
        -- Its two washers, each with a groove, and the ball between them; the axis is along x.
        local flat = 0.55 * ball -- from the ball's middle to the washer's face
        local reach = math.sqrt(ball * ball - flat * flat)
        local function washer(sign)
            local loop = {{h / 2 + sign * h / 2, ri}, {h / 2 + sign * h / 2, ro}, {h / 2 + sign * flat, ro}}
            local a0 = math.atan(reach, flat)
            for i = 0, 10 do
                local a = a0 - 2 * a0 * i / 10
                loop[#loop + 1] = {h / 2 + sign * ball * math.cos(a), middle + ball * math.sin(a)}
            end
            loop[#loop + 1] = {h / 2 + sign * flat, ri}
            return loop
        end
        halves(s, {washer(-1), washer(1)}, 0.5)
        for _, side in ipairs({1, -1}) do s:circle(h / 2, side * middle, ball) end
        s:line(-3, 0, h + 3, 0, "center")
    end,
}

return more
