



local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local CLIENT = "src/ReplicatedStorage/Client/"
local NAN = 0 / 0
local failed = 0
local function Check(name: string, ok: boolean, seen: any?)
	if not ok then failed += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if seen == nil then "" else "   " .. tostring(seen)))
end


local clock = 100
local loaded: { [string]: any } = {}
local UIStyle = { Touch = function() return false end }
local camera = { CFrame = CFrame.new(0, 5, 20) }
local spawned: { any } = {}
local folder = { GetChildren = function() return spawned end }
local player: any = { Character = nil }
local Workspace: any = {
	Gravity = 70, CurrentCamera = camera, Organised = { Other = { CarDealership = { FindFirstChild = function() return folder end } } },
	FindFirstChild = function(self, name) return self[name] end,
}
local environment: any = {
	Vector3 = Vector3, CFrame = CFrame, Enum = roblox.Enum,
	os = { clock = function() return clock end }, UserSettings = function() error("none here") end,
	game = { GetService = function(_, name)
		return if name == "Players" then { LocalPlayer = player } elseif name == "Workspace" then Workspace else { WaitForChild = function(_, child) return child end }
	end },
}
environment.script = { Parent = { WaitForChild = function(_, name) return name end } }
local function Load(name: string): any
	if name == "UIStyle" then return UIStyle end
	if not loaded[name] then
		loaded[name] = luau.load(fs.readFile(CLIENT .. name .. ".luau"), { debugName = name, environment = environment })()
	end
	return loaded[name]
end
environment.require = Load

local CarEngineSound, CarCharacter, CarState, CarSense = Load("CarEngineSound"), Load("CarCharacter"), Load("CarState"), Load("CarSense")


local volumes, pitches = {}, {}

local function Loud(engine, revs, load, full): number
	table.clear(volumes)
	CarEngineSound.Mix(engine, revs, load, full, volumes, pitches)
	local sum = 0
	for i, layer in engine.Layers do sum += (volumes[i] * layer.Loud) ^ 2 end
	return math.sqrt(sum)
end

for name, engine in CarEngineSound.Engines do
	local sound, jump, off, toy, most = true, 0, 0, 0, 0
	for _, load in { 0, 0.3, 1 } do
		local last = nil
		for i = 0, 200 do
			local revs = i / 200
			local loud = Loud(engine, revs, load, true)
			off = math.max(off, math.abs(loud / CarEngineSound.Level(engine, revs, load) - 1))
			if not (loud > 0.01 and loud < 0.3) then sound = false end
			local now = table.clone(volumes)
			for at, volume in now do
				most = math.max(most, volume)
				if last then jump = math.max(jump, math.abs(volume - last[at]) * engine.Layers[at].Loud) end

				if name ~= "Electric" and volume * engine.Layers[at].Loud > loud * 0.3 and (pitches[at] > 2.1 or pitches[at] < 0.45) then toy += 1 end
			end
			last = now
		end
	end
	Check(name .. ": never silent, never a shout", sound)
	Check(name .. ": as loud as it's meant to be at all revs", off < 0.02, off)
	Check(name .. ": no step as the revs climb", jump < 0.02, jump)
	Check(name .. ": no recording stretched into a toy", toy == 0, toy)
	Check(name .. ": no volume Roblox would cut off", most < 8, most)
	Check(name .. ": louder with the foot down, and as it revs", Loud(engine, 0.5, 1, true) > Loud(engine, 0.5, 0, true) * 1.3 and Loud(engine, 1, 1, true) > Loud(engine, 0, 1, true) * 1.3)
	local far = Loud(engine, 0.6, 1, false)
	local heard = 0
	for _, volume in volumes do if volume > 0 then heard += 1 end end
	Check(name .. ": one recording further off, as loud", heard == 1 and math.abs(far / Loud(engine, 0.6, 1, true) - 1) < 0.05)
	local broken = false
	for _, revs in { NAN, -5, 40, math.huge } do
		for _, load in { NAN, -3, 9, math.huge } do
			CarEngineSound.Mix(engine, revs, load, true, volumes, pitches)
			for i in engine.Layers do
				if not (volumes[i] >= 0 and volumes[i] <= 8 and pitches[i] > 0 and pitches[i] < 3) then broken = true end
			end
		end
	end
	Check(name .. ": a broken number never gets out", not broken)
end
for name, character in CarCharacter.ByName do
	if not CarEngineSound.Engines[character.Sound] then Check(name .. " has an engine", false, character.Sound) end
end


local function Part(name: string, position: any, size: any): any
	local part = { Name = name, Position = position, CFrame = CFrame.new(position), Size = size, Parent = true, AssemblyLinearVelocity = Vector3.zero, AssemblyAngularVelocity = Vector3.zero }
	function part.IsA(_, class) return class == "BasePart" end
	return part
end
local function Find(self, name) return rawget(self, "Kids")[name] end
local function Car(name: string, at: number): any
	local attributes: any = { Pedal = "Lift" }
	local chassis = Part("Chassis", Vector3.new(at, 0, 0), Vector3.new(6, 1, 13))
	local seat = { Name = "DriverSeat", Occupant = nil }
	local engine = { GetAttribute = function(_, key) return if key == "forwardMaxSpeed" then 40 else nil end }
	local hubs, wheels = {}, { FindFirstChild = Find, Kids = {} }
	for i, wheel in { "WheelFL", "WheelFR", "WheelRL", "WheelRR" } do
		hubs[i] = Part("Wheel", Vector3.new(at, 0, 0), Vector3.new(3, 3, 3))
		wheels.Kids[wheel] = { FindFirstChild = Find, GetAttribute = function() return nil end, Kids = { Wheel = hubs[i] } }
	end
	local rig = { FindFirstChild = Find, Kids = { Chassis = chassis, Wheels = wheels, Engine = engine, DriverSeat = seat } }
	local car: any = {
		Name = name, Attributes = attributes, Chassis = chassis, Hubs = hubs, Seat = seat, Kids = { ["Car Rig"] = rig }, FindFirstChild = Find,
		GetAttribute = function(_, key) return attributes[key] end, IsA = function(_, class) return class == "Model" end,
		IsDescendantOf = function() return true end,
	}
	seat.IsDescendantOf = function(_, of) return of == car end

	function car.Move(speed: number, side: number, roll: number?)
		local velocity = Vector3.new(side, 0, -speed)
		chassis.AssemblyLinearVelocity = velocity
		for _, hub in hubs do
			hub.AssemblyLinearVelocity = velocity
			hub.AssemblyAngularVelocity = Vector3.new(-(roll or speed) / 1.5, 0, 0)
		end
	end
	return car
end
local function Run(car: any, seconds: number, each: ((any) -> ())?): any
	local s
	for _ = 1, seconds * 20 do
		clock += 0.05
		s = CarSense.Read(car)
		if each then each(s) end
	end
	return s
end

local car = Car("Edan Classic", 0)
local s = Run(car, 1)
Check("a car stood still idles", s.Revs < 0.05 and s.Load == 0, s.Revs)
car.Attributes.Pedal = "Gas"
local speed, changes, topGear, last, lowest = 0, 0, 0, 0, 1
Run(car, 12, function(now)
	speed = math.min(speed + 0.3, 57)
	car.Move(speed, 0)
	if now.ShiftedAt ~= last then
		last = now.ShiftedAt
		changes += 1
		if not now.UpShift then changes += 100 end
	end
	topGear = math.max(topGear, now.Gear)
	if speed > 20 then lowest = math.min(lowest, now.Revs) end
end)
Check("goes up through its gears once each on the way to top speed", topGear == 5 and changes <= 5, `gear {topGear}, {changes} changes`)
Check("revs stay up while it pulls", lowest > 0.25, lowest)
local before = last
Run(car, 5)
Check("holds its gear at a steady speed", s.ShiftedAt == before)
Check("rolling straight, no tyre slides", s.Wheels[1].Skid == 0 and s.Wheels[4].Skid == 0 and s.Wheels[4].Strain < 0.1)
car.Attributes.Pedal = "Lift"
s = Run(car, 1)
Check("off the gas there is no pull", s.Load < 0.05, s.Load)
car.Move(40, 25)
s = Run(car, 0.2)
Check("a car going sideways slides on its rear tyres", s.Wheels[3].Skid > 0.9, s.Wheels[3].Skid)
car.Move(3, 0, 50)
car.Attributes.Pedal = "Gas"
s = Run(car, 1)
Check("wheels spinning on the spot smoke, and rev it", s.Wheels[3].Skid > 0.9 and s.Revs > 0.3, s.Revs)
car.Move(40, 0, 0)
car.Attributes.Pedal = "Brake"
s = Run(car, 0.2)
Check("locked wheels slide", s.Wheels[3].Skid > 0.9)

car.Attributes.Pedal = "Gas"
car.Move(15, 0)
local steer = math.rad(35)
for i = 1, 2 do
	local way = Vector3.new(math.sin(steer), 0, -math.cos(steer))
	car.Hubs[i].AssemblyLinearVelocity = way * 15
	car.Hubs[i].AssemblyAngularVelocity = way:Cross(Vector3.yAxis) * -15 / 1.5
end
s = Run(car, 0.2)
Check("steered front wheels don't count as sliding", s.Wheels[1].Skid == 0, s.Wheels[1].Skid)
car.Move(NAN, NAN, NAN)
s = Run(car, 0.5)
Check("a car with broken speeds does no harm", s.Revs == s.Revs and s.Wheels[1].Skid == s.Wheels[1].Skid and s.Wheels[4].Strain == s.Wheels[4].Strain)
car.Move(0, 0)
car.Attributes.OnShow, car.Attributes.Pedal = true, "Gas"
s = Run(car, 1)
Check("revs freely at the car meet", s.Revs > 0.85, s.Revs)
car.Attributes.OnShow = nil


CarState.Car = car
CarState.Revs, CarState.Load, CarState.Gear, CarState.ShiftedAt = 0.12, -0.5, 2, clock
for _, wheel in CarState.Wheels do wheel.Contact, wheel.Slip = true, 0.5 end
car.Move(40, 0)
s = Run(car, 0.1)
Check("idling is no revs, and engine braking no pull", s.Revs == 0 and s.Load == 0 and s.Gear == 2)
Check("at the end of its grip a tyre sings but doesn't smoke", s.Wheels[1].Strain > 0.3 and s.Wheels[1].Skid == 0, s.Wheels[1].Strain)

for _, name in { "Edan Classic", "Bravado Gauntlet", "Konig Agera" } do
	local seenCar = Car(name, 50)
	seenCar.Attributes.Pedal = "Gas"
	seenCar.Move(40, 0)
	local hold = CarCharacter.ByName[name].Hold
	seenCar.Chassis.AssemblyAngularVelocity = Vector3.new(0, hold * Workspace.Gravity / 40, 0)
	local limit = Run(seenCar, 0.2).Wheels[3].Strain
	seenCar.Chassis.AssemblyAngularVelocity *= 0.6
	local easy = Run(seenCar, 0.2).Wheels[3].Strain
	Check(name .. ": a passenger hears the tyres as its driver does", math.abs(limit - s.Wheels[1].Strain) < 0.02 and easy == 0, `{limit} and {easy}`)
end
CarState.Wheels[3].Side = 22
s = Run(car, 0.1)
Check("each tyre is its own", s.Wheels[3].Skid == 1 and s.Wheels[4].Skid == 0)
CarState.Wheels[2].Side = -12
s = Run(car, 0.1)
Check("one front tyre scrubbing at full lock leaves no smoke or mark", s.Wheels[2].Skid == 0 and s.Wheels[2].Strain < 0.5, s.Wheels[2].Skid)
CarState.Wheels[1].Side = -12
s = Run(car, 0.1)
Check("both front tyres sliding do", s.Wheels[1].Skid > 0.3 and s.Wheels[2].Skid > 0.3, s.Wheels[2].Skid)
CarState.Wheels[1].Side, CarState.Wheels[2].Side = 0, 0
CarState.Wheels[3].Contact = false
s = Run(car, 0.1)
Check("in the air it does nothing to the road", s.Wheels[3].Skid == 0 and s.Wheels[3].Strain == 0)
CarState.Car = nil


local others = {}
for i = 1, 6 do
	others[i] = Car("Edan Classic", i * 14)
	others[i].Seat.Occupant = {}
end
others[6].Seat.Occupant = nil
local bicycle = Car("Kestrel BMX", 3)
bicycle.Attributes.Bicycle, bicycle.Seat.Occupant = true, {}
spawned = { others[4], others[1], others[6], bicycle, others[3], others[2], others[5] }
clock += 1
local ranked = CarSense.Ranked()
local full = 0
for _, one in ranked do if one.Full then full += 1 end end
Check("only cars with a driver, nearest first", #ranked == 5 and ranked[1].Car == others[1] and ranked[5].Car == others[5], #ranked)
Check("the nearest two in full", full == 2 and ranked[1].Full and ranked[2].Full, full)
player.Character = { FindFirstChildOfClass = function() return { SeatPart = others[5].Seat } end }
clock += 1
ranked = CarSense.Ranked()
Check("your own car always comes first", ranked[1].Car == others[5] and ranked[1].Mine and ranked[1].Full)
UIStyle.Touch = function() return true end
clock += 10
ranked = CarSense.Ranked()
full = 0
for _, one in ranked do if one.Full then full += 1 end end
Check("on a phone, one besides your own", full == 2 and CarSense.Quality() == 0.5, full)

print(if failed == 0 then "\nall good" else `\n{failed} FAILED`)
if failed > 0 then error("carsound_test failed") end
