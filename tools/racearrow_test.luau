
local fs, luau = require("./gamefiles"), require("@lune/luau")
local source = string.gsub(fs.readFile("src/ReplicatedStorage/Client/RacePath.luau"), "\r\n", "\n")
local from = assert(string.find(source, "local LOOK, BEND", 1, true))
local to = assert(string.find(source, "\nreturn RacePath", from, true))


local meta = {}
local function V(x, y) return setmetatable({ X = x, Y = y }, meta) end
meta.__index = function(self, key)
	if key == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2) end
	if key == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y end end
	if key == "Lerp" then return function(a, b, t) return a + (b - a) * t end end
	return nil
end
meta.__add = function(a, b) return V(a.X + b.X, a.Y + b.Y) end
meta.__sub = function(a, b) return V(a.X - b.X, a.Y - b.Y) end
meta.__mul = function(a, n) return V(a.X * n, a.Y * n) end

local function Turn(legs, now, looped, at, last)
	local run = luau.load("local RacePath = {}\n" .. string.sub(source, from, to) .. "\nreturn RacePath.Turn", { debugName = "RacePath",
		environment = { legs = legs, now = now, looped = looped, math = math, table = table, setmetatable = setmetatable } })()
	return run(at, last)
end
local failed = 0
local function Check(what, got, want)
	if got ~= want then failed += 1 print(("%s: got %s, wanted %s"):format(what, tostring(got), tostring(want))) end
end

local A, B, C, D = V(0, 300), V(0, 0), V(300, 0), V(300, 300)
local block = { { A, B }, { B, C }, { C, D }, { D, A } }
local side, far, ahead = Turn(block, 1, true, V(0, 200), false)
Check("clockwise turns right", side, 1)
Check("about 200 away", math.abs(far - 200) <= 20, true)
Check("route runs up", ahead.Y < 0, true)
Check("last leg loops to the first", (Turn(block, 4, true, V(150, 300), false)), 1)
local none, toEnd = Turn(block, 4, true, V(150, 300), true)
Check("finish: nothing after it", none, 0)
Check("finish: how far", math.abs(toEnd - 150) < 1, true)
local back = { { D, C }, { C, B }, { B, A } }
Check("the other way round turns left", (Turn(back, 1, false, V(300, 200), false)), -1)
Check("no leg after the last", (Turn(back, 3, false, V(0, 100), false)), 0)
Check("a straight street", (Turn({ { A, B }, { B, V(0, -300) } }, 1, false, V(4, 100), false)), 0)
Check("a bend inside the leg", (Turn({ { A, B, C } }, 1, false, V(0, 150), true)), 1)
Check("past that bend", (Turn({ { A, B, C } }, 1, false, V(150, 0), true)), 0)
local sideAt = Turn({ { A, V(0, 30), V(9, 9), V(30, 0), C } }, 1, false, V(0, 200), true)
Check("a rounded bend", sideAt, 1)

local first = { V(-1060, -20), V(-1032, -41), V(-996, -38), V(-972, -30), V(-945, -25), V(-935, -20) }
local second = { V(-935, -20), V(-916, -7), V(-901, 4), V(-885, 20) }
for x = -1060, -980, 10 do Check("The Block's straight at " .. x, select(2, Turn({ first, second }, 1, false, V(x, -20), false)) > 25, true) end
for x = -1060, -940, 3 do Check("one word all along it, " .. x, (Turn({ first, second }, 1, false, V(x, -20), false)), 1) end
Check("then right", (Turn({ first, second }, 1, false, V(-1060, -20), false)), 1)
Check("straight, if that was all", (Turn({ first }, 1, false, V(-1060, -20), true)), 0)
Check("aside halfway along", (Turn({ { V(0, 300), V(0, 200), V(14, 186), V(14, 0) } }, 1, false, V(0, 290), true)), 0)
Check("a bend and back again is one", (Turn({ { V(0, 300), V(0, 200), V(60, 200), V(60, 0) } }, 1, false, V(0, 290), true)), 1)
local soon, near = Turn({ { V(0, 0), V(0, -40), V(200, -40) } }, 1, false, V(0, 0), true)
Check("a bend soon after a ring", soon, 1)
Check("and how soon", near > 15 and near <= 40, true)
local _, _, _, lost = Turn(block, 2, true, V(0, -150), false)
Check("past a missed corner: back to the route", lost and lost.Y, 0)
Check("the far side of a street isn't lost", select(4, Turn(block, 2, true, V(100, 40), false)), nil)
Check("nothing set", (Turn({}, 1, false, V(0, 0), false)), 0)
if failed > 0 then error(failed .. " failed") end
print("race arrow: all good")
