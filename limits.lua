-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- The ISO system of limits and fits (ISO 286-1), for sizes up to 500 mm. Values are in micrometres.

local limits = {}

local function numbers(text)
    local out = {}
    for word in text:gmatch("%S+") do out[#out + 1] = word == "-" and false or tonumber(word) end
    return out
end

-- The size steps: a size is in the first one it is not above. MAIN is for the grades and most
-- letters, FINE for those that grow faster.
local MAIN = numbers "3 6 10 18 30 50 80 120 180 250 315 400 500"
local FINE = numbers "3 6 10 14 18 24 30 40 50 65 80 100 120 140 160 180 200 225 250 280 315 355 400 450 500"
limits.steps = FINE

-- IT1 to IT18, a row for each main step.
local GRADES = {
    numbers "0.8 1.2 2 3 4 6 10 14 25 40 60 100 140 250 400 600 1000 1400",
    numbers "1 1.5 2.5 4 5 8 12 18 30 48 75 120 180 300 480 750 1200 1800",
    numbers "1 1.5 2.5 4 6 9 15 22 36 58 90 150 220 360 580 900 1500 2200",
    numbers "1.2 2 3 5 8 11 18 27 43 70 110 180 270 430 700 1100 1800 2700",
    numbers "1.5 2.5 4 6 9 13 21 33 52 84 130 210 330 520 840 1300 2100 3300",
    numbers "1.5 2.5 4 7 11 16 25 39 62 100 160 250 390 620 1000 1600 2500 3900",
    numbers "2 3 5 8 13 19 30 46 74 120 190 300 460 740 1200 1900 3000 4600",
    numbers "2.5 4 6 10 15 22 35 54 87 140 220 350 540 870 1400 2200 3500 5400",
    numbers "3.5 5 8 12 18 25 40 63 100 160 250 400 630 1000 1600 2500 4000 6300",
    numbers "4.5 7 10 14 20 29 46 72 115 185 290 460 720 1150 1850 2900 4600 7200",
    numbers "6 8 12 16 23 32 52 81 130 210 320 520 810 1300 2100 3200 5200 8100",
    numbers "7 9 13 18 25 36 57 89 140 230 360 570 890 1400 2300 3600 5700 8900",
    numbers "8 10 15 20 27 40 63 97 155 250 400 630 970 1550 2500 4000 6300 9700",
}

-- How far a shaft's nearer limit is from the size: below it for a to h, above it for k to zc.
local BELOW = {
    a = numbers "270 270 280 290 290 300 300 310 320 340 360 380 410 460 520 580 660 740 820 920 1050 1200 1350 1500 1650",
    b = numbers "140 140 150 150 150 160 160 170 180 190 200 220 240 260 280 310 340 380 420 480 540 600 680 760 840",
    c = numbers "60 70 80 95 95 110 110 120 130 140 150 170 180 200 210 230 240 260 280 300 330 360 400 440 480",
    cd = numbers "34 46 56", ef = numbers "10 14 18", fg = numbers "4 6 8",
    d = numbers "20 30 40 50 65 80 100 120 145 170 190 210 230",
    e = numbers "14 20 25 32 40 50 60 72 85 100 110 125 135",
    f = numbers "6 10 13 16 20 25 30 36 43 50 56 62 68",
    g = numbers "2 4 5 6 7 9 10 12 14 15 17 18 20",
    h = numbers "0 0 0 0 0 0 0 0 0 0 0 0 0",
}
local ABOVE = {
    k = numbers "0 1 1 1 2 2 2 3 3 4 4 4 5",
    m = numbers "2 4 6 7 8 9 11 13 15 17 20 21 23",
    n = numbers "4 8 10 12 15 17 20 23 27 31 34 37 40",
    p = numbers "6 12 15 18 22 26 32 37 43 50 56 62 68",
    r = numbers "10 15 19 23 23 28 28 34 34 41 43 51 54 63 65 68 77 80 84 94 98 108 114 126 132",
    s = numbers "14 19 23 28 28 35 35 43 43 53 59 71 79 92 100 108 122 130 140 158 170 190 208 232 252",
    t = numbers "- - - - - - 41 48 54 66 75 91 104 122 134 146 166 180 196 218 240 268 294 330 360",
    u = numbers "18 23 28 33 33 41 48 60 70 87 102 124 144 170 190 210 236 258 284 315 350 390 435 490 540",
    v = numbers "- - - - 39 47 55 68 81 102 120 146 172 202 228 252 284 310 340 385 425 475 530 595 660",
    x = numbers "20 28 34 40 45 54 64 80 97 122 146 178 210 248 280 310 350 385 425 475 525 590 660 740 820",
    y = numbers "- - - - - 63 75 94 114 144 174 214 254 300 340 380 425 470 520 580 650 730 820 920 1000",
    z = numbers "26 35 42 50 60 73 88 112 136 172 210 258 310 365 415 465 520 575 640 710 790 900 1000 1100 1250",
    za = numbers "32 42 52 64 77 98 118 148 180 226 274 335 400 470 535 600 670 740 820 920 1000 1150 1300 1450 1600",
    zb = numbers "40 50 67 90 108 136 160 200 242 300 360 445 525 620 700 780 880 960 1050 1200 1300 1500 1650 1850 2100",
    zc = numbers "60 80 97 130 150 188 218 274 325 405 480 585 690 800 900 1000 1150 1250 1350 1550 1700 1900 2100 2400 2600",
}
-- j and J lie on both sides of the size: a shaft's lower and a hole's upper limit, by grade.
local SHAFT_J = {
    [5] = numbers "2 2 2 3 4 5 7 9 11 13 16 18 20", [6] = numbers "2 2 2 3 4 5 7 9 11 13 16 18 20",
    [7] = numbers "4 4 5 6 8 10 12 15 18 21 26 28 32", [8] = numbers "6",
}
local HOLE_J = {
    [6] = numbers "2 5 5 6 8 10 13 16 18 22 25 29 33", [7] = numbers "4 6 8 10 12 14 18 22 26 30 36 39 43",
    [8] = numbers "6 10 12 15 20 24 28 34 41 47 55 60 66",
}
-- What holes K to ZC of the finer grades get back, by grade.
local DELTA = {
    [3] = numbers "0 1 1 1 1.5 1.5 2 2 3 3 4 4 5", [4] = numbers "0 1.5 1.5 2 2 3 3 4 4 4 4 5 5",
    [5] = numbers "0 1 2 3 3 4 5 5 6 6 7 7 7", [6] = numbers "0 3 3 3 4 5 6 7 7 9 9 11 13",
    [7] = numbers "0 4 6 7 8 9 11 13 15 17 20 21 23", [8] = numbers "0 6 7 9 12 14 16 19 23 26 29 32 34",
}

local function step(size, steps)
    for i, top in ipairs(steps) do
        if size <= top then return i end
    end
end
local function at(row, size) return row[step(size, #row == #FINE and FINE or MAIN)] end

--- The width of a grade: IT7 of 25 mm is 21.
function limits.grade(grade, size) return GRADES[step(size, MAIN)][grade] end

--- "H7" as its letters and its number; nil when it is not a tolerance class.
function limits.parse(class)
    local letters, grade = tostring(class):match("^%s*(%a%a?)(%d%d?)%s*$")
    grade = tonumber(grade)
    if not letters or grade < 1 or grade > 18 then return end
    local low = letters:lower()
    if letters ~= low and letters ~= letters:upper() then return end
    if not (BELOW[low] or ABOVE[low] or low == "j" or low == "js") then return end
    return letters, grade
end

--- The upper and the lower deviation of a class at a size: 21, 0 for H7 at 25 mm. nil and the
--- reason when the standard has none.
function limits.deviations(class, size)
    local letters, grade = limits.parse(class)
    if not letters then return nil, "\"" .. tostring(class) .. "\" is not a tolerance class, such as H7 or g6." end
    if not (size > 0 and size <= 500) then return nil, "The tables are for sizes up to 500 mm." end
    local letter, hole = letters:lower(), letters ~= letters:lower()
    local width = limits.grade(grade, size)
    local none = "There is no " .. class .. " for this size."
    if size <= 1 and (letter == "a" or letter == "b" or grade > 13 or (hole and letter == "n" and grade > 8)) then return nil, none end
    if letter == "js" then return width / 2, -width / 2 end
    if letter == "j" then
        local row = (hole and HOLE_J or SHAFT_J)[grade]
        local v = row and at(row, size)
        if not v then return nil, none end
        if hole then return v, v - width end
        return width - v, -v
    end
    if BELOW[letter] then
        local v = at(BELOW[letter], size)
        if not v then return nil, none end
        if hole then return v + width, v end
        return -v, -v - width
    end
    local v = at(ABOVE[letter], size)
    if not v then return nil, none end
    if not hole then
        if letter == "k" and (grade < 4 or grade > 7) then v = 0 end
        return v + width, v
    end
    -- Holes K to ZC.
    if letter == "k" and grade > 8 and size > 3 then return nil, none end
    if letter == "n" and grade > 8 and size > 3 then return 0, -width end
    local upper = -v
    if grade <= ((letter == "k" or letter == "m" or letter == "n") and 8 or 7) then
        if not DELTA[grade] then return nil, none end
        upper = upper + at(DELTA[grade], size)
        if letter == "m" and grade == 6 and size > 250 and size <= 315 then upper = -9 end
    end
    return upper, upper - width
end

--- 21 as "+0.021", 0 as "0".
function limits.text(micrometres)
    if micrometres == 0 then return "0" end
    local s = string.format("%+.4f", micrometres / 1000)
    return (s:gsub("0$", ""))
end

return limits
