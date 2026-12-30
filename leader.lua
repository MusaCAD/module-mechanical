-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- Leaders with a filled arrow, for the symbols that point at something.

local leader = {}

--- A thin line from the arrow's tip at x1, y1 to x2, y2 in the sketch `s`, for lettering of height
--- `h`. The arrow is left out when there is no room for it. Gives the length.
function leader.draw(s, x1, y1, x2, y2, h)
    local dx, dy = x2 - x1, y2 - y1
    local length = math.sqrt(dx * dx + dy * dy)
    if length < 1e-9 then return 0 end
    if length <= h then
        s:line(x1, y1, x2, y2, "thin")
        return length
    end
    local neck = {x1 + dx / length * h, y1 + dy / length * h}
    s:poly({{x1, y1}, neck, {x2, y2}}, {widths = {{0, h / 3}, {0, 0}}, style = "thin"})
    return length
end

--- Asks for the point the leader goes to and the place of the symbol. Gives the first point and the
--- way to the second; without a leader the point is the place and the way is nil. nil when the
--- user stops.
function leader.ask(what, preview)
    local tip = ask.point("Specify " .. what .. ", or Enter for no leader")
    if not tip then
        local at = ask.point("Specify the place of the symbol", {preview = preview})
        return at
    end
    local at = ask.point("Specify the place of the symbol", {from = tip, preview = preview})
    if not at then return end
    return tip, {x = at.x - tip.x, y = at.y - tip.y}
end

return leader
