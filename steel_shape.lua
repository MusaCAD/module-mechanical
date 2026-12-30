-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- STEELSHAPE: rolled beams, channels, angles, tubes and bars, in section with their fillets, or
-- from the side or from above at any length. The area, the mass and the second moments of area are
-- calculated from the outline as it is drawn.

local items = require "items"
local session = require "session"
local sketch = require "sketch"
local n = items.number

local steel = {}

steel.FAMILIES = {"IPE", "HEA", "HEB", "MB", "MC", "Angle", "Box", "Tube", "Flat", "Round", "Square"}

-- EN 10365 beams with parallel flanges: height, width, web, flange and root radius.
local BEAMS = {
    IPE = {
        [80] = {80, 46, 3.8, 5.2, 5}, [100] = {100, 55, 4.1, 5.7, 7}, [120] = {120, 64, 4.4, 6.3, 7}, [140] = {140, 73, 4.7, 6.9, 7},
        [160] = {160, 82, 5, 7.4, 9}, [180] = {180, 91, 5.3, 8, 9}, [200] = {200, 100, 5.6, 8.5, 12}, [220] = {220, 110, 5.9, 9.2, 12},
        [240] = {240, 120, 6.2, 9.8, 15}, [270] = {270, 135, 6.6, 10.2, 15}, [300] = {300, 150, 7.1, 10.7, 15}, [330] = {330, 160, 7.5, 11.5, 18},
        [360] = {360, 170, 8, 12.7, 18}, [400] = {400, 180, 8.6, 13.5, 21}, [450] = {450, 190, 9.4, 14.6, 21}, [500] = {500, 200, 10.2, 16, 21},
        [550] = {550, 210, 11.1, 17.2, 24}, [600] = {600, 220, 12, 19, 24},
    },
    HEA = {
        [100] = {96, 100, 5, 8, 12}, [120] = {114, 120, 5, 8, 12}, [140] = {133, 140, 5.5, 8.5, 12}, [160] = {152, 160, 6, 9, 15},
        [180] = {171, 180, 6, 9.5, 15}, [200] = {190, 200, 6.5, 10, 18}, [220] = {210, 220, 7, 11, 18}, [240] = {230, 240, 7.5, 12, 21},
        [260] = {250, 260, 7.5, 12.5, 24}, [280] = {270, 280, 8, 13, 24}, [300] = {290, 300, 8.5, 14, 27}, [320] = {310, 300, 9, 15.5, 27},
        [340] = {330, 300, 9.5, 16.5, 27}, [360] = {350, 300, 10, 17.5, 27}, [400] = {390, 300, 11, 19, 27}, [450] = {440, 300, 11.5, 21, 27},
        [500] = {490, 300, 12, 23, 27}, [550] = {540, 300, 12.5, 24, 27}, [600] = {590, 300, 13, 25, 27},
    },
    HEB = {
        [100] = {100, 100, 6, 10, 12}, [120] = {120, 120, 6.5, 11, 12}, [140] = {140, 140, 7, 12, 12}, [160] = {160, 160, 8, 13, 15},
        [180] = {180, 180, 8.5, 14, 15}, [200] = {200, 200, 9, 15, 18}, [220] = {220, 220, 9.5, 16, 18}, [240] = {240, 240, 10, 17, 21},
        [260] = {260, 260, 10, 17.5, 24}, [280] = {280, 280, 10.5, 18, 24}, [300] = {300, 300, 11, 19, 27}, [320] = {320, 300, 11.5, 20.5, 27},
        [340] = {340, 300, 12, 21.5, 27}, [360] = {360, 300, 12.5, 22.5, 27}, [400] = {400, 300, 13.5, 24, 27}, [450] = {450, 300, 14, 26, 27},
        [500] = {500, 300, 14.5, 28, 27}, [550] = {550, 300, 15, 29, 27}, [600] = {600, 300, 15.5, 30, 27},
    },
    -- IS 808 beams and channels: height, width, web, mean flange, root radius and toe radius. Their
    -- flanges get thinner outwards: 8 degrees on a beam, 6 on a channel.
    MB = {
        [100] = {100, 50, 4.7, 7, 9, 4.5}, [125] = {125, 70, 5, 8, 9, 4.5}, [150] = {150, 75, 5, 8, 9, 4.5}, [175] = {175, 85, 5.8, 9, 10, 5},
        [200] = {200, 100, 5.7, 10, 11, 5.5}, [225] = {225, 110, 6.5, 11.8, 12, 6}, [250] = {250, 125, 6.9, 12.5, 13, 6.5},
        [300] = {300, 140, 7.7, 13.1, 14, 7}, [350] = {350, 140, 8.1, 14.2, 14, 7}, [400] = {400, 140, 8.9, 16, 14, 7},
        [450] = {450, 150, 9.4, 17.4, 15, 7.5}, [500] = {500, 180, 10.2, 17.2, 17, 8.5}, [550] = {550, 190, 11.2, 19.3, 18, 9},
        [600] = {600, 210, 12, 20.8, 20, 10},
    },
    MC = {
        [75] = {75, 40, 4.8, 7.5, 8.5, 2.4}, [100] = {100, 50, 5, 7.7, 9, 2.4}, [125] = {125, 65, 5.3, 8.2, 9.5, 2.4},
        [150] = {150, 75, 5.7, 9, 10, 2.4}, [175] = {175, 75, 6, 10.2, 10.5, 3.2}, [200] = {200, 75, 6.2, 11.4, 11, 3.2},
        [225] = {225, 80, 6.5, 12.4, 12, 3.2}, [250] = {250, 80, 7.2, 14.1, 12, 3.2}, [300] = {300, 90, 7.8, 13.6, 13, 3.2},
        [350] = {350, 100, 8.3, 13.5, 14, 4.8}, [400] = {400, 100, 8.8, 15.3, 15, 4.8},
    },
}
local STANDARD = {IPE = "EN 10365", HEA = "EN 10365", HEB = "EN 10365", MB = "IS 808", MC = "IS 808"}
-- The other families are typed: how, what to begin with, and how many numbers.
local TYPED = {
    Angle = {"Legs x thickness", "50x50x5", 3}, Box = {"Height x width x thickness", "100x50x4", 3}, Tube = {"Diameter x thickness", "60.3x3.2", 2},
    Flat = {"Width x thickness", "100x10", 2}, Round = {"Diameter", "30", 1}, Square = {"Side", "30", 1},
}
-- The root radius of an angle up to a leg length.
local ANGLE_ROOT = {{20, 4}, {25, 4.5}, {35, 5}, {45, 5.5}, {50, 6}, {65, 6.5}, {75, 7}, {80, 8}, {100, 8.5}, {130, 10}, {150, 12}, {math.huge, 15}}

--- The names of a family's sizes, small first; nil when its size is typed.
function steel.sizes(family)
    if not BEAMS[family] then return end
    local list = {}
    for size in pairs(BEAMS[family]) do list[#list + 1] = size end
    table.sort(list)
    for i, size in ipairs(list) do list[i] = family .. n(size) end
    return list
end

--- The measures of a shape; nil and why when it is none.
function steel.measures(family, text)
    if BEAMS[family] then
        local row = BEAMS[family][tonumber(tostring(text):match("%d+$"))]
        if not row then return nil, tostring(text) .. " is not one of these shapes." end
        return row
    end
    local out = {}
    for number in items.plain(text):gsub(",", "."):gmatch("[^xX*%s]+") do
        out[#out + 1] = tonumber(number) or -1
    end
    local want = TYPED[family]
    if family == "Angle" and #out == 2 then out = {out[1], out[1], out[2]} end
    if family == "Box" and #out == 2 then out = {out[1], out[1], out[2]} end
    for _, x in ipairs(out) do if not (x > 0 and x < 1e5) then out = {} break end end
    if #out ~= want[3] then return nil, "\"" .. items.plain(text) .. "\" is not a size: type " .. want[1]:lower() .. ", such as " .. want[2] .. "." end
    local thick = out[#out]
    if (family == "Angle" and thick >= math.min(out[1], out[2]) / 2) or (family == "Box" and 4 * thick > math.min(out[1], out[2])) or
        (family == "Tube" and 2 * thick >= out[1]) then
        return nil, "The wall is too thick for this size."
    end
    return out
end

-- A closed outline with round corners, from corners {x, y, radius}: its points and bulges.
local function rounded(corners)
    local points, bulges = {}, {}
    for i, c in ipairs(corners) do
        local r = c[3] or 0
        if r <= 0 then
            points[#points + 1], bulges[#bulges + 1] = {c[1], c[2]}, 0
        else
            local a, b = corners[(i - 2) % #corners + 1], corners[i % #corners + 1]
            local ux, uy, vx, vy = a[1] - c[1], a[2] - c[2], b[1] - c[1], b[2] - c[2]
            local lu, lv = math.sqrt(ux * ux + uy * uy), math.sqrt(vx * vx + vy * vy)
            ux, uy, vx, vy = ux / lu, uy / lu, vx / lv, vy / lv
            local turn = math.pi - math.acos(math.max(-1, math.min(1, ux * vx + uy * vy)))
            local cut = r * math.tan(turn / 2)
            local left = -ux * vy + uy * vx > 0 and 1 or -1 -- the way the outline turns
            points[#points + 1], bulges[#bulges + 1] = {c[1] + ux * cut, c[2] + uy * cut}, left * math.tan(turn / 4)
            points[#points + 1], bulges[#bulges + 1] = {c[1] + vx * cut, c[2] + vy * cut}, 0
        end
    end
    return {points = points, bulges = bulges}
end

-- The same outline as straight pieces, for hatching and measuring.
local function flat(outline)
    local out = {}
    for i, a in ipairs(outline.points) do
        local b, bulge = outline.points[i % #outline.points + 1], outline.bulges[i]
        out[#out + 1] = a
        if math.abs(bulge) > 1e-9 then
            local k = (1 - bulge * bulge) / (4 * bulge)
            local cx, cy = (a[1] + b[1]) / 2 - k * (b[2] - a[2]), (a[2] + b[2]) / 2 + k * (b[1] - a[1])
            local r, from, turn = math.sqrt((a[1] - cx) ^ 2 + (a[2] - cy) ^ 2), math.atan(a[2] - cy, a[1] - cx), 4 * math.atan(bulge)
            local steps = math.max(2, math.ceil(math.abs(turn) / 0.1))
            for k2 = 1, steps - 1 do
                local t = from + turn * k2 / steps
                out[#out + 1] = {cx + r * math.cos(t), cy + r * math.sin(t)}
            end
        end
    end
    return out
end

local function circle(r)
    return {points = {{r, 0}, {-r, 0}}, bulges = {1, 1}}
end

--- The outlines of the section: the outside, and the inside of a hollow one.
function steel.section(family, m)
    if family == "Round" then return {circle(m[1] / 2)} end
    if family == "Tube" then return {circle(m[1] / 2), circle(m[1] / 2 - m[2])} end
    if family == "Flat" or family == "Square" then
        local x, y = m[1] / 2, (m[2] or m[1]) / 2
        return {rounded({{-x, -y}, {x, -y}, {x, y}, {-x, y}})}
    end
    if family == "Box" then -- cold formed: twice the wall outside the corner
        local x, y, t = m[2] / 2, m[1] / 2, m[3]
        return {rounded({{-x, -y, 2 * t}, {x, -y, 2 * t}, {x, y, 2 * t}, {-x, y, 2 * t}}),
                rounded({{t - x, t - y, t}, {x - t, t - y, t}, {x - t, y - t, t}, {t - x, y - t, t}})}
    end
    if family == "Angle" then
        local a, b, t = m[1], m[2], m[3]
        local root = 15
        for _, row in ipairs(ANGLE_ROOT) do if math.max(a, b) <= row[1] then root = row[2] break end end
        root = math.min(root, 0.8 * (math.min(a, b) - t))
        local toe = math.min(math.max(a, b) >= 110 and 4.8 or root / 2, 0.9 * t)
        return {rounded({{0, 0}, {b, 0}, {b, t, toe}, {t, t, root}, {t, a, toe}, {0, a}})}
    end
    local h, w, web, flange, root, toe = m[1] / 2, m[2], m[3], m[4], m[5], m[6]
    if family == "MC" then
        local lean = math.tan(math.rad(6))
        local mean = web + (w - web) / 2 -- the flange has its thickness here
        local function thick(x) return flange + (mean - x) * lean end
        return {rounded({{0, -h}, {w, -h}, {w, -h + thick(w), toe}, {web, -h + thick(web), root}, {web, h - thick(web), root},
                         {w, h - thick(w), toe}, {w, h}, {0, h}})}
    end
    local half, x = w / 2, web / 2
    local lean = family == "MB" and math.tan(math.rad(8)) or 0
    local mean = x + (half - x) / 2
    local function thick(at) return flange + (mean - at) * lean end
    local tip, foot, r = thick(half), thick(x), toe or 0
    return {rounded({{-half, -h}, {half, -h}, {half, -h + tip, r}, {x, -h + foot, root}, {x, h - foot, root}, {half, h - tip, r}, {half, h},
                     {-half, h}, {-half, h - tip, r}, {-x, h - foot, root}, {-x, -h + foot, root}, {-half, -h + tip, r}})}
end

--- Area (mm2), centroid, second moments about it (mm4) and mass (kg/m) of outlines.
function steel.properties(outlines)
    local area, sx, sy, xx, yy = 0, 0, 0, 0, 0
    for i, outline in ipairs(outlines) do
        local points, a, mx, my, ix, iy = flat(outline), 0, 0, 0, 0, 0
        for k, p in ipairs(points) do
            local q = points[k % #points + 1]
            local c = p[1] * q[2] - q[1] * p[2]
            a, mx, my = a + c / 2, mx + (p[1] + q[1]) * c / 6, my + (p[2] + q[2]) * c / 6
            ix = ix + (p[2] ^ 2 + p[2] * q[2] + q[2] ^ 2) * c / 12
            iy = iy + (p[1] ^ 2 + p[1] * q[1] + q[1] ^ 2) * c / 12
        end
        local sign = (a < 0 and -1 or 1) * (i > 1 and -1 or 1)
        area, sx, sy, xx, yy = area + sign * a, sx + sign * mx, sy + sign * my, xx + sign * ix, yy + sign * iy
    end
    local cx, cy = sx / area, sy / area
    return {area = area, x = cx, y = cy, Ix = xx - area * cy * cy, Iy = yy - area * cx * cx, mass = area * 7.85e-3}
end

local function name_of(family, size, m)
    if BEAMS[family] then return family .. " " .. n(tonumber(tostring(size):match("%d+$"))) end
    local list = {}
    for i, x in ipairs(m) do list[i] = n(x) end
    return (family == "Angle" and "L " or family == "Box" and "RHS " or family == "Tube" and "CHS " or family .. " ") .. table.concat(list, " x ")
end

--- The shape as a sketch: the section about its middle (an angle and a channel from their back), or
--- the view with its left end at x = 0.
function steel.sketch(family, v)
    local m, why = steel.measures(family, v.size)
    if not m then error(why, 0) end
    local s, outlines = sketch.new(), steel.section(family, m)
    local p = steel.properties(outlines)
    local low, high = {math.huge, math.huge}, {-math.huge, -math.huge}
    for _, q in ipairs(flat(outlines[1])) do
        for i = 1, 2 do low[i], high[i] = math.min(low[i], q[i]), math.max(high[i], q[i]) end
    end
    if v.view == "Section" then
        local loops = {}
        for i, o in ipairs(outlines) do
            if family == "Round" or family == "Tube" then s:circle(0, 0, o.points[1][1])
            else s:poly(o.points, {closed = true, bulges = o.bulges}) end
            loops[i] = flat(o)
        end
        s:hatch(loops, math.max(0.1, math.min(high[1] - low[1], high[2] - low[2]) / 40), 0)
        local over = 0.05 * math.max(high[1] - low[1], high[2] - low[2]) + 1
        s:line(low[1] - over, p.y, high[1] + over, p.y, "center")
        s:line(p.x, low[2] - over, p.x, high[2] + over, "center")
    else
        if not (v.length > 0) then error("The length must be more than 0.", 0) end
        local axis = v.view == "Front" and 2 or 1 -- the front shows the height, the top the width
        s:rectangle(0, low[axis], v.length, high[axis])
        local function edge(at, style) s:line(0, at, v.length, at, style) end
        local t = m[#m]
        if BEAMS[family] then
            if axis == 2 then edge(high[2] - m[4]) edge(low[2] + m[4])
            elseif family == "MC" then edge(m[3], "hidden")
            else edge(m[3] / 2, "hidden") edge(-m[3] / 2, "hidden") end
        elseif family == "Angle" then edge(t)
        elseif family == "Box" or family == "Tube" then edge(high[axis] - t, "hidden") edge(low[axis] + t, "hidden") end
        if family ~= "Angle" and not (family == "MC" and axis == 1) then
            s:line(-2, (low[axis] + high[axis]) / 2, v.length + 2, (low[axis] + high[axis]) / 2, "center")
        end
    end
    local name = name_of(family, v.size, m)
    s:hidden("NAME", name .. (v.length > 0 and " x " .. n(v.length) or ""))
    s:hidden("STANDARD", STANDARD[family] and STANDARD[family] .. " - " .. name or "")
    s:hidden("MATERIAL", v.material or "")
    s:hidden("LENGTH", n(v.length))
    s:hidden("MASS", string.format("%.2f", p.mass * v.length / 1000))
    return s, p, name
end

local last = {family = "IPE", view = "Section", length = 1000, material = "S235JR", angle = 0, sizes = {}}

function steel.command()
    local function fields(v, key)
        local family = v.family
        local sizes = steel.sizes(family)
        return {
            sizes and {key = "size", label = "Size", type = "choice", choices = sizes, default = last.sizes[family] or family .. "200"}
                or {key = "size", label = TYPED[family][1], default = last.sizes[family] or TYPED[family][2], fresh = key == "family"},
            {key = "view", label = "View", type = "choice", choices = {"Section", "Front", "Top"}, default = last.view},
            {key = "length", label = "Length", type = "number", default = last.length},
            {key = "material", label = "Material", default = last.material},
            {key = "angle", label = "Angle", type = "number", default = last.angle},
        }
    end
    local function words(v, p, name)
        return string.format("%s: area %.4g cm2, %.4g kg/m, %.4g kg for this length, Ix %.4g cm4, Iy %.4g cm4.", name, p.area / 100, p.mass,
                             p.mass * v.length / 1000, p.Ix / 1e4, p.Iy / 1e4)
    end
    local function drawing(values)
        local s, p, name = steel.sketch(values.family, values)
        return s:drawing("PART_" .. name:gsub("[^%w.]", "") .. "_" .. values.view, {angle = math.rad(values.angle)}), words(values, p, name)
    end
    local v = session.form("Steel Shape", {{key = "family", label = "Shape", choices = steel.FAMILIES, default = last.family}}, fields, drawing)
    if not v then return end
    local family = v.family
    local m, why = steel.measures(family, v.size)
    if not m then cad.echo(why) return end
    if not (v.length > 0) then cad.echo("The length must be more than 0.") return end
    last.sizes[family] = v.size
    last.family, last.view, last.length, last.material, last.angle = family, v.view, v.length, v.material, v.angle
    local d, said = drawing(v)
    local at = ask.point("Specify the insertion point", {preview = d})
    if not at then return end
    cad.place(d, at)
    cad.echo(said)
end

return steel
