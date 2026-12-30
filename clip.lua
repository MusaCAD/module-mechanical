-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- Cutting lines, arcs, circles, ellipses and polylines where they cross an outline. Everything is
-- taken apart into pieces: a line {ax, ay, bx, by} or an arc {cx, cy, r, from, turn}.

local clip = {}

local FULL = 2 * math.pi
local NEAR = 1e-7

local function bulge_arc(a, b, bulge)
    local dx, dy = b.x - a.x, b.y - a.y
    local k = (1 - bulge * bulge) / (4 * bulge)
    local cx, cy = (a.x + b.x) / 2 - k * dy, (a.y + b.y) / 2 + k * dx
    local r = math.sqrt((a.x - cx) ^ 2 + (a.y - cy) ^ 2)
    return {cx, cy, r, math.atan(a.y - cy, a.x - cx), 4 * math.atan(bulge)}
end

--- The pieces of an object's geometry; nil for a kind that cannot be cut.
function clip.pieces(g)
    local out = {}
    if g.kind == "line" then
        out[1] = {g.a.x, g.a.y, g.b.x, g.b.y}
    elseif g.kind == "circle" then
        out[1] = {g.center.x, g.center.y, g.radius, 0, FULL}
    elseif g.kind == "arc" then
        local turn = (g.to - g.from) % FULL
        out[1] = {g.center.x, g.center.y, g.radius, g.from, turn < 1e-12 and FULL or turn}
    elseif g.kind == "ellipse" then
        local turn = (g.to - g.from) % FULL
        if turn < 1e-12 then turn = FULL end
        local n = math.max(8, math.ceil(turn / FULL * 128))
        local mx, my, k = g.major.x, g.major.y, g.ratio
        local px, py
        for i = 0, n do
            local t = g.from + turn * i / n
            local x = g.center.x + mx * math.cos(t) - my * k * math.sin(t)
            local y = g.center.y + my * math.cos(t) + mx * k * math.sin(t)
            if px then out[#out + 1] = {px, py, x, y} end
            px, py = x, y
        end
    elseif g.kind == "polyline" then
        local n = #g.points
        for i = 1, g.closed and n or n - 1 do
            local a, b = g.points[i], g.points[i % n + 1]
            local bulge = g.bulges and g.bulges[i] or 0
            if math.abs(a.x - b.x) + math.abs(a.y - b.y) > 1e-12 then
                out[#out + 1] = math.abs(bulge) > 1e-9 and bulge_arc(a, b, bulge) or {a.x, a.y, b.x, b.y}
            end
        end
    else
        return nil
    end
    return out
end

--- The point of a piece at t, from 0 to 1.
function clip.at(p, t)
    if #p == 4 then return p[1] + (p[3] - p[1]) * t, p[2] + (p[4] - p[2]) * t end
    local a = p[4] + p[5] * t
    return p[1] + p[3] * math.cos(a), p[2] + p[3] * math.sin(a)
end

--- The part of a piece from t to u.
function clip.part(p, t, u)
    if #p == 4 then
        local ax, ay = clip.at(p, t)
        local bx, by = clip.at(p, u)
        return {ax, ay, bx, by}
    end
    return {p[1], p[2], p[3], p[4] + p[5] * t, p[5] * (u - t)}
end

function clip.length(p)
    if #p == 4 then return math.sqrt((p[3] - p[1]) ^ 2 + (p[4] - p[2]) ^ 2) end
    return p[3] * math.abs(p[5])
end

-- Where on a piece the point x, y is, or nil when it is not on it.
local function where(p, x, y)
    if #p == 4 then
        local dx, dy = p[3] - p[1], p[4] - p[2]
        local l2 = dx * dx + dy * dy
        local t = ((x - p[1]) * dx + (y - p[2]) * dy) / l2
        local slack = NEAR / math.sqrt(l2)
        if t < -slack or t > 1 + slack then return end
        t = math.max(0, math.min(1, t))
        return (p[1] + dx * t - x) ^ 2 + (p[2] + dy * t - y) ^ 2 < NEAR * NEAR and t or nil
    end
    if math.abs(math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2) - p[3]) > NEAR then return end
    local a = math.atan(y - p[2], x - p[1])
    local turned = p[5] > 0 and (a - p[4]) % FULL or (p[4] - a) % FULL
    local whole = math.abs(p[5])
    if turned > whole then
        if FULL - turned < NEAR / p[3] then return 0 end
        if turned - whole < NEAR / p[3] then return 1 end
        return
    end
    return turned / whole
end

-- The points two pieces may share: where their lines and circles cross, and the ends of `q`.
local function meetings(p, q)
    local out = {}
    local function add(x, y) out[#out + 1] = {x, y} end
    if #p == 4 and #q == 4 then
        local ax, ay, bx, by = p[3] - p[1], p[4] - p[2], q[3] - q[1], q[4] - q[2]
        local cross = ax * by - ay * bx
        if math.abs(cross) > 1e-12 * (math.abs(ax) + math.abs(ay)) * (math.abs(bx) + math.abs(by)) then
            local t = ((q[1] - p[1]) * by - (q[2] - p[2]) * bx) / cross
            add(p[1] + ax * t, p[2] + ay * t)
        end
    elseif #p == 5 and #q == 5 then
        local dx, dy = q[1] - p[1], q[2] - p[2]
        local d = math.sqrt(dx * dx + dy * dy)
        if d > 1e-12 then
            local a = (d * d + p[3] ^ 2 - q[3] ^ 2) / (2 * d)
            local h2 = p[3] ^ 2 - a * a
            if h2 > -NEAR * p[3] then
                local h = math.sqrt(math.max(0, h2))
                for _, side in ipairs({1, -1}) do
                    add(p[1] + (a * dx - side * h * dy) / d, p[2] + (a * dy + side * h * dx) / d)
                end
            end
        end
    else
        local l, c = p, q
        if #p == 5 then l, c = q, p end
        local dx, dy = l[3] - l[1], l[4] - l[2]
        local a = dx * dx + dy * dy
        local fx, fy = l[1] - c[1], l[2] - c[2]
        local b = fx * dx + fy * dy
        local disc = b * b - a * (fx * fx + fy * fy - c[3] ^ 2)
        if disc > -NEAR * a * c[3] then
            local root = math.sqrt(math.max(0, disc))
            for _, side in ipairs({1, -1}) do
                local t = (-b + side * root) / a
                add(l[1] + dx * t, l[2] + dy * t)
            end
        end
    end
    for t = 0, 1 do add(clip.at(q, t)) end
    return out
end

--- An outline to cut with, from the geometry of a circle or a closed polyline, or of an open one
--- that is taken as closed. nil when it is none.
function clip.region(g)
    if g.kind == "polyline" then
        if #g.points < 2 then return end
        g = {kind = "polyline", points = g.points, bulges = g.bulges, closed = true}
    elseif g.kind == "arc" or g.kind == "line" then
        return
    end
    local pieces = clip.pieces(g)
    if not pieces or #pieces == 0 then return end
    local region = {pieces = pieces, polygon = {}}
    local low, high = {math.huge, math.huge}, {-math.huge, -math.huge}
    for _, p in ipairs(pieces) do
        local n = #p == 4 and 1 or math.max(4, math.ceil(math.abs(p[5]) / FULL * 720))
        for i = 0, n - 1 do
            local x, y = clip.at(p, i / n)
            region.polygon[#region.polygon + 1] = {x, y}
            low[1], low[2] = math.min(low[1], x), math.min(low[2], y)
            high[1], high[2] = math.max(high[1], x), math.max(high[2], y)
        end
    end
    region.low, region.high = low, high
    if g.kind == "circle" then region.circle = {g.center.x, g.center.y, g.radius} end
    return region
end

--- "in", "out", or "on" for a point of the outline itself.
function clip.side(region, x, y)
    for _, q in ipairs(region.pieces) do
        if where(q, x, y) then return "on" end
    end
    if region.circle then
        local c = region.circle
        return (x - c[1]) ^ 2 + (y - c[2]) ^ 2 < c[3] ^ 2 and "in" or "out"
    end
    local inside, points = false, region.polygon
    local j = #points
    for i = 1, #points do
        local a, b = points[i], points[j]
        if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then inside = not inside end
        j = i
    end
    return inside and "in" or "out"
end

--- Cuts a piece at the outline. Gives its parts in order, each {piece, side}.
function clip.cut(p, region)
    local cuts, length = {0, 1}, clip.length(p)
    if length < 1e-12 then return {} end
    for _, q in ipairs(region.pieces) do
        for _, m in ipairs(meetings(p, q)) do
            local t = where(p, m[1], m[2])
            if t and where(q, m[1], m[2]) then cuts[#cuts + 1] = t end
        end
    end
    table.sort(cuts)
    local out, from = {}, 0
    for i = 2, #cuts do
        if (cuts[i] - from) * length > 10 * NEAR then
            local x, y = clip.at(p, (from + cuts[i]) / 2)
            local side, before = clip.side(region, x, y), out[#out]
            if before and before.side == side then before.to = cuts[i] -- it only touched the outline
            else out[#out + 1] = {side = side, from = from, to = cuts[i]} end
            from = cuts[i]
        end
    end
    for i, o in ipairs(out) do out[i] = {clip.part(p, o.from, o.to), o.side} end
    -- A circle begins somewhere: its first and last part can be one.
    if math.abs(p[5] or 0) > FULL - 1e-9 and #out > 1 and out[1][2] == out[#out][2] then
        local last = table.remove(out)
        out[1][1] = {p[1], p[2], p[3], last[1][4], last[1][5] + out[1][1][5]}
    end
    return out
end

--- Draws a piece into a drawing, scaled about 0, 0 after being moved. Gives the object.
function clip.draw(d, p, dx, dy, scale)
    dx, dy, scale = dx or 0, dy or 0, scale or 1
    local x, y = (p[1] + dx) * scale, (p[2] + dy) * scale
    if #p == 4 then return d:line({x, y}, {(p[3] + dx) * scale, (p[4] + dy) * scale}) end
    if math.abs(p[5]) > FULL - 1e-9 then return d:circle({x, y}, p[3] * scale) end
    local from, to = p[4], p[4] + p[5]
    if p[5] < 0 then from, to = to, from end
    return d:arc({x, y}, p[3] * scale, from, to)
end

--- Gives one object the layer, colour, linetype and lineweight of another.
function clip.same_look(d, new, old)
    local layer = old.layer
    pcall(d.add_layer, d, layer) -- the layer of the open drawing stays as it is
    for _, key in ipairs({"layer", "color", "linetype", "lineweight"}) do
        pcall(function() new[key] = old[key] end)
    end
    return new
end

return clip
