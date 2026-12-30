-- SPDX-License-Identifier: LGPL-3.0-or-later
-- Copyright (C) 2026 Pranay Kiran

-- STANDARDPART: bolts, screws, nuts and washers with their sizes from the ISO standards, seen from
-- the side or from above. Each part is one block whose hidden values say what it is, so BALLOON
-- fills in the name and PARTSLIST counts it.

local items = require "items"
local more = require "more_parts"
local session = require "session"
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
-- ISO 10642: head diameter dk (the sharp edge of the 90 degree cone), head height k, socket across
-- flats s, thread length b, the lengths from and to, and the longest one threaded all the way. The
-- length is measured from the top of the head. The socket is drawn about 0.6 k deep.
local COUNTERSUNK = {
    M3 = {6.72, 1.86, 2, 18, 8, 30, 25}, M4 = {8.96, 2.48, 2.5, 20, 8, 40, 25}, M5 = {11.2, 3.1, 3, 22, 8, 50, 30},
    M6 = {13.44, 3.72, 4, 24, 8, 60, 35}, M8 = {17.92, 4.96, 5, 28, 10, 80, 45}, M10 = {22.4, 6.2, 6, 32, 12, 100, 50},
    M12 = {26.88, 7.44, 8, 36, 20, 100, 60}, M16 = {33.6, 8.8, 10, 44, 30, 100, 70}, M20 = {40.32, 10.16, 12, 52, 35, 100, 90},
}
-- Hexagon socket set screws: pitch, socket across flats s, and the socket depth t of a short screw
-- and of a longer one. The points are in SET_POINTS.
local SET_SCREWS = {
    ["M1.6"] = {0.35, 0.7, 0.7, 1.5}, M2 = {0.4, 0.9, 0.8, 1.7}, ["M2.5"] = {0.45, 1.3, 1.2, 2}, M3 = {0.5, 1.5, 1.2, 2},
    M4 = {0.7, 2, 1.5, 2.5}, M5 = {0.8, 2.5, 2, 3}, M6 = {1, 3, 2, 3.5}, M8 = {1.25, 4, 3, 5}, M10 = {1.5, 5, 4, 6},
    M12 = {1.75, 6, 4.8, 8}, M16 = {2, 8, 6.4, 10}, M20 = {2.5, 10, 8, 12}, M24 = {3, 12, 10, 15},
}
-- For each point: the diameter of its end, the shortest length, the longest of the short screws and
-- the longest length. A dog point also has its length z on a short screw and on a longer one.
local SET_POINTS = {
    FlatSetScrew = { -- ISO 4026
        ["M1.6"] = {0.8, 2, 2, 8}, M2 = {1, 2, 3, 10}, ["M2.5"] = {1.5, 2.5, 3, 12}, M3 = {2, 3, 3, 16}, M4 = {2.5, 4, 4, 20},
        M5 = {3.5, 5, 5, 25}, M6 = {4, 6, 6, 30}, M8 = {5.5, 8, 8, 40}, M10 = {7, 10, 10, 50}, M12 = {8.5, 12, 12, 60},
        M16 = {12, 16, 16, 60}, M20 = {15, 20, 20, 60}, M24 = {18, 25, 25, 60},
    },
    ConeSetScrew = { -- ISO 4027
        ["M1.6"] = {0.4, 2, 2.5, 8}, M2 = {0.5, 2, 3, 10}, ["M2.5"] = {0.65, 2.5, 3, 12}, M3 = {0.75, 3, 4, 16}, M4 = {1, 4, 5, 20},
        M5 = {1.25, 5, 6, 25}, M6 = {1.5, 6, 6, 30}, M8 = {2, 8, 8, 40}, M10 = {2.5, 10, 10, 50}, M12 = {3, 12, 12, 60},
        M16 = {4, 16, 16, 60}, M20 = {5, 20, 20, 60}, M24 = {6, 25, 25, 60},
    },
    DogSetScrew = { -- ISO 4028
        ["M1.6"] = {0.8, 2, 2.5, 8, 0.4, 0.8}, M2 = {1, 2.5, 3, 10, 0.5, 1}, ["M2.5"] = {1.5, 3, 4, 12, 0.63, 1.25},
        M3 = {2, 4, 5, 16, 0.75, 1.5}, M4 = {2.5, 5, 6, 20, 1, 2}, M5 = {3.5, 6, 6, 25, 1.25, 2.5}, M6 = {4, 8, 8, 30, 1.5, 3},
        M8 = {5.5, 8, 10, 40, 2, 4}, M10 = {7, 10, 12, 50, 2.5, 5}, M12 = {8.5, 12, 16, 60, 3, 6}, M16 = {12, 16, 20, 60, 4, 8},
        M20 = {15, 20, 25, 60, 5, 10}, M24 = {18, 25, 30, 60, 6, 12},
    },
    CupSetScrew = { -- ISO 4029
        ["M1.6"] = {0.8, 2, 2, 8}, M2 = {1, 2, 2.5, 10}, ["M2.5"] = {1.2, 2.5, 3, 12}, M3 = {1.4, 3, 4, 16}, M4 = {2, 4, 5, 20},
        M5 = {2.5, 5, 5, 25}, M6 = {3, 6, 6, 30}, M8 = {5, 8, 8, 40}, M10 = {6, 10, 10, 50}, M12 = {8, 12, 12, 60},
        M16 = {10, 16, 16, 60}, M20 = {14, 20, 20, 60}, M24 = {16, 25, 25, 60},
    },
}
-- ISO 2338, tolerance m6: the length c of the taper at the ends, about 15 degrees, and the lengths
-- from and to.
local PINS = {
    ["1"] = {0.2, 4, 10}, ["1.5"] = {0.3, 4, 16}, ["2"] = {0.35, 6, 20}, ["2.5"] = {0.4, 6, 24}, ["3"] = {0.5, 8, 30},
    ["4"] = {0.63, 8, 40}, ["5"] = {0.8, 10, 50}, ["6"] = {1.2, 12, 60}, ["8"] = {1.6, 14, 80}, ["10"] = {2, 18, 95},
    ["12"] = {2.5, 22, 140}, ["16"] = {3, 26, 180}, ["20"] = {3.5, 35, 200},
}
-- ISO 8734, the same for hardened dowel pins.
local DOWELS = {
    ["1"] = {0.2, 3, 10}, ["1.5"] = {0.3, 4, 16}, ["2"] = {0.35, 5, 20}, ["2.5"] = {0.4, 6, 24}, ["3"] = {0.5, 8, 30},
    ["4"] = {0.63, 10, 40}, ["5"] = {0.8, 12, 50}, ["6"] = {1.2, 14, 60}, ["8"] = {1.6, 18, 80}, ["10"] = {2, 22, 100},
    ["12"] = {2.5, 26, 100}, ["16"] = {3, 40, 100}, ["20"] = {3.5, 50, 100},
}
-- ISO 1234, by the diameter of the hole: the pin's diameter d, how much longer one leg is a, the
-- length b and the width c of the eye, and the lengths from and to.
local SPLIT_PINS = {
    ["0.6"] = {0.5, 1.6, 2, 1, 4, 12}, ["0.8"] = {0.7, 1.6, 2.4, 1.4, 5, 16}, ["1"] = {0.9, 1.6, 3, 1.8, 6, 20},
    ["1.2"] = {1, 2.5, 3, 2, 8, 25}, ["1.6"] = {1.4, 2.5, 3.2, 2.8, 8, 32}, ["2"] = {1.8, 2.5, 4, 3.6, 10, 40},
    ["2.5"] = {2.3, 2.5, 5, 4.6, 12, 50}, ["3.2"] = {2.9, 3.2, 6.4, 5.8, 14, 63}, ["4"] = {3.7, 4, 8, 7.4, 18, 80},
    ["5"] = {4.6, 4, 10, 9.2, 22, 100}, ["6.3"] = {5.9, 4, 12.6, 11.8, 32, 125}, ["8"] = {7.5, 4, 16, 15, 40, 160},
    ["10"] = {9.5, 6.3, 20, 19, 45, 200}, ["13"] = {12.4, 6.3, 26, 24.8, 71, 250}, ["16"] = {15.4, 6.3, 32, 30.8, 112, 280},
    ["20"] = {19.3, 6.3, 40, 38.5, 160, 280},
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
    ["6010"] = {50, 80, 16}, ["6011"] = {55, 90, 18}, ["6012"] = {60, 95, 18}, ["6013"] = {65, 100, 18}, ["6014"] = {70, 110, 20},
    ["6015"] = {75, 115, 20}, ["6016"] = {80, 125, 22}, ["6017"] = {85, 130, 22}, ["6018"] = {90, 140, 24}, ["6019"] = {95, 145, 24},
    ["6020"] = {100, 150, 24},
    ["6200"] = {10, 30, 9}, ["6201"] = {12, 32, 10}, ["6202"] = {15, 35, 11}, ["6203"] = {17, 40, 12}, ["6204"] = {20, 47, 14},
    ["6205"] = {25, 52, 15}, ["6206"] = {30, 62, 16}, ["6207"] = {35, 72, 17}, ["6208"] = {40, 80, 18}, ["6209"] = {45, 85, 19},
    ["6210"] = {50, 90, 20}, ["6211"] = {55, 100, 21}, ["6212"] = {60, 110, 22}, ["6213"] = {65, 120, 23}, ["6214"] = {70, 125, 24},
    ["6215"] = {75, 130, 25}, ["6216"] = {80, 140, 26}, ["6217"] = {85, 150, 28}, ["6218"] = {90, 160, 30}, ["6219"] = {95, 170, 32},
    ["6220"] = {100, 180, 34},
    ["6300"] = {10, 35, 11}, ["6301"] = {12, 37, 12}, ["6302"] = {15, 42, 13}, ["6303"] = {17, 47, 14}, ["6304"] = {20, 52, 15},
    ["6305"] = {25, 62, 17}, ["6306"] = {30, 72, 19}, ["6307"] = {35, 80, 21}, ["6308"] = {40, 90, 23}, ["6309"] = {45, 100, 25},
    ["6310"] = {50, 110, 27}, ["6311"] = {55, 120, 29}, ["6312"] = {60, 130, 31}, ["6313"] = {65, 140, 33}, ["6314"] = {70, 150, 35},
    ["6315"] = {75, 160, 37}, ["6316"] = {80, 170, 39}, ["6317"] = {85, 180, 41}, ["6318"] = {90, 190, 43}, ["6319"] = {95, 200, 45},
    ["6320"] = {100, 215, 47},
}
-- Retaining rings for shafts, IS 3075 (Part 1), as DIN 471, by shaft diameter: thickness s, inside
-- diameter d3 when free, lug height a, width b at the back, lug hole d5, groove diameter d2 and
-- width m. Two misprints of that table are set right: d2 of 34 is 32.3, a of 45 is 6.7.
local CIRCLIPS = {
    ["3"] = {0.4, 2.7, 1.9, 0.8, 1, 2.8, 0.5}, ["4"] = {0.4, 3.7, 2.2, 0.9, 1, 3.8, 0.5},
    ["5"] = {0.6, 4.7, 2.5, 1.1, 1, 4.8, 0.7}, ["6"] = {0.7, 5.6, 2.7, 1.3, 1.2, 5.7, 0.8},
    ["7"] = {0.8, 6.5, 3.1, 1.4, 1.2, 6.7, 0.9}, ["8"] = {0.8, 7.4, 3.2, 1.5, 1.2, 7.6, 0.9},
    ["9"] = {1, 8.4, 3.3, 1.7, 1.2, 8.6, 1.1}, ["10"] = {1, 9.3, 3.3, 1.8, 1.5, 9.6, 1.1},
    ["11"] = {1, 10.2, 3.3, 1.8, 1.5, 10.5, 1.1}, ["12"] = {1, 11, 3.3, 1.8, 1.7, 11.5, 1.1},
    ["13"] = {1, 11.9, 3.4, 2, 1.7, 12.4, 1.1}, ["14"] = {1, 12.9, 3.5, 2.1, 1.7, 13.4, 1.1},
    ["15"] = {1, 13.8, 3.6, 2.2, 1.7, 14.3, 1.1}, ["16"] = {1, 14.7, 3.7, 2.2, 1.7, 15.2, 1.1},
    ["17"] = {1, 15.7, 3.8, 2.3, 1.7, 16.2, 1.1}, ["18"] = {1.2, 16.5, 3.9, 2.4, 2, 17, 1.3},
    ["19"] = {1.2, 17.5, 3.9, 2.5, 2, 18, 1.3}, ["20"] = {1.2, 18.5, 4, 2.6, 2, 19, 1.3},
    ["21"] = {1.2, 19.5, 4.1, 2.7, 2, 20, 1.3}, ["22"] = {1.2, 20.5, 4.2, 2.8, 2, 21, 1.3},
    ["24"] = {1.2, 22.2, 4.4, 3, 2, 22.9, 1.3}, ["25"] = {1.2, 23.2, 4.4, 3, 2, 23.9, 1.3},
    ["26"] = {1.2, 24.2, 4.5, 3.1, 2, 24.9, 1.3}, ["28"] = {1.5, 25.9, 4.7, 3.2, 2, 26.6, 1.6},
    ["29"] = {1.5, 26.9, 4.8, 3.4, 2, 27.6, 1.6}, ["30"] = {1.5, 27.9, 5, 3.5, 2, 28.6, 1.6},
    ["32"] = {1.5, 29.6, 5.2, 3.6, 2.5, 30.3, 1.6}, ["34"] = {1.5, 31.5, 5.4, 3.8, 2.5, 32.3, 1.6},
    ["35"] = {1.5, 32.2, 5.6, 3.9, 2.5, 33, 1.6}, ["36"] = {1.75, 33.2, 5.6, 4, 2.5, 34, 1.85},
    ["38"] = {1.75, 35.2, 5.8, 4.2, 2.5, 36, 1.85}, ["40"] = {1.75, 36.5, 6, 4.4, 2.5, 37.5, 1.85},
    ["42"] = {1.75, 38.5, 6.5, 4.5, 2.5, 39.5, 1.85}, ["45"] = {1.75, 41.5, 6.7, 4.7, 2.5, 42.5, 1.85},
    ["48"] = {1.75, 44.5, 6.9, 5, 2.5, 45.5, 1.85}, ["50"] = {2, 45.8, 6.9, 5.1, 2.5, 47, 2.15},
    ["52"] = {2, 47.8, 7, 5.2, 2.5, 49, 2.15}, ["55"] = {2, 50.8, 7.2, 5.4, 2.5, 52, 2.15},
    ["56"] = {2, 51.8, 7.3, 5.5, 2.5, 53, 2.15}, ["58"] = {2, 53.8, 7.3, 5.6, 2.5, 55, 2.15},
    ["60"] = {2, 55.8, 7.4, 5.8, 2.5, 57, 2.15}, ["62"] = {2, 57.8, 7.5, 6, 2.5, 59, 2.15},
    ["63"] = {2, 58.8, 7.6, 6.2, 2.5, 60, 2.15}, ["65"] = {2.5, 60.8, 7.8, 6.3, 3, 62, 2.65},
    ["68"] = {2.5, 63.5, 8, 6.5, 3, 65, 2.65}, ["70"] = {2.5, 65.5, 8.1, 6.6, 3, 67, 2.65},
}
-- The preferred lengths of bolts and screws.
local LENGTHS = {2, 2.5, 3, 4, 5, 6, 8, 10, 12, 16, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 80, 90, 100, 110, 120, 130, 140, 150, 160,
                 180, 200, 220, 240, 260, 280, 300, 320, 340, 360, 380, 400, 420, 440, 460, 480, 500}

-- Split pins have their own.
local SPLIT_LENGTHS = {4, 5, 6, 8, 10, 12, 14, 16, 18, 20, 22, 25, 28, 32, 36, 40, 45, 50, 56, 63, 71, 80, 90, 100, 112, 125, 140,
                       160, 180, 200, 224, 250, 280}

parts.KINDS = {"HexBolt", "HexScrew", "SocketScrew", "CountersunkScrew", "FlatSetScrew", "ConeSetScrew", "DogSetScrew", "CupSetScrew",
               "Pin", "DowelPin", "SplitPin", "HexNut", "Washer", "Bearing", "Circlip"}
local STANDARD = {HexBolt = "ISO 4014", HexScrew = "ISO 4017", SocketScrew = "ISO 4762", CountersunkScrew = "ISO 10642", FlatSetScrew = "ISO 4026",
                  ConeSetScrew = "ISO 4027", DogSetScrew = "ISO 4028", CupSetScrew = "ISO 4029", Pin = "ISO 2338",
                  DowelPin = "ISO 8734", SplitPin = "ISO 1234", HexNut = "ISO 4032", Washer = "ISO 7089", Bearing = "ISO 15", Circlip = "DIN 471"}
local NAME = {HexBolt = "Hexagon head bolt", HexScrew = "Hexagon head screw", SocketScrew = "Hexagon socket head cap screw",
              CountersunkScrew = "Hexagon socket countersunk head screw", FlatSetScrew = "Set screw with flat point",
              ConeSetScrew = "Set screw with cone point", DogSetScrew = "Set screw with dog point",
              CupSetScrew = "Set screw with cup point", Pin = "Parallel pin",
              DowelPin = "Dowel pin", SplitPin = "Split pin", HexNut = "Hexagon nut", Washer = "Plain washer", Bearing = "Deep groove ball bearing",
              Circlip = "Retaining ring for shafts"}
local TABLE = {HexBolt = BOLTS, HexScrew = BOLTS, SocketScrew = SOCKET, CountersunkScrew = COUNTERSUNK, FlatSetScrew = SET_SCREWS, ConeSetScrew = SET_SCREWS,
               DogSetScrew = SET_SCREWS, CupSetScrew = SET_SCREWS, Pin = PINS,
               DowelPin = DOWELS, SplitPin = SPLIT_PINS, HexNut = NUTS, Washer = WASHERS, Bearing = BEARINGS, Circlip = CIRCLIPS}

-- Roller and angular contact bearings of the 2 and 3 series have the same outside measures.
for number, row in pairs(BEARINGS) do
    local rest = number:match("^6([23]%d%d)$")
    if rest then
        for _, kind in ipairs({"RollerBearing", "AngularBearing"}) do
            if row[1] >= 15 then more[kind].table[more[kind].from .. rest] = row end
        end
    end
end
for _, kind in ipairs(more.ORDER) do
    parts.KINDS[#parts.KINDS + 1] = kind
    STANDARD[kind], NAME[kind], TABLE[kind] = more[kind].standard, more[kind].name, more[kind].table
end

local function width(size) return tonumber(size:match("^M([%d.]+)$")) or tonumber(size:match("[%d.]+")) end
local function pitch(size) return (BOLTS[size] or NUTS[size])[1] end

--- The sizes a kind of part comes in, small first.
function parts.sizes(kind)
    local list = {}
    for size in pairs(TABLE[kind]) do list[#list + 1] = size end
    local order = more[kind] and more[kind].order
    table.sort(list, function(a, b)
        if order then return order(TABLE[kind][a], TABLE[kind][b]) end
        return width(a) < width(b)
    end)
    return list
end

--- Whether a part of this kind needs a length.
function parts.has_length(kind)
    if more[kind] then return more[kind].range ~= nil end
    return kind ~= "HexNut" and kind ~= "Washer" and kind ~= "Bearing" and kind ~= "Circlip"
end

--- The lengths from and to that the standard gives for a size; nil when it has no lengths.
function parts.length_range(kind, size)
    local row = TABLE[kind][size]
    if more[kind] then
        if more[kind].range then return more[kind].range(row) end
    elseif kind == "HexBolt" then return row[7], row[8]
    elseif kind == "HexScrew" then return math.max(2 * width(size), 6), math.min(row[8], 200)
    elseif kind == "SocketScrew" or kind == "CountersunkScrew" then return row[5], row[6]
    elseif SET_POINTS[kind] then return SET_POINTS[kind][size][2], SET_POINTS[kind][size][4]
    elseif kind == "SplitPin" then return row[5], row[6]
    elseif kind == "Pin" or kind == "DowelPin" then return row[2], row[3] end
end

--- How far the thread goes from the end; the whole length for a screw threaded all the way.
function parts.thread_length(kind, size, length)
    local row = TABLE[kind][size]
    if kind == "HexBolt" then
        local b = length <= 125 and row[4] or length <= 200 and row[5] or row[6]
        return math.min(b, length)
    elseif kind == "SocketScrew" then
        return length <= row[7] and length or row[4]
    elseif kind == "CountersunkScrew" then
        return length <= row[7] and length - row[2] or row[4]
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

--- The size as the standard writes it: "M8 x 40", "6204", or "20 x 1.2" for a retaining ring.
function parts.size_text(kind, size, length)
    if more[kind] and more[kind].size_text then return more[kind].size_text(size, TABLE[kind][size], length) end
    if kind == "Circlip" then return size .. " x " .. items.number(CIRCLIPS[size][1]) end
    if kind == "Pin" then return size .. " m6 x " .. items.number(length) end
    return size .. (parts.has_length(kind) and " x " .. items.number(length) or "")
end

--- The groove of a retaining ring on a shaft of diameter d: its diameter, its width and the least that
--- must stay beside it, as in DIN 471; nil when there is no such ring.
function parts.ring_groove(d)
    local c = CIRCLIPS[items.number(d)]
    if not c then return end
    return {d = c[6], width = c[7], edge = math.max(c[7], 1.5 * (d - c[6]))}
end

--- The name, such as "Hexagon head bolt M8 x 40".
function parts.name(kind, size, length)
    return NAME[kind] .. " " .. parts.size_text(kind, size, length)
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

-- The shank of a bolt or screw from x = 0, or from under its head at `head`, to the length, threaded
-- at its end.
local function shank(s, d, p, length, thread, head)
    head = head or 0
    local minor = d - 1.22687 * p
    local start = length - thread
    local cut = (d - minor) / 2
    s:line(head, d / 2, length - cut, d / 2)
    s:line(head, -d / 2, length - cut, -d / 2)
    s:line(length - cut, d / 2, length, minor / 2)
    s:line(length - cut, -d / 2, length, -minor / 2)
    s:line(length, minor / 2, length, -minor / 2)
    s:line(math.max(start, head), minor / 2, length, minor / 2, "thin")
    s:line(math.max(start, head), -minor / 2, length, -minor / 2, "thin")
    if start > head then s:line(start, d / 2, start, -d / 2) end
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

-- A nut `m` high. Gives how far it reaches from above.
local function nut(s, d, p, sf, m, view)
    if view == "Top" then
        s:poly(hexagon(sf, 0, 0), {closed = true})
        s:circle(0, 0, sf / 2, "thin")
        thread_end(s, d, p, true)
        return sf / math.sqrt(3)
    end
    hex_side(s, sf, 0, m)
    local minor = d - 1.0825 * p
    s:line(0, minor / 2, m, minor / 2, "hidden")
    s:line(0, -minor / 2, m, -minor / 2, "hidden")
    s:line(-2, 0, m + 2, 0, "center")
end

local SHARED = {hexagon = hexagon, shank = shank, thread_end = thread_end, hex_side = hex_side, nut = nut}

-- A set screw from the side: the socket at x = 0, the point at the length.
local function set_screw(s, kind, size, length)
    local p, sf, t_short, t_long = table.unpack(SET_SCREWS[size])
    local tip, _, short_to, _, z_short, z_long = table.unpack(SET_POINTS[kind][size])
    local short = length <= short_to
    local r, minor, half = width(size) / 2, width(size) / 2 - 0.613435 * p, tip / 2
    local z = short and z_short or z_long or 0 -- how far a dog point stands out
    -- How far the point goes along the screw for each mm it loses at the radius: 45 degrees, or
    -- the half angle of a cone, 60 degrees on a short screw.
    local slope = kind == "ConeSetScrew" and short and 1 / math.sqrt(3) or 1
    local cut, full = r - minor, length - z - (r - half) * slope
    s:line(0, -minor, 0, minor)
    for _, side in ipairs({1, -1}) do
        s:line(0, side * minor, cut, side * r)
        s:line(cut, side * r, full, side * r)
        s:line(full, side * r, length - z, side * half)
        if z > 0 then s:line(length - z, side * half, length, side * half) end
        s:line(0, side * minor, length - z - (minor - half) * slope, side * minor, "thin")
    end
    s:line(cut, -r, cut, r)
    s:line(full, -r, full, r)
    if z > 0 then s:line(length - z, -half, length - z, half) end
    s:line(length, -half, length, half)
    local e, t = sf / math.sqrt(3), short and t_short or t_long
    for _, side in ipairs({1, -1}) do
        s:line(0, side * e, t, side * e, "hidden")
        s:line(t, side * e, t + e / math.sqrt(3), 0, "hidden")
        if kind == "CupSetScrew" then s:line(length, side * half, length - half / math.sqrt(3), 0, "hidden") end
    end
    s:line(t, -e, t, e, "hidden")
    s:line(-2, 0, length + 2, 0, "center")
end

-- A split pin from the side, as it comes: half-round wire bent into an eye that ends at x = 0, and
-- two legs side by side, one longer than the other.
local function split_pin(s, row, length)
    local d, a, b, c = row[1], row[2], row[3], row[4]
    local wire, middle = d / 2, c / 2 - b
    -- Where the straight neck from 0, y meets the circle of the eye.
    local function touch(y, r)
        local far = math.sqrt(middle * middle + y * y)
        local angle = math.atan(y, -middle) + math.acos(r / far)
        return middle + r * math.cos(angle), r * math.sin(angle), angle
    end
    for _, neck in ipairs({{wire, c / 2}, {0, c / 2 - wire}}) do
        local y, r = neck[1], neck[2]
        local tx, ty, angle = touch(y, r)
        s:line(0, y, tx, ty)
        s:line(0, -y, tx, -ty)
        s:arc(middle, 0, r, angle, 2 * math.pi - angle)
    end
    s:line(0, wire, length, wire)
    s:line(length, wire, length, 0)
    s:line(0, 0, length + a, 0)
    s:line(length + a, 0, length + a, -wire)
    s:line(length + a, -wire, 0, -wire)
end

-- Takes away what is between two places along the axis, where another part covers it.
local function cover(s, from, to)
    local seen = {}
    for _, e in ipairs(s.items) do
        local low, high = e[1], e[3]
        if e.kind ~= "line" or e.style == "center" or high <= from + 1e-9 or low >= to - 1e-9 then
            seen[#seen + 1] = e
        else
            if low < from - 1e-9 then seen[#seen + 1] = {kind = "line", style = e.style, low, e[2], from, e[4]} end
            if high > to + 1e-9 then seen[#seen + 1] = {kind = "line", style = e.style, to, e[2], high, e[4]} end
        end
    end
    s.items = seen
end

--- The part as a sketch at 0, 0: a bolt's or a screw's bearing face, the top of a countersunk head,
--- a set screw's socket, the end of a split pin's eye, a nut's or a washer's face. `covered` are two
--- places along a bolt with a nut between them that hides it.
function parts.sketch(kind, size, length, view, material, covered)
    local why = parts.check(kind, size, length)
    if why then error(why, 0) end
    local row, d = TABLE[kind][size], width(size)
    local s = sketch.new()
    local reach -- how far the centre lines go
    if more[kind] then
        reach = more[kind].draw(s, row, d, length, view, SHARED, size)
        local own = more[kind].own and more[kind].own(row) or {}
        for _, tag in ipairs({"GROOVE", "KEYWAY", "SHAFT", "SPLIT_PIN"}) do if own[tag] then s:hidden(tag, own[tag]) end end
    elseif kind == "HexBolt" or kind == "HexScrew" then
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
    elseif kind == "CountersunkScrew" then
        local dk, k, sf = row[1], row[2], row[3]
        local e, t = 2 * sf / math.sqrt(3), 0.6 * k
        if view == "Top" then
            s:circle(0, 0, dk / 2)
            s:poly(hexagon(sf, 0, 0), {closed = true})
            reach = dk / 2
        else
            s:poly({{k, d / 2}, {0, dk / 2}, {0, -dk / 2}, {k, -d / 2}})
            s:line(0, e / 2, t, e / 2, "hidden")
            s:line(0, -e / 2, t, -e / 2, "hidden")
            s:line(t, e / 2, t + e / 2 * math.tan(math.rad(30)), 0, "hidden")
            s:line(t, -e / 2, t + e / 2 * math.tan(math.rad(30)), 0, "hidden")
            local body = sketch.new()
            shank(body, d, pitch(size), length - k, parts.thread_length(kind, size, length))
            s:add(body, k, 0)
            s:line(-2, 0, length + 2, 0, "center")
        end
    elseif SET_POINTS[kind] then
        if view == "Top" then
            thread_end(s, d, row[1], false)
            s:poly(hexagon(row[2], 0, 0), {closed = true})
            reach = d / 2
        else
            set_screw(s, kind, size, length)
        end
    elseif kind == "HexNut" then
        reach = nut(s, d, row[1], row[2], row[3], view)
    elseif kind == "Circlip" then
        local t, _, a, b, d5, d2 = row[1], row[2], row[3], row[4], row[5], row[6]
        local ri = d2 / 2 -- in its groove
        if view == "Top" then
            -- From the front, open at the top: wide at the lugs, narrow at the back. The holes
            -- are for the pliers.
            local gap = math.max(0.12 * d2, d5 * 0.9) / 2
            local open = math.asin(math.min(0.9, gap / ri))
            local inner, outer = {}, {}
            local n = 48
            for i = 0, n do
                local u = open + (2 * math.pi - 2 * open) * i / n
                local back = (1 - math.cos(u)) / 2 -- 1 at the back, 0 at the lugs
                local w = a + (b - a) * back
                local angle = math.pi / 2 + u
                inner[#inner + 1] = {ri * math.cos(angle), ri * math.sin(angle)}
                outer[#outer + 1] = {(ri + w) * math.cos(angle), (ri + w) * math.sin(angle)}
            end
            local outline = {}
            for i = 1, #outer do outline[#outline + 1] = outer[i] end
            for i = #inner, 1, -1 do outline[#outline + 1] = inner[i] end
            s:poly(outline, {closed = true})
            for _, side in ipairs({1, -1}) do
                local u = open + 1.1 * d5 / (ri + a / 2)
                local angle = math.pi / 2 - side * u
                s:circle((ri + a / 2) * math.cos(angle), (ri + a / 2) * math.sin(angle), d5 / 2)
            end
            reach = ri + a
        else
            -- Edge on, in its groove: the back below the axis, a lug above.
            s:rectangle(-t / 2, ri, t / 2, ri + a)
            s:rectangle(-t / 2, -ri - b, t / 2, -ri)
            s:line(-t / 2 - 2, 0, t / 2 + 2, 0, "center")
        end
        s:hidden("GROOVE", "%%c" .. items.number(d2) .. " x " .. items.number(row[7]) .. " H13")
    elseif kind == "Pin" or kind == "DowelPin" then
        local c = row[1]
        local tip = d / 2 - c * math.tan(math.rad(15)) -- the radius of the end face
        if view == "Top" then
            s:circle(0, 0, d / 2)
            s:circle(0, 0, tip)
            reach = d / 2
        else
            s:poly({{c, d / 2}, {length - c, d / 2}, {length, tip}, {length, -tip}, {length - c, -d / 2},
                    {c, -d / 2}, {0, -tip}, {0, tip}}, {closed = true})
            s:line(c, d / 2, c, -d / 2)
            s:line(length - c, d / 2, length - c, -d / 2)
            s:line(-2, 0, length + 2, 0, "center")
        end
    elseif kind == "SplitPin" then
        if view == "Top" then -- the eye from its end
            local r, half = row[1] / 2, row[4] / 2
            s:poly({{r - half, r}, {r - half, -r}, {half - r, -r}, {half - r, r}}, {closed = true, bulges = {1, 0, 1, 0}})
            reach = half
        else
            split_pin(s, row, length)
            s:line(-row[3] - 2, 0, 0, 0, "center")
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
    if covered then cover(s, covered[1], covered[2]) end
    if reach then
        s:line(-reach - 2, 0, reach + 2, 0, "center")
        s:line(0, -reach - 2, 0, reach + 2, "center")
    end
    s:hidden("NAME", parts.name(kind, size, length))
    s:hidden("STANDARD", STANDARD[kind] .. " - " .. parts.size_text(kind, size, length))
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

-- Taper pins, clevis pins and the like have these.
local PIN_LENGTHS = {2, 3, 4, 5, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95,
                     100, 120, 140, 160, 180, 200}

-- The next preferred length that the standard has, from `wanted` up.
local function nearest_length(kind, size, wanted)
    local from, to = parts.length_range(kind, size)
    if not from then return end
    local own = more[kind] and more[kind].lengths
    if own == "any" then return more[kind].first end
    for _, l in ipairs(kind == "SplitPin" and SPLIT_LENGTHS or own == "pins" and PIN_LENGTHS or LENGTHS) do
        if l >= from and l <= to and l >= (wanted or 0) then return l end
    end
    return to
end

local last = {kind = "HexBolt", size = "M8", length = 40, view = "Side", material = "Steel 8.8", angle = 0}
local MATERIAL = {HexBolt = "Steel 8.8", HexScrew = "Steel 8.8", SocketScrew = "Steel 12.9", CountersunkScrew = "Steel 10.9", FlatSetScrew = "Steel 45H",
                  ConeSetScrew = "Steel 45H", DogSetScrew = "Steel 45H", CupSetScrew = "Steel 45H", Pin = "Steel",
                  DowelPin = "Hardened steel", SplitPin = "Steel", HexNut = "Steel 8", Washer = "Steel 200 HV", Bearing = "", Circlip = "Spring steel"}

--- The first preferred length from `need` up; nil and the longest one when none is long enough.
function parts.next_length(kind, size, need)
    local from, to = parts.length_range(kind, size)
    for _, l in ipairs(LENGTHS) do
        if l >= need - 1e-9 and l >= from and l <= to and not parts.check(kind, size, l) then return l end
    end
    return nil, to
end

--- How thick a nut or a washer is.
function parts.thickness(kind, size) return TABLE[kind][size][3] end

for _, kind in ipairs(more.ORDER) do MATERIAL[kind] = more[kind].material end

function parts.command()
    local function fields(v, key)
        local kind, list = v.kind, {}
        local size = v.size or last.size
        if not TABLE[kind][size] then size = more[kind] and more[kind].start or kind == "Bearing" and "6204" or kind == "Circlip" and "20" or kind == "SplitPin" and "4" or (kind == "Pin" or kind == "DowelPin") and "6" or "M8" end
        list[1] = {key = "size", label = "Size", type = "choice", choices = parts.sizes(kind), default = size, remakes = parts.has_length(kind)}
        if parts.has_length(kind) then
            list[2] = {key = "length", label = more[kind] and more[kind].label or "Length", type = "number",
                       default = nearest_length(kind, size, v.length or last.length), fresh = key == "kind" or key == "size"}
        end
        list[#list + 1] = {key = "view", label = "View", type = "choice", choices = {"Side", "Top"}, default = last.view}
        list[#list + 1] = {key = "material", label = "Material", default = kind == last.kind and last.material or MATERIAL[kind], fresh = key == "kind"}
        list[#list + 1] = {key = "angle", label = "Angle", type = "number", default = last.angle}
        return list
    end
    local v = session.form("Standard Part", {{key = "kind", label = "Part", choices = parts.KINDS, default = last.kind}}, fields, function(values)
        local kind = values.kind
        local why = parts.check(kind, values.size, values.length)
        if why then error(why, 0) end
        return parts.sketch(kind, values.size, values.length, values.view, values.material)
            :drawing(parts.prefix(kind, values.size, values.length, values.view), {angle = math.rad(values.angle)}),
            parts.name(kind, values.size, values.length) .. "\n" .. STANDARD[kind] .. " - " .. parts.size_text(kind, values.size, values.length)
    end)
    if not v then return end
    local kind = v.kind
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
