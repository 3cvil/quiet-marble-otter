

local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3

local Rules: any = luau.load(fs.readFile("src/ReplicatedStorage/Client/DentRules.luau"), { debugName = "DentRules", environment = { Vector3 = Vector3 } })()
local failed = 0
local function Check(name: string, ok: boolean, seen: any?)
	if not ok then failed += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if seen == nil then "" else "   " .. tostring(seen)))
end

local LOW, HIGH = Vector3.new(-4.35, -1, -11.1), Vector3.new(4.35, 4.3, 11)
local SIZE = HIGH - LOW
local wheels = {}
for _, z in { -6.6, 5.7 } do
	for _, x in { -3.7, 3.7 } do table.insert(wheels, { At = Vector3.new(x, -0.4, z), Radius = 1.4, Wide = 0.62 }) end
end
local BODY = { Low = LOW, High = HIGH, Wheels = wheels, Cabin = { Low = Vector3.new(-3.9, 2.1, -2.4), High = Vector3.new(3.9, 4.05, 5.4) } }
local function Hit(at, way, lost: number, wide: number?, tall: number?)
	return { At = at, Way = way.Unit, Deep = Rules.Deep(lost, 0), Wide = wide or 2, Tall = tall or 2 }
end
local function List(...)
	local hits = {}
	for _, hit in { ... } do Rules.Add(hits, hit, SIZE) end
	return hits
end
local function Moved(hits, p): number return (Rules.Move(BODY, hits, p) - p).Magnitude end
local function Every(run: (any) -> ())
	for x = -4.35, 4.35, 0.87 do
		for y = -1, 4.3, 0.53 do
			for z = -11.1, 11, 0.85 do run(Vector3.new(x, y, z)) end
		end
	end
end
local FRONT, REAR = Vector3.new(0, 1, -11.1), Vector3.new(0, 1, 11)
local BACK, ON = Vector3.new(0, 0, 1), Vector3.new(0, 0, -1)


local crash = List(Hit(FRONT, BACK, 80, 4))
Check("no hits, nothing moves, to the last digit", Rules.Move(BODY, {}, FRONT) == FRONT)
Check("a hard crash pushes the nose in", Moved(crash, FRONT) > 1.2, Moved(crash, FRONT))
Check("the way it was hit", (Rules.Move(BODY, crash, FRONT) - FRONT).Z > 1.2)
local far = 0
Every(function(p) if p.Z > -3 then far = math.max(far, Moved(crash, p)) end end)
Check("and leaves the rest of the car alone", far < 0.02, far)
Check("a harder one goes deeper", Rules.Deep(80, 0) > Rules.Deep(40, 0) * 1.5, Rules.Deep(40, 0) .. " " .. Rules.Deep(80, 0))
Check("a slow knock does nothing", Rules.Deep(17, 0) == 0 and not Rules.Add({}, Hit(FRONT, BACK, 17), SIZE))
Check("a light bump is seen", Rules.Deep(22, 0) >= 0.3 and Rules.Deep(22, 0) < 0.6, Rules.Deep(22, 0))
Check("no speed goes past the deepest", Rules.Deep(1e9, 1) <= 3.6, Rules.Deep(1e9, 1))
local pole = List(Hit(FRONT, BACK, 70, 0.4, 4))
Check("a lamp post cuts a groove", Moved(pole, FRONT) > 1 and Moved(pole, Vector3.new(3.2, 1, -11)) < 0.15, Moved(pole, Vector3.new(3.2, 1, -11)))
Check("a wall takes the whole front", Moved(crash, Vector3.new(3.2, 1, -11)) > 0.9, Moved(crash, Vector3.new(3.2, 1, -11)))
do
	local turns, last, going = 0, nil :: number?, 0
	for x = -3, 3, 0.4 do
		local z = Rules.Move(BODY, crash, Vector3.new(x, 1, -11)).Z
		if last then
			local now = math.sign(z - last)
			if now ~= going and going ~= 0 then turns += 1 end
			going = now
		end
		last = z
	end
	Check("crumpled, not a smooth bowl", turns >= 3, turns .. " turns")
end


local door, wing = Vector3.new(4.3, 3.6, 1), Vector3.new(4.3, 1.5, -9.8)
local onRoof, onWing = List(Hit(door, Vector3.new(-1, 0, 0), 70)), List(Hit(wing, Vector3.new(-1, 0, 0), 70))
Check("the cabin is stiffer than a wing", Moved(onRoof, door) < Moved(onWing, wing) * 0.65, Moved(onRoof, door) .. " " .. Moved(onWing, wing))
local all = {}
for i, at in { FRONT, Vector3.new(3, 1, -10.8), Vector3.new(-3, 0.5, -10.8), REAR, Vector3.new(4.3, 1, -6.6), Vector3.new(4.3, 1, 0), Vector3.new(-4.3, 1, 5.7), Vector3.new(0, 4.3, 1) } do
	local way = if math.abs(at.Z) > 10 then Vector3.new(0, 0, -at.Z) elseif at.Y > 4 then -Vector3.yAxis else Vector3.new(-at.X, 0, 0)
	for _ = 1, 4 do Rules.Add(all, Hit(at, way, 130, 3), SIZE) end
end
local function InWheel(p): boolean
	for _, wheel in wheels do
		local d = p - wheel.At
		if math.abs(d.X) < 0.55 and d.Y * d.Y + d.Z * d.Z < 1.4 * 1.4 then return true end
	end
	return false
end
for name, hits in { ["one crash"] = crash, ["everything at once"] = all, ["blown up"] = Rules.Crumpled(LOW, HIGH) } do
	local into, most, broken = 0, Vector3.zero, 0
	Every(function(p)
		local now = Rules.Move(BODY, hits, p)
		if InWheel(now) and not InWheel(p) then into += 1 end
		local by = (now - p):Abs()
		most = most:Max(by)
		if now ~= now then broken += 1 end
	end)
	Check(name .. ": nothing is pushed into a wheel", into == 0, into)
	Check(name .. ": within its limits", most.X < SIZE.X * 0.2 and most.Z < SIZE.Z * 0.19 and most.Y < SIZE.Y * 0.4 and broken == 0, most)

	local crossed = 0
	for x = -3, 3, 1 do
		local last = -math.huge
		for z = -11, 11, 1.2 do
			local at = Rules.Move(BODY, hits, Vector3.new(x, 1.4, z)).Z
			if at < last - 0.45 then crossed += 1 end
			last = math.max(last, at)
		end
	end
	Check(name .. ": never inside out", crossed == 0, crossed)
end
do
	local blown = 0
	for _, at in { FRONT, REAR, Vector3.new(4.3, 1, -2), Vector3.new(-4.3, 1, 0.5), Vector3.new(0, 4.3, 2) } do
		if Moved(Rules.Crumpled(LOW, HIGH), at) > 0.35 then blown += 1 end
	end
	Check("a blown-up car is crushed all round", blown == 5, blown)
end


local twice = List(Hit(FRONT, BACK, 50), Hit(FRONT + Vector3.new(0.5, 0, 0), BACK, 50))
Check("the same place again is one deeper dent", #twice == 1 and twice[1].Deep > Rules.Deep(50, 0) * 1.3, #twice .. " " .. twice[1].Deep)
local many = {}
for _ = 1, 200 do Rules.Add(many, Hit(FRONT, BACK, 120), SIZE) end
Check("but only so deep", #many == 1 and many[1].Deep <= Rules.Limit(SIZE, BACK) + 1e-3, many[1].Deep)
for i = 1, 60 do
	Rules.Add(many, Hit(Vector3.new(if i % 2 == 0 then 4.3 else -4.3, 1, -10 + i % 20), Vector3.new(if i % 2 == 0 then -1 else 1, 0, 0), 25 + i), SIZE)
end
Check("a car keeps ten at most", #many == Rules.Most, #many)
Check("and the big one stays", many[1].Deep > 2.5 or (function() for _, h in many do if h.Deep > 2.5 then return true end end return false end)())

local brake = wheels[2].At + Vector3.new(0.1, -0.4, 0.5)
local hard = {}
Rules.Add(hard, Hit(Vector3.new(wheels[2].At.X * 0.7, 0, LOW.Z), BACK, 130), SIZE)
Check("the brakes stay in their wheel", Rules.Move(BODY, hard, brake) == brake)


local text = Rules.Pack(many)
local back = Rules.Unpack(text)
Check("ten hits are 120 letters", #text == 120, #text)
local off = 0
for i, hit in back do
	off = math.max(off, (hit.At - many[i].At).Magnitude, math.abs(hit.Deep - many[i].Deep), (hit.Way - many[i].Way).Magnitude)
end
Check("read back as they were", #back == #many and off < 0.09, off)
Check("written again it's the same text", Rules.Pack(back) == text)
for _, bad in { 5, true, "x", ("!"):rep(12), ("0"):rep(13), ("0"):rep(12 * 11), {} } do
	Check("rubbish reads as no hits: " .. tostring(bad):sub(1, 14), #Rules.Unpack(bad) == 0)
end
Check("nothing reads as nothing", #Rules.Unpack(nil) == 0 and Rules.Pack({}) == "")


local nan, huge = 0 / 0, math.huge
local refused = {}
for _, bad in {
	{ At = Vector3.new(nan, 0, 0), Way = BACK, Deep = 1, Wide = 1, Tall = 1 }, { At = FRONT, Way = Vector3.new(0, nan, 1), Deep = 1, Wide = 1, Tall = 1 },
	{ At = FRONT, Way = Vector3.zero, Deep = 1, Wide = 1, Tall = 1 }, { At = FRONT, Way = BACK, Deep = nan, Wide = 1, Tall = 1 },
	{ At = FRONT, Way = BACK, Deep = 1, Wide = nan, Tall = 1 }, { At = FRONT, Way = BACK, Deep = -3, Wide = 1, Tall = 1 },
	{ At = Vector3.new(huge, 0, 0), Way = BACK, Deep = 1, Wide = 1, Tall = 1 },
} do Rules.Add(refused, bad, SIZE) end
Check("broken numbers are refused", #refused == 0, #refused)
Check("a broken speed is no dent", Rules.Deep(nan, 0) == 0)
Rules.Add(refused, { At = FRONT, Way = BACK, Deep = 1e9, Wide = 1e9, Tall = 1e9 }, SIZE)
Check("silly ones are cut down", #refused == 1 and refused[1].Deep < 4 and refused[1].Wide <= 6, refused[1] and refused[1].Deep)



local function Wall(z: number, from: number, to: number)
	return function(at, along, wide: number, _tall: number): number?
		if along.Z >= 0 or at.X + wide / 2 < from or at.X - wide / 2 > to then return nil end
		local far = at.Z - z
		return if far <= along.Magnitude then far else nil
	end
end
local ahead = Vector3.new(0, 0, -60)
local flat = Rules.Crash(LOW, HIGH, ahead, 60, 3, Wall(-11.5, -99, 99))
Check("a wall is wide", flat ~= nil and flat.Wide > 3.4 and math.abs(flat.At.X) < 0.1 and flat.At.Z < -11, flat and flat.Wide)
local post = Rules.Crash(LOW, HIGH, ahead, 60, 3, Wall(-11.5, 1.8, 2.3))
Check("a post is narrow, and where it was", post ~= nil and post.Wide < 1 and math.abs(post.At.X - 2) < 0.6, post and (post.Wide .. " at " .. post.At.X))
Check("the same speed goes deeper into it", post.Deep > flat.Deep, post.Deep .. " " .. flat.Deep)
local corner = Rules.Crash(LOW, HIGH, Vector3.new(10, 0, -60), 60, 3, Wall(-11.5, 2, 99))
Check("a corner is that corner", corner ~= nil and corner.At.X > 2 and corner.Way.Z > 0.9, corner and corner.At)
local side = Rules.Crash(LOW, HIGH, Vector3.new(50, 0, 0), 50, 3, function(_, along) return if along.X > 0 then 4.6 else nil end)
Check("a door", side ~= nil and side.At.X > 4 and side.Way.X < -0.9, side and side.At)
Check("nothing there (braked on a bad line): no dent", Rules.Crash(LOW, HIGH, Vector3.new(50, 0, 0), 50, 3, function() return nil end) == nil)
local bounced = Rules.Crash(LOW, HIGH, Vector3.new(0, 0, -120), 60, 3, Wall(-11.5, -99, 99))
Check("bouncing off is as hard as it went in", bounced ~= nil and math.abs(bounced.Deep - Rules.Crash(LOW, HIGH, Vector3.new(0, 0, -90), 90, 3, Wall(-11.5, -99, 99)).Deep) < 1e-3, bounced and bounced.Deep)
local dipped = Rules.Crash(LOW, HIGH, Vector3.new(0, -20, -60), 60, 3, function(_, along) return if along.Y == 0 and along.Z < 0 then 11.3 else nil end)
Check("a dipping nose feels straight ahead", dipped ~= nil and dipped.Way.Y == 0)
Check("a landing is no dent", Rules.Crash(LOW, HIGH, Vector3.new(0, -60, -10), 60, 3, function() return nil end) == nil)
Check("on its roof is", (Rules.Crash(LOW, HIGH, Vector3.new(0, 60, -10), 60, 3, function() return 2 end) or { At = Vector3.zero }).At.Y > 3)
Check("broken speed: no crash", Rules.Crash(LOW, HIGH, Vector3.new(nan, 0, 0), 60, 3, function() return nil end) == nil)
Check("lost less than it dents at", Rules.Crash(LOW, HIGH, ahead, 5, 3, function() return nil end) == nil)


do
	local function Two(z: number, deep: number): any
		return { { At = Vector3.new(0, 1, z), Way = BACK, Deep = deep, Wide = 4, Tall = 2 }, { At = Vector3.new(3, 1, 0), Way = Vector3.new(-1, 0, 0), Deep = 1, Wide = 2, Tall = 2 } }
	end
	Check("written down and read again they are the same", Rules.Alike(Two(-11, 1), Rules.Unpack(Rules.Pack(Two(-11, 1)))))
	Check("a hair apart too", Rules.Alike(Two(-11, 1), Two(-10.8, 1.1)))
	Check("deeper isn't", not Rules.Alike(Two(-11, 1), Two(-11, 1.3)))
	Check("nor somewhere else", not Rules.Alike(Two(-11, 1), Two(-10, 1)))
	Check("nor one more", not Rules.Alike(Two(-11, 1), { Two(-11, 1)[1] }) and not Rules.Alike({}, Two(-11, 1)) and Rules.Alike({}, {}))
	Check("nor broken numbers", not Rules.Alike(Two(-11, 1), Two(nan, 1)) and not Rules.Alike(Two(-11, 1), Two(-11, nan)))
end


do
	local gain, by = Vector3.new(1.9, 4.5, 3.1), Vector3.new(0, 0, 0.5)
	Check("a cage: what doesn't move stays, to the last digit", Rules.Coarse(BODY, FRONT, Vector3.zero, gain, 1.6) == Vector3.zero)
	Check("a cage that fits goes as far as the metal", Rules.Coarse(BODY, FRONT, by, Vector3.one, 0) == by)
	Check("a coarse one further, by where it is", math.abs(Rules.Coarse(BODY, FRONT, by, gain, 0).Z - 0.95) < 0.01 and math.abs(Rules.Coarse(BODY, Vector3.new(4, 1, 0), by, gain, 0).Z - 2.25) < 0.01)
	local furthest = 0
	Every(function(p) furthest = math.max(furthest, Rules.Coarse(BODY, p, Vector3.new(2, 1, 3.7), gain, 1.6).Magnitude) end)
	Check("but never far", furthest < 10, furthest)
end


do
	local low, high = Vector3.new(-0.6, -1, -7.5), Vector3.new(0.7, 2.6, -0.5)
	local bike = { Low = low, High = high, Wheels = { { At = Vector3.new(0, -0.5, -6.6), Radius = 1.2, Wide = 0.3 }, { At = Vector3.new(0, -0.5, -1.3), Radius = 1.2, Wide = 0.3 } } }
	local hits = {}
	Rules.Add(hits, Hit(Vector3.new(0, 1, -7.5), BACK, 130, 1), high - low)
	local by = (Rules.Move(bike, hits, Vector3.new(0, 1.6, -7.4)) - Vector3.new(0, 1.6, -7.4)).Magnitude
	Check("a bike bends by its own size", by > 0.3 and by < 1.5, by)
end

print(if failed == 0 then "\nAll dents tests pass" else `\n{failed} FAILED`)
if failed > 0 then error("dents_test failed", 0) end
