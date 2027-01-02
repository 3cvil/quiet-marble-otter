



local process = require("@lune/process")
local sim = require("./carsim")
local Car, CARS, G, MPH = sim.Car, sim.Cars, sim.G, sim.MPH
local CarCharacter, CarGears, CarTyre, CarSteer = sim.CarCharacter, sim.CarGears, sim.CarTyre, sim.CarSteer
type Shop = { Pull: number?, Top: number?, Brakes: number?, Grip: number?, Loose: number? }

local failed, only = 0, process.args[1]
local function Check(name: string, ok: boolean, seen: any?)
	if ok then return end
	failed += 1
	print("FAIL " .. name .. (if seen == nil then "" else "   got " .. (if type(seen) == "number" then string.format("%.2f", seen) else tostring(seen))))
end

local function Drive(name: string, fps: number, shop: Shop?)
	local seen: { [string]: number } = {}
	local character = CarCharacter.ByName[name]
	local car = Car(name, fps, shop)
	local top = car.Top

	car.Gas = 1
	local worstSlip = 0
	while car.Along() < 0.95 * top and car.Time < 15 do
		car.Frame()
		if not seen.To30 and car.Along() >= 30 * MPH then seen.To30 = car.Time end
	end
	seen.ToTop = car.Time
	car.Run(4)
	seen.Top = car.Along() / MPH
	seen.Gear = car.State.Box.Gear

	local z = car.Z
	car.Gas = -1
	local t = car.Time
	while car.Along() > 1 and car.Time - t < 10 do car.Frame() end
	seen.Brake, seen.BrakeG = car.Z - z, (top / (car.Time - t)) / G
	car.Gas = 0
	car.Run(1)
	seen.Rest = car.Speed()

	car = Car(name, fps, shop)
	car.At(top)
	t = car.Time
	while car.Along() > top / 2 and car.Time - t < 20 do car.Frame() end
	seen.Roll = car.Time - t

	for _, share in { 0.3, 0.6, 1 } do
		car = Car(name, fps, shop)
		car.At(top * share)
		car.Gas, car.Wheel = share * share, 1
		if share == 1 then car.Gas = 1 end
		car.Run(1.5, function() worstSlip = math.max(worstSlip, math.abs(car.Tail())) end)
		seen["Ring" .. share * 10] = car.Speed() / math.max(math.abs(car.Spin), 0.01)
		if share == 1 then
			seen.Hold, seen.Tail = car.Speed() * car.Spin / G, car.Tail()
			car.Run(6, function() worstSlip = math.max(worstSlip, math.abs(car.Tail())) end)
			seen.Kept = car.Speed() / top
		end
	end
	seen.WorstSlip = worstSlip

	car = Car(name, fps, shop)
	car.At(top * 0.4)
	car.Gas, car.Wheel, seen.Kick = 1, 1, 0
	car.Run(2.5, function() seen.Kick = math.max(seen.Kick, math.abs(car.Tail())) end)

	seen.Nudge, seen.NudgeTop = 0, 0
	for _, share in { 0.25, 0.5, 0.75, 1 } do
		car = Car(name, fps, shop)
		car.At(top * share)
		car.Gas = if share == 1 then 1 else share * share
		car.Run(0.3)
		local from = car.Yaw
		car.Wheel = 1
		car.Run(0.1)
		car.Wheel = 0
		car.Run(1)
		seen.Nudge, seen.NudgeTop = math.max(seen.Nudge, math.deg(car.Yaw - from)), math.deg(car.Yaw - from)
	end
	car = Car(name, fps, shop)
	car.At(top)
	car.Gas, car.Wheel, seen.Calm = 1, 1, 0
	car.Run(2, function() seen.Calm = math.max(seen.Calm, math.deg(car.Spin)) end)

	car = Car(name, fps, shop)
	car.At(top * 0.5)
	car.Gas, car.Wheel, t = 0.25, 1, car.Time
	local yaw = car.Yaw
	while car.Yaw - yaw < math.pi / 2 and car.Time - t < 6 do car.Frame() end
	seen.Corner = car.Time - t

	car.Wheel, t = 0, car.Time
	local still
	car.Run(2, function() if math.abs(car.Spin) > 0.12 or math.abs(car.Tail()) > 1.5 then still = nil else still = still or car.Time - t end end)
	seen.Straight = still or 99

	car = Car(name, fps, shop)
	car.Gas, car.Wheel, car.Hand = 1, 1, true
	car.Run(1.6)
	yaw = car.Yaw
	local fromX, fromZ = car.X, car.Z
	seen.Strays = 0
	car.Run(3, function() seen.Strays = math.max(seen.Strays, math.sqrt((car.X - fromX) ^ 2 + (car.Z - fromZ) ^ 2)) end)
	seen.Donut = (car.Yaw - yaw) / 3
	car.Wheel = 0
	car.Run(0.8)
	seen.DonutEnds = math.abs(car.Spin) + car.Speed()

	car = Car(name, fps, shop)
	car.At(math.min(top * 0.9, 60))
	car.Gas, car.Wheel, car.Hand = 1, 1, true
	car.Run(0.6)
	local least, most, was = 999, 0, car.Speed()
	car.Run(0.6, function() least, most = math.min(least, car.Slip()), math.max(most, car.Slip()) end)
	seen.HeldLeast, seen.HeldMost, seen.HeldSpeed, seen.HeldSlows = least, most, car.Speed() / top, (was - car.Speed()) / 0.6
	car.Hand = false
	car.Run(1)
	least, most = 999, 0
	car.Run(4, function() least, most = math.min(least, car.Slip()), math.max(most, car.Slip()) end)
	seen.DriftLeast, seen.DriftMost, seen.DriftSpeed = least, most, car.Speed() / top
	car.Wheel, t = 0, car.Time
	still = nil
	car.Run(2.5, function() if math.abs(car.Slip()) > 4 or math.abs(car.Spin) > 0.3 then still = nil else still = still or car.Time - t end end)
	seen.Caught = still or 99

	seen.Up = 99
	for _, try in { { 21, 1, 1 }, { -21, -1, 1 }, { 15, 1, 0.58 }, { 7, 1, 0.58 } } do
		car = Car(name, fps, shop, try[3])
		car.Slope, car.Gas = math.sin(math.rad(try[1])), try[2]
		car.Run(2)
		seen.Up = math.min(seen.Up, car.Along() * try[2])
		car.Vx, car.Vz, car.Gas = 0, 0, 0
		car.State.Engine = 0
		car.Run(2)
		seen.Stands = math.max(seen.Stands or 0, car.Speed())
	end

	car = Car(name, fps, shop)
	car.At(top * 0.95)
	car.Gas, car.Wheel, car.Hand = 1, 1, true
	car.Run(0.5)
	car.Wheel, seen.KeptSwing = 0, 0
	car.Run(3, function() if car.Speed() > 16 then seen.KeptSwing = math.max(seen.KeptSwing, -car.Slip()) end end)
	seen.KeptOn = car.Speed()

	for key, by in { Light = -0.4, Firm = -0.9 } do
		car = Car(name, fps, shop)
		car.Keys = false
		car.At(top * 0.9)
		car.Gas, car.Wheel, car.Hand = 1, 1, true
		car.Run(0.25)
		car.Hand = false
		car.Run(1)
		car.Wheel = by
		car.Run(if key == "Light" then 1.5 else 2.3)
		seen[key] = if car.State.Drifting then car.Slip() else 0
	end

	car = Car(name, fps, shop)
	car.At(-40)
	car.Gas, car.Hand, car.Wheel = -1, true, 1
	car.Run(0.5)
	car.Run(1.5, function() if car.Along() > 8 then car.Hand, car.Gas, car.Wheel = false, 1, 0 end end)
	car.Run(1)
	seen.Flick, seen.FlickSlip = car.Along() / MPH, math.abs(car.Slip())

	car = Car(name, fps, shop)
	car.At(top * 0.7)
	car.Gas = 1
	car.Vx += 18
	car.Spin += 3
	car.Shake = 0.6
	local from, swung = car.X, car.Yaw
	car.Run(0.5)
	seen.Shoved, seen.Swung = car.X - from, math.deg(car.Yaw - swung)
	car.Run(1.3)
	seen.Hit = math.abs(car.Slip()) + math.abs(car.Spin) * 10

	car = Car(name, fps, shop)
	car.At(math.min(top * 0.9, 60))
	car.Gas, car.Wheel = 1, 1
	car.Run(0.3)
	car.Hand = true
	car.Run(0.1)
	car.Hand = false
	car.Run(1.3)
	seen.Tapped = if car.State.Drifting then car.Slip() else 0

	car.Wheel = -1
	car.Run(0.2)
	seen.Touch = seen.Tapped - car.Slip()
	least = 99
	car.Run(0.35, function() least = math.min(least, if car.State.Drifting then car.Slip() else -99) end)
	seen.Countered = least
	seen.Over = 0
	car.Run(1.6, function() seen.Over = math.max(seen.Over, -car.Slip()) end)
	seen.Straightened = car.State.Drifting

	car = Car(name, fps, shop)
	car.At(math.min(top * 0.9, 60))
	car.Gas, car.Hand = 1, true
	car.Run(0.12)
	car.Hand = false
	car.Run(0.15)
	car.Wheel = 1
	car.Run(1)
	seen.Late = if car.State.Drifting then car.Slip() else 0
	car.Hand = true
	car.Run(0.4)
	car.Wheel = -1
	car.Run(0.5)
	seen.HeldAgainst = if car.State.Drifting then car.Slip() else -99
	car.Hand = false
	car.Run(0.1)
	car.Hand = true
	car.Run(0.15)
	car.Hand = false
	car.Run(1)
	seen.Pulled = if car.State.Drifting then -car.Slip() else 0

	car = Car(name, fps, shop)
	car.At(45)
	car.Gas, car.Wheel, car.Hand = 1, 1, true
	car.Run(0.4)
	car.Hand = false
	seen.Caught1 = 99
	for _ = 1, 4 do
		for _, bit in { { 0.5, 1, 1 }, { 0.3, -1, 1 }, { 0.2, 1, 1 }, { 0.3, 0, 1 }, { 0.3, 1, 0 } } do
			car.Wheel, car.Gas = bit[2], bit[3]
			car.Run(bit[1], function() seen.Caught1 = math.min(seen.Caught1, if car.State.Drifting then car.Slip() else -99) end)
		end
	end
	seen.Worst = car.Worst
	return seen
end



type Bend = { Wide: number, In: number, Peak: number, Slid: number, Over: number, Straight: number }
local function Slide(name: string, fps: number, radius: number, pull: number, late: number, keys: boolean, lead: number): Bend
	local car = Car(name, fps)
	car.Keys = keys
	car.At(math.min(40 * MPH, car.Top * 0.95))
	car.Gas = 1
	local FROM, ends = 60, 60 + radius * math.pi / 2
	local function Way(s: number): (number, number, number)
		if s < FROM then return 0, s, 0 end
		local a = (s - FROM) / radius
		if s < ends then return radius - radius * math.cos(a), FROM + radius * math.sin(a), a end
		return radius + s - ends, FROM + radius, math.pi / 2
	end
	local seen: Bend = { Wide = 0, In = 0, Peak = 0, Slid = 0, Over = 0, Straight = 0 }
	local s, eyes, pulled, out, inside, pressed = 0, {}, nil :: number?, nil :: number?, 0, 0
	while s < ends + 150 and car.Time < 14 do
		local least, at = math.huge, s
		for ahead = 0, 12 do
			local x, z = Way(s + ahead)
			local far = (x - car.X) ^ 2 + (z - car.Z) ^ 2
			if far < least then least, at = far, s + ahead end
		end
		s = at
		local x, z, way = Way(s)
		local right = (car.X - x) * math.cos(way) - (car.Z - z) * math.sin(way)
		if s > FROM then seen.Wide, seen.In = math.max(seen.Wide, -right), math.max(seen.In, right) end
		local aimX, aimZ = Way(s + 10 + car.Speed() * 0.45)
		local off = math.atan2(aimX - car.X, aimZ - car.Z) - math.atan2(car.Vx, car.Vz) - math.rad(car.Slip()) * (if s > ends then 1 else 0.3)
		table.insert(eyes, math.atan2(math.sin(off), math.cos(off)))
		off = if #eyes > late * fps then table.remove(eyes, 1) :: number else 0
		if not pulled and s > FROM - lead * car.Speed() then pulled = car.Time end
		car.Hand = pulled ~= nil and car.Time - pulled < pull
		if pulled and car.Time - pulled < math.max(pull, 0.25) then car.Wheel = 1
		elseif not keys then car.Wheel = math.clamp(off * 3, -1, 1)
		else
			local key = if math.abs(off) < 0.07 then 0 else math.sign(off)
			pressed += 1 / fps
			if key ~= car.Wheel and pressed > 0.12 then car.Wheel, pressed = key, 0 end
		end
		car.Frame()
		local slip = car.Slip()
		seen.Peak = math.max(seen.Peak, math.abs(slip))
		if s > FROM and s < ends then
			inside += 1
			if slip > 15 then seen.Slid += 1 end
		elseif s >= ends then
			out = out or car.Time
			seen.Over = math.max(seen.Over, -slip)
			if math.abs(slip) > 10 then seen.Straight = car.Time - out end
		end
	end
	seen.Slid /= math.max(inside, 1)
	return seen
end
local function Learned(name: string, fps: number, radius: number, pull: number, late: number, keys: boolean): Bend
	local best: Bend? = nil
	for _, lead in { 0, 0.2, 0.4 } do
		local seen = Slide(name, fps, radius, pull, late, keys, lead)
		if not best or seen.Wide + seen.In < best.Wide + best.In then best = seen end
	end
	return best :: Bend
end


local function Pull(name: string, gas: number): (number, number)
	local car = Car(name, 60)
	car.At(car.Top * 0.9)
	car.Gas, car.Hand = gas, true
	local was = car.Speed()
	car.Run(0.5)
	local slows = (was - car.Speed()) / 0.5 / G
	local rolls = 0
	for _, up in { 21, -21 } do
		car = Car(name, 60)
		car.Slope, car.Hand, car.Gas = math.sin(math.rad(up)), true, gas
		car.At(if up > 0 then -10 else 10)
		car.Run(4)
		rolls = math.max(rolls, car.Speed())
	end
	return slows, rolls
end

local names = {}
for name in CARS do table.insert(names, name) end
table.sort(names)
if only then names = { only } end


for name in CARS do Check(name .. " has a character", CarCharacter.ByName[name] ~= nil) end
for name in CarCharacter.ByName do Check(name .. " is a car", CARS[name] ~= nil) end
do
	local last, peak = 0, 0
	for i = 0, 400 do
		local hold = CarTyre.Hold(i / 100)
		Check("the grip curve has no step", math.abs(hold - last) < 0.02 or i == 0, i)
		if i <= 100 then Check("grip builds", hold >= last - 1e-9, i) else Check("then goes, and never comes back up", hold <= last + 1e-9, i) end
		last, peak = hold, math.max(peak, hold)
	end
	Check("the top of it is all the grip", math.abs(peak - 1) < 1e-6, peak)
	Check("sliding keeps most of it", math.abs(last - CarTyre.Kept) < 1e-6, last)
	for _, keys in { true, false } do
		local a, b = 0, 0
		for _ = 1, 3 do a = CarSteer.Step(a, 1, keys, 0.5, 1 / 30) end
		for _ = 1, 24 do b = CarSteer.Step(b, 1, keys, 0.5, 1 / 240) end
		Check("steering is as quick at any frame rate", math.abs(a - b) < 0.01, a - b)
	end
	Check("a flick of the stick is calmer at speed", CarSteer.Step(0, 1, false, 1, 0.05) < 0.2 and CarSteer.Step(0, 1, false, 0, 0.05) > 0.25)
	Check("snow laid on a pavement grips like the pavement", CarTyre.Ground({ Name = "Snow" }, "Concrete") == 1)
	Check("on a lawn it's snow", CarTyre.Ground({ Name = "Snow" }, "LeafyGrass") < 0.7 and CarTyre.Ground({ Name = "Snow" }) < 0.7)
	Check("a stick is fine near the middle", CarSteer.Step(0, 0.3, false, 0, 1) < 0.2)
	Check("and full at the end", CarSteer.Step(0, 1, false, 0, 1) == 1)
	Check("at the top it only goes part of the way", CarSteer.Step(0, 1, true, 1, 5) < 0.5 and CarSteer.Step(0, 1, true, 0.2, 5) == 1)
	Check("but a drift gets all of it", CarSteer.Step(0, 1, true, 1, 5, true) == 1)
	Check("a broken stick steers nowhere", CarSteer.Step(0.5, 0 / 0, false, 0, 1) == 0)
end
for name, character in CarCharacter.ByName do
	for _, gas in { 0, 0.3, 0.6, 1 } do
		for share = 0.02, 1.1, 0.02 do
			local box, changes = CarGears.New(), 0
			for i = 1, 240 do
				local was = box.Gear
				CarGears.Step(box, character, 80, 80 * share, gas, i / 60, 1 / 60)
				if i > 120 and was ~= box.Gear then changes += 1 end
			end
			Check(`{name} hunts between gears at {share}, gas {gas}`, changes == 0, changes)
			local revs, gear = CarGears.At(character, 80, 80 * share, gas)
			Check(`{name}: revs from outside`, revs >= CarGears.Idle and revs <= 1 and gear >= 0 and gear <= character.Gears, revs)
		end
	end
end

for name, character in CarCharacter.ByName do
	local box, clock = CarGears.New(), 0
	local function Drive(from: number, to: number, seconds: number, throttle: number, each: (() -> ())?)
		for i = 0, seconds * 60 do
			clock += 1 / 60
			CarGears.Step(box, character, 80, from + (to - from) * i / (seconds * 60), throttle, clock, 1 / 60)
			if each then each() end
		end
	end
	Drive(0, 50, 5, 1)
	local gear, rose = box.Gear, false
	Drive(50, 50, 0.2, 0)
	Drive(50, 2, 1.5, -1, function()
		if box.Gear > gear then rose = true end
		gear = box.Gear
	end)
	Check(`{name}: changes down while braking`, not rose and box.Gear <= 2, box.Gear)
end

for _, bad in { 0 / 0, math.huge, -math.huge } do
	local revs = CarGears.At(CarCharacter.ByName["Edan Classic"], 80, bad, 1)
	Check("a broken speed gives no broken revs", revs == revs and revs <= 1, revs)
end


local results = {}
for _, name in names do
	local character, spec = CarCharacter.ByName[name], CARS[name]
	local seen = Drive(name, 60)
	results[name] = seen
	if character.Kind == "Armoured" then
		Check(name .. ": is slow and heavy", seen.Top < 36 and seen.To30 > 3.5 and seen.Corner > 1.45 and seen.Brake / (seen.Top * MPH) ^ 2 > 0.011, `{seen.Top} mph, {seen.To30} s, corner {seen.Corner} s, stops in {seen.Brake}`)
	end
	local top = math.round(CarCharacter.TopSpeed(spec[1]) * character.Top)
	local old = top * 0.95 / (CarCharacter.Acceleration(spec[2]) * character.Pull)
	Check(name .. ": as quick as before, within a fifth", math.abs(seen.ToTop / old - 1) < 0.2, seen.ToTop / old)
	Check(name .. ": top speed as before", math.abs(seen.Top - top) < 1.2, seen.Top - top)
	Check(name .. ": top gear at the top", seen.Gear == character.Gears, seen.Gear)
	Check(name .. ": brakes", math.abs(seen.BrakeG / character.Brake - 1) < 0.12, seen.BrakeG)
	Check(name .. ": stays stopped", seen.Rest < 0.1, seen.Rest)
	Check(name .. ": gets up a steep ramp", seen.Up > 12, seen.Up)
	Check(name .. ": and stands on it", seen.Stands < 1.5, seen.Stands)
	Check(name .. ": rolls on", seen.Roll > 1.7 and seen.Roll < 5, seen.Roll)
	Check(name .. ": gets round a side street at a third of its speed", seen.Ring3 < 18.5, seen.Ring3)
	Check(name .. ": bends gently flat out", seen.Ring10 < 135, seen.Ring10)
	Check(name .. ": never past what its tyres hold", seen.Hold < character.Hold * 1.15 + 0.03 and seen.Hold > character.Hold * 0.25, seen.Hold)
	Check(name .. ": no spinning out in a bend", seen.WorstSlip < character.Tail + 9, seen.WorstSlip)
	Check(name .. ": on the gas the back never gets away", seen.Kick < character.Tail * 1.5 + 5, seen.Kick)
	Check(name .. ": comes round in good time", seen.Corner < 1.75, seen.Corner)
	Check(name .. ": a tap is a nudge", seen.Nudge < 3.6 and seen.NudgeTop > 0.6 and seen.NudgeTop < 2.2, `{seen.Nudge}, {seen.NudgeTop}`)
	Check(name .. ": calm at its top speed", seen.Calm > 25 and seen.Calm < 65, seen.Calm)
	Check(name .. ": and straightens", seen.Straight < 0.9, seen.Straight)
	Check(name .. ": the handbrake holds its angle", seen.HeldLeast > character.Held - 14 and seen.HeldMost < character.Held + 8, `{seen.HeldLeast} to {seen.HeldMost}`)
	Check(name .. ": and the gas does", seen.DriftLeast > character.Drift - 14 and seen.DriftMost < character.Drift + 8, `{seen.DriftLeast} to {seen.DriftMost}`)
	Check(name .. ": a drift keeps going", seen.DriftSpeed > 0.55 and seen.DriftSpeed < 1.02, seen.DriftSpeed)
	Check(name .. ": and is caught", seen.Caught < 1.6, seen.Caught)
	Check(name .. ": spins round out of reverse", seen.Flick > 5 and seen.FlickSlip < 12, `{seen.Flick} mph, {seen.FlickSlip} degrees`)
	Check(name .. ": gets over a knock", seen.Hit < 8, seen.Hit)
	Check(name .. ": is shoved and swung by it, not spun", seen.Shoved > 1.2 and seen.Shoved < 9 and seen.Swung > 4 and seen.Swung < 50, `{seen.Shoved} studs, {seen.Swung} degrees`)
	if character.Drive == "Front" then
		Check(name .. ": front wheels can't do a donut", math.abs(seen.Donut) < 0.05 and seen.Strays < 1, seen.Donut)
	else
		Check(name .. ": a donut goes round", seen.Donut > 2 and seen.Donut < 3.2, seen.Donut)
		Check(name .. ": and stays where it is", seen.Strays < 18, seen.Strays)
		Check(name .. ": and ends with the wheel let go", seen.DonutEnds < 2, seen.DonutEnds)
	end
	Check(name .. ": a tap of the handbrake starts a drift", seen.Tapped > character.Drift - 12, seen.Tapped)
	Check(name .. ": lasts through taps against it, a moment without the wheel, and off the gas", seen.Caught1 > character.Drift * 0.12, seen.Caught1)
	Check(name .. ": held against for long it straightens and doesn't come out on the other side", not seen.Straightened and seen.Over < 9, seen.Over)
	Check(name .. ": a touch against a drift hardly moves it", seen.Touch < 7, seen.Touch)
	Check(name .. ": and half a second of it only catches it", seen.Countered > character.Drift * 0.35, seen.Countered)
	Check(name .. ": on the handbrake too", seen.HeldAgainst > character.Drift * 0.35, seen.HeldAgainst)
	Check(name .. ": the handbrake kept on with the wheel let go stops it", seen.KeptOn < 1, seen.KeptOn)
	Check(name .. ": and straight, not swung round", seen.KeptSwing < 8, seen.KeptSwing)
	Check(name .. ": a stick lightly against it keeps the slide", seen.Light > character.Drift * 0.45, seen.Light)
	Check(name .. ": and firmly ends it", seen.Firm == 0, seen.Firm)
	Check(name .. ": pulling it again throws it over", seen.Pulled > character.Drift - 14, seen.Pulled)
	Check(name .. ": steering just after the tap still starts one", seen.Late > character.Drift - 14, seen.Late)
	local heavy = character.Kind == "Armoured"
	for _, gas in { 0, 1 } do
		local slows, rolls = Pull(name, gas)
		Check(`{name}: the handbrake slows it, gas {gas}`, slows > (if heavy then 0.13 else 0.29) and slows < character.Brake * 1.05, slows)
		Check(`{name}: and holds it on a slope`, rolls < (if gas > 0 then 1.5 else 0.5), rolls)
	end
	Check(name .. ": sliding, the handbrake takes speed off too, and not all of it", seen.HeldSlows > (if heavy then 9 else 14) and seen.HeldSlows < 26, seen.HeldSlows)
	for _, try in { { 45, 0.15, 0.2, true }, { 45, 0.5, 0.2, true }, { 60, 0.3, 0.25, true }, { 45, 0.3, 0.2, false } } :: { { any } } do
		local bend = Learned(name, 60, table.unpack(try))
		local what = `{name}, {if try[4] then "keys" else "stick"}, bend of {try[1]}, handbrake {try[2]} s`
		if only then print(what, bend) end
		Check(what .. ": slides round it", bend.Slid > 0.3, bend.Slid)
		Check(what .. ": doesn't swerve wide", bend.Wide < 18, bend.Wide)
		Check(what .. ": or cut right across", bend.In < 34, bend.In)
		Check(what .. ": no spin", bend.Peak < character.Held + 6, bend.Peak)
		Check(what .. ": and no fishtail out of it", bend.Over < 13 and bend.Straight < (if heavy then 3.2 else 2), `{bend.Over} degrees, {bend.Straight} s`)
	end
	if only then for key, value in seen do print(string.format("%-12s %s", key, tostring(value))) end end
end


for name, spec in CARS do
	local character, big = CarCharacter.ByName[name], spec[5] == true
	local spring, bar = if big then 6000 else 4873, if big then 16000 else 12995
	local half, base, high = if big then 4.4 else 3.5, spec[3] + spec[4], 2.5
	local weight = (if big then 150 else 122) * character.Mass * G
	for setup, by in { Factory = { 1, 1.3, 0 }, Race = { 2.2, 2.5, 0.8 } } do
		local k, b = spring * character.Spring * by[1], bar * character.Bars * by[2]
		local lean = math.deg(weight * character.Hold * high / (4 * k * half * half + 4 * b * 3.6 * 3.6 - weight * high))
		local dive = math.deg(weight * character.Brake * high / (k * base * base - weight * high))
		local beats = math.sqrt(4 * k * G / weight) / (2 * math.pi)
		Check(`{name}, {setup}: leans in a bend, not onto its door`, lean > (if setup == "Race" then 0.6 else 1.8) and lean < 8, lean)
		Check(`{name}, {setup}: dips its nose braking`, dive > (if character.Kind == "Armoured" then 0.4 else 0.7) and dive < 7, dive)
		Check(`{name}, {setup}: neither floats nor rattles`, beats > 1.25 and beats < 3.6, beats)

		local damp = character.Damp + (1 - character.Damp) * by[3]
		local left = math.exp(-damp * 2 * math.pi / math.sqrt(1 - damp ^ 2))
		Check(`{name}, {setup}: settles`, left < (if setup == "Race" then 0.01 else 0.07), left)
		Check(`{name}, {setup}: is still within two seconds`, math.log(50) / (damp * 2 * math.pi * beats) < 2, damp * beats)
	end

	local squash = (if big then 0.98 else 0.78) * character.Mass / character.Spring
	Check(name .. ": takes a kerb without hitting its stops", (squash + (if big then 1 else 0.9)) / squash > 1.6, squash)
	Check(name .. ": slides long before it tips", (half - math.rad(8) * high) / high > character.Hold * 1.15 * 1.05, half / high)
end


for _, name in if only then { only } else { "Edan Classic", "Stallion '65", "Konig Agera", "Brute Bastion", "Fennick ST", "Stallion Hooni" } do
	local base, character = results[name], CarCharacter.ByName[name]
	for _, fps in { 15, 20, 30, 240 } do
		local seen = Drive(name, fps)
		for _, key in { "ToTop", "Brake", "Ring10", "Corner", "Hold", "HeldSpeed", "DriftSpeed" } do
			Check(`{name} at {fps} frames: {key}`, math.abs(seen[key] / base[key] - 1) < (if fps <= 20 then 0.25 else 0.12), `{seen[key]} for {base[key]}`)
		end
		Check(`{name} at {fps} frames: no spinning out`, seen.WorstSlip < base.WorstSlip + 5 and seen.DriftMost < base.DriftMost + 6 and seen.Hit < 14
			and seen.Tapped > character.Drift - 12 and seen.Over < 10, `{seen.Tapped}, {seen.Over}, {seen.WorstSlip}, {seen.DriftMost}, {seen.Hit}`)
	end
	local race = Drive(name, 60, { Brakes = 1.65 })
	Check(name .. ": race brakes are worth the money", race.Brake < base.Brake * 0.75, race.Brake / base.Brake)
	local engine = Drive(name, 60, { Pull = 1.2 * 1.1, Top = 1.1 })
	Check(name .. ": the best engine and turbo too", engine.ToTop < base.ToTop * 0.93 and engine.Top > base.Top * 1.07, engine.ToTop / base.ToTop)
	local sticky = Drive(name, 60, { Grip = 1.15, Loose = 0.7 })
	Check(name .. ": sticky tyres corner harder", sticky.Hold > base.Hold * 1.08, sticky.Hold / base.Hold)
	local ice = Car(name, 60, nil, 0.58)
	ice.At(ice.Top * 0.8)
	ice.Gas, ice.Wheel = 1, 1
	local worst = 0
	ice.Run(4, function() worst = math.max(worst, math.abs(ice.Slip())) end)
	Check(name .. ": snow is slippery, and still no spin", worst < 24 and ice.Speed() * ice.Spin / G < base.Hold * 0.75, worst)
end

print(string.format("%-18s %5s %5s %5s %5s %6s %5s %5s %5s %5s %5s %5s %5s %5s", "", "top", "0-30", "to95", "stop", "roll", "r30%", "r60%", "rtop", "hold", "tail", "90deg", "held", "drift", "caught"))
for _, name in names do
	local s = results[name]
	print(string.format("%-18s %5.1f %5.2f %5.2f %5.1f %6.2f %5.1f %5.1f %5.1f %5.2f %5.1f %5.2f %5.1f %5.1f %5.2f", name, s.Top, s.To30 or 0, s.ToTop, s.Brake, s.Roll, s.Ring3, s.Ring6, s.Ring10, s.Hold, s.Tail, s.Corner, (s.HeldLeast + s.HeldMost) / 2, (s.DriftLeast + s.DriftMost) / 2, s.Caught))
end
if failed > 0 then error(failed .. " failed") end
print("cardrive ok")
