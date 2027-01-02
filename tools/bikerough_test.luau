


local fs, luau = require("./gamefiles"), require("@lune/luau")
local Rough = luau.load(fs.readFile("src/ReplicatedStorage/Client/BikeRough.luau"), { debugName = "BikeRough", environment = { math = math } })()
local seed = 7
local function random(): number
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end
local function Run(rough: any, seconds: number, speed: number, what: { Rate: number?, Aiming: boolean?, Front: boolean?, Rear: boolean?, Fps: number? }): (number, number)
	local dt = 1 / (what.Fps or 60)
	local due, most, turned = 0, 0, 0
	for _ = 1, math.round(seconds / dt) do
		due += (what.Rate or 0) * dt
		local shots = math.floor(due)
		due -= shots
		Rough.Step(rough, shots, what.Aiming == true, what.Front == true, what.Rear == true, speed, dt, random)
		assert(rough.Steer == rough.Steer and rough.Turn == rough.Turn and rough.Grip == rough.Grip, "broken")
		most = math.max(most, math.abs(rough.Turn))
		turned += rough.Turn * dt
	end
	return most, turned
end
local function Calm(rough: any): boolean return rough.Steer == 1 and rough.Grip == 1 and rough.Back == 1 and rough.Turn == 0 end

local bike = Rough.New()
Run(bike, 5, 80, {})
assert(Calm(bike), "nobody shooting: as it always was")
local most = Run(bike, 2, 80, { Rate = 6 })
assert(bike.Steer > 1.5 and bike.Grip < 0.72 and bike.Back < 0.4 and most > 0.35 and most < 1.6, `shooting: {bike.Steer} {bike.Grip} {most}`)
Run(bike, 0.8, 80, {})
assert(bike.Steer > 1.4, "a second later it's still bad")
Run(bike, 2, 80, {})
assert(Calm(bike), `then it's over: {bike.Steer} {bike.Turn}`)
Run(bike, 2, 80, { Aiming = true })
assert(bike.Steer > 1.15 and bike.Steer < 1.3 and bike.Grip > 0.85, `aiming: some of it, {bike.Steer}`)
bike = Rough.New()
most = Run(bike, 2, 10, { Rate = 6 })
assert(Calm(bike) and most == 0, "crawling: nothing")
most = Run(bike, 2, 25, { Rate = 6 })
assert(most < 0.6 and bike.Steer < 1.25, `town speed: a little, {most} {bike.Steer}`)
for _, fps in { 15, 30, 240 } do
	bike = Rough.New()
	local worst, turned = Run(bike, 4, 90, { Rate = 15, Fps = fps })
	assert(worst <= 1.41 and math.abs(turned) < 1.6, `{fps}: {worst} {turned}`)
end
bike = Rough.New()
Run(bike, 3, 60, { Front = true })
assert(bike.Steer < 0.75 and bike.Grip == 1, "a flat front answers late")
most = Run(bike, 5, 60, { Front = true, Rear = true })
assert(most > 0.4 and most < 0.9 and bike.Back >= 0.15, `both flat: it wanders, {most}`)
Run(bike, 1, 60, {})
assert(Calm(bike), "mended")
for _, speed in { 0 / 0, math.huge, -1e9 } do Rough.Step(bike, 1, true, true, true, speed, 1 / 60, random) assert(bike.Turn == bike.Turn and bike.Steer == bike.Steer, "a broken speed") end
print("bikerough: ok")
