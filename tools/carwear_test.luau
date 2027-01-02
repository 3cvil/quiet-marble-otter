



local fs, luau, process = require("./gamefiles"), require("@lune/luau"), require("@lune/process")
local sim = require("./carsim")
local CarWear, CARS, Car, MPH = sim.CarWear, sim.Cars, sim.Car, sim.MPH
local N = CarWear.Numbers

local failed, only = 0, process.args[1]
local function Check(name: string, ok: boolean, seen: any?)
	if ok then return end
	failed += 1
	print("FAIL " .. name .. (if seen == nil then "" else "   got " .. (if type(seen) == "number" then string.format("%.3f", seen) else tostring(seen))))
end


local function Broken(what: any): any
	local wear = CarWear.New()
	for _, i in what.Rim or {} do wear.Wheels[i].Flat, wear.Wheels[i].Rim = true, true end
	for _, i in what.Flat or {} do wear.Wheels[i].Flat = true end
	for i, bent in what.Bent or {} do wear.Wheels[i].Bent = bent end
	for _, wheel in wear.Wheels do
		if wheel.Flat then wear.Flats += 1 end
		if wheel.Rim then wear.Rims += 1 end
	end
	wear.Engine, wear.Steer = what.Engine or 0, what.Steer or 0
	return wear
end


do
	local top, pull, grip = CarWear.Limits(CarWear.New())
	Check("nothing broken takes nothing off, exactly", top == 1 and pull == 1 and grip == 1)
	Check("and nothing is worn", not CarWear.Any(CarWear.New()))
	for flats = 0, 4 do
		local wheels = {}
		for i = 1, flats do wheels[i] = i end
		for _, kind in { "Flat", "Rim" } do
			local a, b, c = 2, 2, 2
			for hurt = 0, 1, 0.01 do
				local wear = Broken({ [kind] = wheels, Engine = hurt })
				local t, p, g = CarWear.Limits(wear)
				Check("the more is broken the less it does", t <= a and p <= b and g <= c, hurt)
				Check("no step in it", hurt == 0 or (a - t < 0.02 and b - p < 0.02), hurt)
				Check("a flat takes at least what it always did", t <= math.max(0.8 ^ flats, N.LeastTop) and g <= 0.88 ^ flats + 1e-9, flats)
				Check("something is always left", t >= N.LeastTop and p >= 0.39 and g > 0.45, t)
				a, b, c = t, p, g
			end
		end
	end
	local _, early = CarWear.Limits(Broken({ Engine = 0.2 }))
	local top2, half = CarWear.Limits(Broken({ Engine = 0.5 }))
	Check("gentle at first", early > 0.9, early)
	Check("the pull goes before the top speed", CarWear.Limits(Broken({ Engine = 0.2 })) == 1 and half < top2 - 0.05, half)
end
do
	local none: { number | false } = { false, false, false, false }
	local function Sum(harm) return harm.Engine + math.abs(harm.Steer) + harm.Wheels[1] + harm.Wheels[2] + harm.Wheels[3] + harm.Wheels[4] end
	for _, lost in { 0, 10, 20, 31, 0 / 0 } do Check("a small bump costs nothing", Sum(CarWear.Crash(0, -1, lost, none, false)) == 0, lost) end
	Check("nor does a hit from nowhere", Sum(CarWear.Crash(0 / 0, 0 / 0, 90, none, false)) == 0 and Sum(CarWear.Crash(0, 0, 90, none, false)) == 0)
	local wall = CarWear.Crash(0, -1, 88, { 3, 3.2, false, false }, false)
	Check("flat out into a wall: the engine, and hardly the wheels", wall.Engine > 0.12 and wall.Engine < 0.2 and wall.Wheels[1] > 0 and wall.Wheels[1] < 0.12 and wall.Steer == 0, wall.Engine)
	Check("six of them and it only limps", wall.Engine * 6 > 0.9)
	Check("the same into its back does the engine nothing", CarWear.Crash(0, 1, 88, none, false).Engine == 0)
	Check("unless that's where the engine is", CarWear.Crash(0, 1, 88, none, true).Engine > 0.12 and CarWear.Crash(0, -1, 88, none, true).Engine == 0)
	Check("no one hit finishes it", CarWear.Crash(0, -1, 1e6, none, false).Engine <= N.EngineHitMost)
	local post = CarWear.Crash(0.1, -1, 70, { false, 2, false, false }, false)
	Check("a post on the right corner: that wheel, and the steering goes that way", post.Wheels[2] > 0.15 and post.Wheels[1] == 0 and post.Steer > 0.08, post.Steer)
	local left = CarWear.Crash(-1, 0, 70, { 1, 5, false, false }, false)
	Check("the left front wheel against a wall", left.Wheels[1] > 0.15 and left.Wheels[3] == 0 and left.Steer < 0 and left.Engine == 0)
	local back = CarWear.Crash(1, 0.4, 70, none, false)
	Check("nothing seen: the way it was hit says which", back.Wheels[4] > 0.15 and back.Wheels[2] == 0 and back.Steer == 0)
	Check("a hop costs nothing, a big drop does", CarWear.Landing(40) == 0 and CarWear.Landing(0 / 0) == 0 and CarWear.Landing(90) > 0.15)
	Check("a kerb at town speed is free", CarWear.Kerb(1, 40, 0) == 0 and CarWear.Kerb(0.3, 90, 0) == 0 and CarWear.Kerb(0 / 0, 90, 0) == 0)
	local bent = 0
	for _ = 1, 200 do bent += CarWear.Kerb(1, 90, bent) end
	Check("kerbs never bend one further than half", math.abs(bent - N.KerbMost) < 1e-6, bent)
	Check("a healthy engine doesn't wear out", CarWear.Worked(0.2, 100, 60, 1) == 0)
	Check("nor one that's nursed", CarWear.Worked(0.5, 20, 60, 1) == 0)
	local hurt, seconds = N.WearFrom, 0
	while CarWear.Worked(hurt, 60, 60, 1) > 0 and seconds < 5000 do hurt += CarWear.Worked(hurt, 60, 60, 1) seconds += 1 end
	Check("a sick one does, over some minutes, and never dies", seconds > 150 and seconds < 400 and hurt <= N.WearMost + 1e-9, seconds)
end
do
	local feel, wear = CarWear.NewFeel(), Broken({ Rim = { 1, 2, 3, 4 }, Bent = { 1, 1, 1, 1 }, Engine = 1, Steer = 1 })
	for _, bad in { 0 / 0, math.huge, -math.huge, 1e9, 60 } do
		CarWear.Step(feel, wear, bad, 1, 0, 1.3, 1 / 30, math.random)
		for key, value in feel do Check("the feel is a number: " .. key, value == value, bad) end
	end
	local most, missed, asked = 0, 0, 0
	for _ = 1, 30 * 60 do
		CarWear.Step(feel, wear, 60, 1, 0, 1.3, 1 / 30, math.random)
		most = math.max(most, math.abs(feel.Bias))
		asked += 1
		if feel.Miss > 0 then missed += 1 end
	end
	Check("everything broken still leaves more lock than it pulls", most < 1 - N.SteerLock and feel.Left >= 1 - N.SteerLock, most)
	Check("it coughs, it doesn't cut out", missed / asked > 0.08 and missed / asked < 0.4, missed / asked)
	local fresh = CarWear.NewFeel()
	CarWear.Step(fresh, wear, 60, 1, 0, 1.3, 1 / 30, math.random)
	Check("getting into a car that's already flat doesn't yank it", fresh.Lurch == 0)
	local still = CarWear.NewFeel()
	CarWear.Step(still, wear, 0, 0, 0, 1.3, 1 / 30, math.random)
	Check("standing still nothing pulls or shakes", still.Bias == 0 and still.Shake == 0 and still.Drag == 0)
	local whole = CarWear.NewFeel()
	for _ = 1, 300 do CarWear.Step(whole, CarWear.New(), 70, 1, 0, 1.3, 1 / 60, math.random) end
	Check("a whole car feels nothing at all", whole.Bias == 0 and whole.Shake == 0 and whole.Drag == 0 and whole.Front == 1 and whole.Rear == 1 and whole.Left == 1 and whole.Right == 1 and whole.Misses == 0)
end




local function Drifts(name: string, fps: number, what: any, brakes: boolean?): (number, any)
	local car = Car(name, fps, nil, nil, Broken(what))
	car.At(car.Top * 0.7)
	car.Gas = if brakes then -0.6 else 0.5
	car.Run(if brakes then 0.8 else 2)
	return car.X, car
end



local SEES = 0.2
local function Hold(name: string, fps: number, what: any, how: string, gas: number, seconds: number, nudge: number?): (number, any)
	local car = Car(name, fps, nil, nil, Broken(what))
	car.Keys = how == "Keys"
	car.At(car.Top * 0.6)
	car.Yaw = nudge or 0
	car.Gas = gas
	local seen, worst, leaning = {}, 0, 0
	car.Run(seconds, function()
		local pace = math.max(car.Speed(), 10)
		table.insert(seen, car.X * 0.8 + car.Yaw * pace * 0.8 + car.Spin * pace * 0.32)
		local off = seen[math.max(#seen - math.round(SEES * fps), 1)]
		if how == "Keys" then
			local tap = 2 + pace / 25
			car.Wheel = if off > tap then -1 elseif off < -tap then 1 else 0
		else
			leaning = math.clamp(leaning - off * 0.16 / fps, -0.7, 0.7)
			local want = math.clamp(leaning - off / (if how == "Phone" then 14 else 16), -1, 1)
			car.Wheel = if math.abs(want) < 0.08 then 0 else want
		end
		worst = math.max(worst, math.abs(car.X))
	end)
	return worst, car
end

local names = {}
for name in CARS do table.insert(names, name) end
table.sort(names)
if only then names = { only } end
for _, name in names do
	local front = {}
	for i = 1, 4 do
		local side = if i % 2 == 1 then -1 else 1
		for _, kind in { "Flat", "Rim" } do
			local rolled = Drifts(name, 60, { [kind] = { i } })
			Check(`{name}: {kind} {i} pulls that way`, rolled * side > 0.8, rolled)
			if kind == "Flat" then front[i] = math.abs(rolled) end
		end
		local slow, fast = Drifts(name, 30, { Flat = { i } }), Drifts(name, 240, { Flat = { i } })
		Check(`{name}: the same pull at any frame rate`, math.abs(slow - fast) < 0.35 * math.abs(fast) + 1, slow - fast)
		local bent = Drifts(name, 60, { Bent = { [i] = 0.6 } })
		Check(`{name}: bent wheel {i} pulls a little`, bent * side > 0.1 and math.abs(bent) < front[i], bent)
	end
	Check(`{name}: a front flat pulls far more than a rear one`, front[1] > 1.8 * front[3] and front[2] > 1.8 * front[4], front[1] / front[3])
	local braked, brakedRear = Drifts(name, 60, { Flat = { 1 } }, true), Drifts(name, 60, { Flat = { 3 } }, true)
	local straight = Drifts(name, 60, {}, true)
	Check(`{name}: whole, it brakes straight`, math.abs(straight) < 0.05, straight)
	Check(`{name}: and harder on the brakes`, braked < brakedRear and braked < -0.4, braked)
	Check(`{name}: bent steering is off straight ahead`, Drifts(name, 60, { Steer = 0.5 }) > 0.8 and Drifts(name, 60, { Steer = -0.5 }) < -0.8)
	local both, one = Drifts(name, 60, { Flat = { 1, 3 } }), Drifts(name, 60, { Flat = { 1 } })
	Check(`{name}: two flats on one side pull more than one`, both < one, both)
	Check(`{name}: four flats pull no way for long`, math.abs(Drifts(name, 60, { Flat = { 1, 2, 3, 4 } })) < front[1], nil)

	local held = {}
	for _, how in { "Keys", "Stick", "Phone" } do held[how] = Hold(name, 60, {}, how, 1, 5, math.rad(3)) end
	for _, how in { "Keys", "Stick", "Phone" } do
		for _, case in {
			{ "a front flat", { Flat = { 1 } }, 1 }, { "a bare front rim", { Rim = { 2 } }, 2 }, { "a rear flat", { Flat = { 4 } }, 1 }, { "flat on one side", { Flat = { 1, 3 } }, 2 },
			{ "four bare rims", { Rim = { 1, 2, 3, 4 } }, 2 }, { "everything broken", { Rim = { 1, 3 }, Bent = { [1] = 1, [3] = 1 }, Steer = -1, Engine = 1 }, 5 },
		} do
			for _, gas in { 1, -0.5 } do
				local worst, car = Hold(name, if how == "Phone" then 30 else 60, case[2], how, gas, if gas > 0 then 5 else 1.2)
				Check(`{name}: {how} hold it straight with {case[1]}, gas {gas}`, worst < math.max(held[how], 4) + 1.5 + case[3], worst)
				Check(`{name}: and it doesn't swap ends`, car.Speed() < 10 or math.abs(car.Slip()) < 17, car.Slip())
				if how == "Keys" and gas > 0 then held[case[1]] = worst end
			end
		end
	end


	local wear = Broken({})
	local car = Car(name, 60, nil, nil, wear)
	car.At(car.Top)
	car.Gas = 1
	car.Run(0.5)
	wear.Wheels[1].Flat, wear.Flats = true, 1
	car.Run(0.5)
	Check(`{name}: a tyre going at speed yanks it that way`, car.X < -0.25 and car.X > -9, car.X)
	Check(`{name}: but doesn't spin it`, math.abs(car.Slip()) < 8, car.Slip())


	local out = {}
	for i, what in { {}, { Flat = { 3 } }, { Rim = { 3 } } } do
		car = Car(name, 60, nil, nil, Broken(what))
		car.At(car.Top * 0.75)
		car.Gas, car.Wheel = 1, 1
		local worst = 0
		car.Run(2.5, function() worst = math.max(worst, math.abs(car.Tail())) end)
		out[i] = worst
		car.Wheel = 0
		car.Run(2.5)
		Check(`{name}: it can be caught again ({i})`, math.abs(car.Tail()) < 4 and math.abs(car.Spin) < 0.35, car.Tail())
	end
	Check(`{name}: a rear flat slides out further in a bend`, out[2] > out[1] + 1 and out[3] > out[2] and out[3] < 35, out[2] - out[1])
	car = Car(name, 60, nil, nil, Broken({ Flat = { 4 } }))
	car.At(math.min(car.Top * 0.8, 60))
	car.Gas, car.Wheel, car.Hand = 1, 1, true
	car.Run(1)
	car.Hand = false
	local slid = 0
	car.Run(3, function() slid = math.max(slid, math.abs(car.Slip())) end)
	car.Wheel = 0
	car.Run(3)
	Check(`{name}: a drift on a rear flat stays a drift, and ends`, slid > 12 and slid < 75 and math.abs(car.Slip()) < 6, slid)


	local top, seen
	for _, what in { { Engine = 0.5 }, { Engine = 1 }, { Flat = { 1 } }, { Rim = { 1, 2, 3, 4 }, Engine = 1, Steer = 1, Bent = { 1, 1, 1, 1 } } } do
		local broken = Broken(what)
		car = Car(name, 60, nil, nil, broken)
		car.Gas = 1
		car.Run(25)
		top, seen = car.Top * CarWear.Limits(broken), car.Speed()
		Check(`{name}: no faster than the server lets it`, seen < top * 1.03, seen / top)
		Check(`{name}: and it gets there`, seen > top * 0.6, seen / top)
	end
	for _, what in { { Engine = 1 }, { Rim = { 1, 2, 3, 4 }, Engine = 1 }, { Rim = { 1, 2, 3, 4 }, Engine = 1, Steer = 1, Bent = { 1, 1, 1, 1 } } } do
		for _, ground in { 1, 0.58 } do
			car = Car(name, 60, nil, ground, Broken(what))
			car.Random = math.random
			car.Slope, car.Gas = math.sin(math.rad(15)), 1
			car.Run(4)
			local whole = Car(name, 60, nil, ground)
			whole.Slope, whole.Gas = car.Slope, 1
			whole.Run(4)
			if whole.Along() > 5 then Check(`{name}: a limp gets up a 15 degree hill, ground {ground}`, car.Along() > 5, car.Along()) end
		end
	end
	car = Car(name, 60, nil, nil, Broken({ Rim = { 1, 2, 3, 4 }, Engine = 1 }))
	car.Gas = -1
	car.Run(4)
	Check(`{name}: and it still backs out`, car.Along() < -15, car.Along())
	local quick = {}
	for i, hurt in { 0, 0.3, 0.6, 1 } do
		car = Car(name, 60, nil, nil, Broken({ Engine = hurt }))
		car.Gas = 1
		while car.Along() < car.Top * 0.4 and car.Time < 30 do car.Frame() end
		quick[i] = car.Time
	end
	Check(`{name}: the sicker the engine the slower it pulls away`, quick[1] < quick[2] and quick[2] < quick[3] and quick[3] < quick[4] and quick[4] < 20, quick[4])
	if only or name == "Edan Classic" or name == "Konig Agera" or name == "Brute Bastion" then
		print(string.format("%-16s pull %4.1f front %4.1f rear studs in 2 s   held %.1f/%.1f/%.1f whole %.1f flat %.1f broken   tail %.0f/%.0f/%.0f   to 40%% %.1f/%.1f/%.1f/%.1f s", name, front[1], front[3],
			held.Keys, held.Stick, held.Phone, held["a front flat"], held["everything broken"], out[1], out[2], out[3], quick[1], quick[2], quick[3], quick[4]))
	end
end

if failed == 0 then print("carwear ok") else print(failed .. " failed") process.exit(1) end
