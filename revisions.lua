-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- REVISIONLIST: the changes of a drawing in a table that grows upwards, over the title block, and
-- the marks at the places that changed.

local grid = require "grid"
local items = require "items"
local sketch = require "sketch"

local COLUMNS = {
    {tag = "REV", heading = "Rev."}, {tag = "CHANGE", heading = "Change"}, {tag = "DATE", heading = "Date"}, {tag = "BY", heading = "By"},
}
local last = {by = "", mark = "Triangle", height = 2.5}

--- The rows of a list from its values.
local function rows_of(values)
    local rows = {}
    for i = 1, math.floor(tonumber(values.ROWS) or 0) do
        local row = {}
        for _, c in ipairs(COLUMNS) do row[c.tag] = values[c.tag .. "_" .. i] or "" end
        rows[i] = row
    end
    return rows
end

--- The revision after this one: B after A, AA after Z, 3 after 2.
local function after(rev)
    rev = items.plain(rev)
    if rev:match("^%d+$") then return string.format("%0" .. #rev .. "d", tonumber(rev) + 1) end
    if not rev:match("^%u+$") then return "" end
    local out, carry = "", 1
    for i = #rev, 1, -1 do
        local n = rev:byte(i) - 65 + carry
        carry = n // 26
        out = string.char(65 + n % 26) .. out
    end
    return carry > 0 and "A" .. out or out
end

local function draw(rows, height) return (grid.draw(COLUMNS, rows, height, {grows = "Up"})) end

local function mark(rev, shape, h)
    local s = sketch.new()
    local half = math.max(cad.text_width(rev, h) / 2 + 0.3 * h, 0.8 * h)
    if shape == "Triangle" then
        local side = (half + 0.5 * h / math.sqrt(3) + 0.35 * h) * 2
        local tall = side * math.sqrt(3) / 2
        s:poly({{-side / 2, -0.8 * h}, {side / 2, -0.8 * h}, {0, tall - 0.8 * h}}, {closed = true, style = "thin"})
    else
        s:circle(0, 0, math.sqrt(half * half + 0.25 * h * h), "thin")
    end
    s:value("REV", rev, 0, 0, h, {align = "middle", prompt = "Revision"})
    return s
end

return function()
    local drawing = cad.current()
    local old
    for _, r in ipairs(drawing:references("REVISIONLIST_*")) do
        if r.space == drawing:space() and r:attributes().ROWS then old = r break end
    end
    local values = old and old:attributes() or {}
    local rows = rows_of(values)
    local v = ask.form("Revision", {
        {key = "rev", label = "Revision", default = #rows > 0 and after(rows[#rows].REV) or "A"},
        {key = "change", label = "What changed", default = ""},
        {key = "date", label = "Date", default = cad.today and cad.today() or ""},
        {key = "by", label = "By", default = last.by},
        {key = "mark", label = "Mark on the drawing", type = "choice", choices = {"Triangle", "Circle"}, default = last.mark},
        {key = "height", label = "Text height", type = "number", default = tonumber(values.HEIGHT) or last.height},
    }, function(form)
        local all = rows_of(values)
        all[#all + 1] = {REV = form.rev, CHANGE = form.change, DATE = form.date, BY = form.by}
        return draw(all, form.height):drawing("REVISIONLIST")
    end)
    if not v then return end
    local rev = items.plain(v.rev)
    if rev == "" then cad.echo("A revision needs a letter or a number.") return end
    if not (v.height > 0 and v.height < 1e6) then cad.echo("The text height must be more than 0.") return end
    for _, row in ipairs(rows) do
        if items.plain(row.REV) == rev then cad.echo("Revision " .. rev .. " is in the list already.") return end
    end
    rows[#rows + 1] = {REV = rev, CHANGE = items.plain(v.change), DATE = items.plain(v.date), BY = items.plain(v.by)}
    last = {by = items.plain(v.by), mark = v.mark, height = v.height}
    if old then
        cad.erase({old})
        cad.place(draw(rows, v.height):drawing("REVISIONLIST", {angle = old.angle, scale = old.scale_factor}), old.position)
    else
        local d = draw(rows, v.height):drawing("REVISIONLIST")
        local at = ask.point("Specify the lower right corner of the list", {preview = d})
        if not at then return end
        cad.place(d, at)
    end
    while true do
        local d = mark(rev, v.mark, v.height):drawing("REVISION")
        local at = ask.point("Specify a place that changed, or Enter to end", {preview = d})
        if not at then break end
        cad.place(d, at)
    end
    cad.echo("Revision " .. rev .. " is in the list. Double-click the title block to give it the same revision.")
end
