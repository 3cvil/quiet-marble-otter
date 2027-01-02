



local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum

local CLIENT = "src/ReplicatedStorage/Client/"
local failed = 0
local function Check(name: string, ok: boolean, seen: any?)
	if not ok then failed += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if seen == nil then "" else "   " .. tostring(seen)))
end


local clock, made, played, buzzed, emitted = 100, 0, 0, 0, 0
local ground = { Height = 0, Material = Enum.Material.Asphalt }
local somebody = false
local wall: number? = nil
local settings: { [string]: number } = { Particles = 1, Vibration = 1 }
local input = Enum.PreferredInput.Gamepad

local function New(class: string): any
	made += 1
	local object: any = roblox.Instance.new(class)
	if class == "Sound" then object.IsLoaded, object.Volume, object.PlaybackSpeed, object.Playing = true, 0.5, 1, false end
	return object
end
roblox.implementMethod("Instance", "WaitForChild", function(self, name) return self:FindFirstChild(name) or error(`{self.Name} has no {name}`) end)
roblox.implementMethod("Sound", "Play", function(self) played += 1 self.Playing = self.Looped end)
roblox.implementMethod("Sound", "Stop", function(self) self.Playing = false end)
roblox.implementMethod("HapticEffect", "Play", function() buzzed += 1 end)
roblox.implementMethod("HapticEffect", "SetWaveformKeys", function() end)
roblox.implementMethod("HapticEffect", "Stop", function() end)
local told: { [string]: () -> () } = {}
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function(self, name) return { Connect = function(_, run) told[self.Name .. name] = run end } end)
local cleared = 0
roblox.implementMethod("Trail", "Clear", function() cleared += 1 end)
roblox.implementMethod("ParticleEmitter", "Emit", function() emitted += 1 end)

local Real, SoundService, folder = New("Workspace"), New("SoundService"), New("Folder")
local cars: { any } = {}
for _, name in { "ExhaustSport", "ExhaustStraight" } do
	local group = New("SoundGroup")
	group.Name, group.Parent = name, SoundService
end
local rays, sweeps = 0, 0
do
	local at = Real
	for _, name in { "Organised", "Other", "CarDealership" } do
		local holder = New("Folder")
		holder.Name, holder.Parent = name, at
		at = holder
	end
	folder.Name, folder.Parent = "Spawned Cars", at
	New("Terrain").Parent = Real
end
local camera: any = { CFrame = CFrame.new(0, 8, 25) }
roblox.implementProperty("Folder", "ChildAdded", function() return { Connect = function() end } end)
roblox.implementProperty("Workspace", "CurrentCamera", function() return camera end)
local spawned = { GetChildren = function() return cars end }
local Workspace: any = {
	CurrentCamera = camera, Gravity = 70, Organised = { Other = { CarDealership = { FindFirstChild = function() return spawned end } } },
	FindFirstChild = function(self, name) return self[name] end,
}
function Workspace.Raycast(_, from, way)
	rays += 1
	if from.Y + way.Y > ground.Height then return nil end
	return { Position = Vector3.new(from.X, ground.Height, from.Z), Normal = Vector3.yAxis, Material = ground.Material, Instance = { Color = roblox.Color3.new(0.4, 0.3, 0.2) }, Distance = from.Y - ground.Height }
end
function Workspace.Blockcast(_, frame, _, way)
	sweeps += 1
	if not wall or way.X < wall then return nil end
	return { Position = Vector3.new(frame.X + wall, frame.Y, frame.Z), Normal = Vector3.new(-1, 0, 0), Material = Enum.Material.Concrete, Distance = wall,
		Instance = { FindFirstAncestorOfClass = function() return { FindFirstChildOfClass = function() return if somebody then {} else nil end } end } }
end

local character: any = nil
local heartbeats: { [any]: (number) -> () } = {}
local Heartbeat = { Connect = function(_, run)
	local one = {}
	heartbeats[one] = run
	return { Disconnect = function() heartbeats[one] = nil end }
end }
local later: { { At: number, Run: () -> () } } = {}
local loops: { thread } = {}
local rubber = 0
local loaded: { [string]: any } = {
	UIStyle = { Touch = function() return false end }, PlayerSettings = { Get = function(key) return settings[key] end },
	CarExit = { Shape = function() return { Half = 4, Top = 5 } end },
	CarFire = { Watch = function() end },
	CarMended = { Watch = function() end },
	Shards = { Throw = function() end, Rubber = function(_, _, _, count) rubber += count end },
	Breakables = { Sounds = { BigWindow = "rbxassetid://1" } },
}
local environment: any = {
	Vector3 = Vector3, Vector2 = roblox.Vector2, CFrame = CFrame, Enum = Enum, Color3 = roblox.Color3, ColorSequence = roblox.ColorSequence,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	PhysicalProperties = roblox.PhysicalProperties, RaycastParams = { new = function() return {} end }, FloatCurveKey = { new = function(...) return { ... } end },
	Instance = { new = New }, workspace = Real, UserSettings = function() error("none here") end,
	os = { clock = function() return clock end },
	task = {
		spawn = function(run) local loop = coroutine.create(run) table.insert(loops, loop) assert(coroutine.resume(loop)) end,
		wait = function() coroutine.yield() end,
		delay = function(seconds, run) table.insert(later, { At = clock + seconds, Run = run }) end,
	},
	game = { GetService = function(_, name)
		if name == "Workspace" then return Workspace elseif name == "SoundService" then return SoundService end
		if name == "Debris" then return { AddItem = function() end } elseif name == "TweenService" then return {} end
		if name == "RunService" then return { Heartbeat = Heartbeat } elseif name == "UserInputService" then return { PreferredInput = input } end
		if name == "Players" then return { LocalPlayer = setmetatable({}, { __index = function() return character end }), GetPlayers = function() return {} end } end
		return { FindFirstChild = function(_, child) return child end, WaitForChild = function(_, child) return if child == "Client" then { WaitForChild = function(_, module) return module end } else child end }
	end },
	script = { Parent = { WaitForChild = function(_, name) return name end } },
}
local function Load(what: any): any
	if type(what) ~= "string" then return what end
	if not loaded[what] then loaded[what] = luau.load(fs.readFile(CLIENT .. what .. ".luau"), { debugName = what, environment = environment })() end
	return loaded[what]
end
environment.require = Load

local function Part(name: string, parent: any, at: any, size: any): any
	local part = New("Part")
	part.Name, part.Size, part.CFrame, part.Position = name, size, CFrame.new(at), at
	part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	part.Parent = parent
	return part
end
local function Holder(name: string, parent: any): any
	local holder = New("Folder")
	holder.Name, holder.Parent = name, parent
	return holder
end

local function Car(name: string, x: number): any
	local car = New("Model")
	car.Name = name
	local rig = Holder("Car Rig", car)
	local chassis = Part("Chassis", rig, Vector3.new(x, 1.5, 0), Vector3.new(6, 1, 13))
	Holder("Engine", rig):SetAttribute("forwardMaxSpeed", 45)
	rig.Engine:SetAttribute("EngineSoundFactor", 85)
	local seat = New("Seat")
	seat.Name, seat.Parent = "DriverSeat", rig
	seat.CFrame, seat.Position, seat.Size = CFrame.new(x, 2, 0), Vector3.new(x, 2, 0), Vector3.new(2, 1, 2)
	local wheels, hubs = Holder("Wheels", rig), {}
	for i, wheel in { "WheelFL", "WheelFR", "WheelRL", "WheelRR" } do
		hubs[i] = Part("Wheel", Holder(wheel, wheels), Vector3.new(x + (if i % 2 == 1 then -3.5 else 3.5), 1.5, if i <= 2 then -6 else 6), Vector3.new(3, 3, 3))
	end
	local players = Holder("Players", Holder("Audio", chassis))
	local engine = Part("Engine", players, Vector3.zero, Vector3.one)
	for _, sound in { "EngineStartupPlayer", "EngineShutdownPlayer", "EngineLoopPlayer" } do
		local one = New("Sound")
		one.Name, one.Parent = sound, engine
	end
	Holder("Suspension", players)
	Holder("Collision", players)
	car.Parent = folder
	table.insert(cars, car)
	return { Model = car, Rig = rig, Chassis = chassis, Seat = seat, Hubs = hubs, Loop = engine.EngineLoopPlayer, Engine = engine,
		Move = function(speed: number, side: number)
			local velocity = Vector3.new(side, 0, -speed)
			chassis.AssemblyLinearVelocity = velocity
			for _, hub in hubs do hub.AssemblyLinearVelocity, hub.AssemblyAngularVelocity = velocity, Vector3.new(-speed / 1.5, 0, 0) end
		end }
end
local function Seated(car: any, on: boolean)
	car.Seat.Occupant = if on then New("Humanoid") else nil
end
local function Mine(car: any?)
	character = if car then { FindFirstChild = function() return car.Chassis end, FindFirstChildOfClass = function() return { SeatPart = car.Seat } end } else nil
end

local looked = 0
local fps = 60
local function Run(seconds: number, each: (() -> ())?)
	for _ = 1, math.round(seconds * fps) do
		clock += 1 / fps
		looked += 1 / fps
		if each then each() end
		if looked >= 0.5 then
			looked = 0
			for _, loop in loops do
				if coroutine.status(loop) == "suspended" then
					local ok, err = coroutine.resume(loop)
					if not ok then error(err) end
				end
			end
		end
		for _, run in table.clone(heartbeats) do run(1 / fps) end
		for i = #later, 1, -1 do
			if later[i].At <= clock then table.remove(later, i).Run() end
		end
	end
end

local function Going(under: any, class: string, name: string?): number
	local count = 0
	for _, object in under:GetDescendants() do
		if object.ClassName ~= class or (name and object.Name ~= name) then continue end
		if class == "Sound" then
			if object.Playing and object.Volume > 0.004 then count += 1 end
		elseif class == "ParticleEmitter" then
			if object.Rate > 0 then count += 1 end
		elseif object.Enabled then
			count += 1
		end
	end
	return count
end


luau.load(fs.readFile("src/StarterPlayerScripts/CarRide.client.luau"), { debugName = "CarRide", environment = environment })()
local car = Car("Edan Classic", 0)
car.Model:SetAttribute("Pedal", "Gas")
Seated(car, true)
Mine(car)
car.Move(40, 0)
Run(1)
Check("driving straight leaves nothing on the road", Going(car.Chassis, "Trail") == 0 and Going(car.Chassis, "ParticleEmitter") == 0 and rays == 0)
car.Move(35, 25)
Run(0.3)
local early = 0
for _, object in car.Chassis:GetDescendants() do if object.Name == "Cloud" then early = math.max(early, object.Rate) end end
Run(2)
local full = 0
for _, object in car.Chassis:GetDescendants() do if object.Name == "Cloud" then full = math.max(full, object.Rate) end end
Check("a slide marks the road and smokes, from every wheel of your own car", Going(car.Chassis, "Trail") == 4 and Going(car.Chassis, "ParticleEmitter", "Wisp") == 4)
Check("the smoke builds up the longer it goes on", full > early * 3 and full > 5, `{early} to {full}`)
Check("the tyres are heard", Going(car.Chassis, "Sound", "TyreSqueal") == 1 and Going(car.Chassis, "Sound", "TyreScrub") == 1)
local mark: any, apart = nil, 0
for _, object in car.Chassis:GetDescendants() do if object.ClassName == "Trail" then mark = object end end
apart = (mark.Attachment0.Position - mark.Attachment1.Position).Magnitude
Check("a mark lies just over the road and is as wide as a tyre", math.abs(car.Chassis.Position.Y + mark.Attachment0.Position.Y - 0.07) < 0.01 and apart > 0.9 and apart < 1.6, apart)
local travel = Vector3.new(25, 0, -35).Unit
Check("a mark lies across the way the tyre goes", math.abs((mark.Attachment0.Position - mark.Attachment1.Position).Unit:Dot(travel)) < 0.01)

local before = made
rays = 0
Run(10)
Check("ten more seconds of it make nothing new", made == before, made - before)
Check("80 looks at the road a second at most", rays <= 810, rays)
ground.Height = 0.5
Run(0.05)
Check("a kerb breaks the mark", Going(car.Chassis, "Trail") < 4)
Run(0.2)
Check("and it goes on on top", Going(car.Chassis, "Trail") == 4)
ground.Height, ground.Material = 0, Enum.Material.Snow
Run(1)
Check("on snow: spray and a snow mark, no tyre smoke", Going(car.Chassis, "ParticleEmitter", "Spray") == 4 and Going(car.Chassis, "ParticleEmitter", "Wisp") == 0
	and Going(car.Chassis, "Trail", "SkidSnow") == 4 and Going(car.Chassis, "Trail", "SkidHard") == 0)
Check("on snow the rubber doesn't sing", Going(car.Chassis, "Sound", "TyreLoose") == 1 and Going(car.Chassis, "Sound", "TyreSqueal") == 0)
ground.Material = Enum.Material.Asphalt
settings.Particles = 0
Run(1)
Check("particles turned off: no smoke, but still a mark", Going(car.Chassis, "ParticleEmitter") == 0 and Going(car.Chassis, "Trail") == 4)
settings.Particles = 1
Check("the controller buzzes while it slides", buzzed > 20, buzzed)
settings.Vibration = 0
buzzed = 0
Run(1)
Check("not with Vibration off", buzzed == 0)
settings.Vibration = 1

cleared = 0
Run(1)
Check("a mark is kept while the car drives on", cleared == 0, cleared)
local function Put(by: any)
	for _, part in { car.Chassis, car.Seat, table.unpack(car.Hubs) } do
		local at = part.Position + by
		part.CFrame, part.Position = CFrame.new(at), at
	end
end
Put(Vector3.new(0, 0, 80))
Run(0.1)
Check("put somewhere else in the middle of a slide: no mark across the map", cleared >= 4, cleared)
Put(Vector3.new(0, 0, -80))


do
	local wheels = car.Rig.Wheels
	car.Move(50, 0)
	Run(1)
	for i, hub in car.Hubs do
		local shown = Part("Rim", car.Model, hub.Position, Vector3.new(1, 2, 2))
		shown.Massless = true
		local joint = New("WeldConstraint")
		joint.Name, joint.Enabled, joint.Part0, joint.Part1, joint.Parent = "Shown" .. i, true, hub, shown, shown
	end
	local function Total(name: string): number
		local count = 0
		for _, object in car.Chassis:GetDescendants() do if object.Name == name then count += 1 end end
		return count
	end
	played, buzzed, rays = 0, 0, 0
	Run(2)
	Check("a whole car makes none of it", played == 0 and rays == 0 and Total("RimSparks") + Total("TyreThump") + Total("TyreBang") == 0, played)
	wheels.WheelFL:SetAttribute("Flat", true)
	car.Model:SetAttribute("Flats", 1)
	Run(0.2)
	Check("a tyre goes with a bang", Total("TyreBang") == 1 and played >= 1 and buzzed >= 1)
	played = 0
	Run(4)
	Check("then it thumps once a turn", math.abs(played - 4 * 50 / 1.5 / (2 * math.pi)) <= 2, played)
	Check("on no more than three sounds", Total("TyreThump") == 3, Total("TyreThump"))
	Check("no sparks from rubber", Total("RimSparks") == 0)
	Check("and leaves a bit of rubber now and then", rubber >= 1 and rubber < 12, rubber)
	Check("it flops about", car.Hubs[1]:FindFirstChild("BentWheel") ~= nil and math.abs(car.Hubs[1]:FindFirstChild("BentWheel").C0.LookVector.X) > 0.03)
	rubber = 0
	wheels.WheelFL:SetAttribute("Bare", true)
	car.Hubs[1].Size = Vector3.new(2.2, 2.2, 2.2)
	Run(1)
	Check("what's left of it comes off in strips, once", rubber >= 4 and rubber < 12, rubber)
	Check("the bare rim sparks, scrapes and scratches the road", Going(car.Chassis, "ParticleEmitter", "RimSparks") == 1 and Going(car.Chassis, "Sound", "RimScrape") == 1 and Going(car.Chassis, "Trail", "RimScratch") == 1)
	local sparks, scrape
	for _, object in car.Chassis:GetDescendants() do
		if object.Name == "RimSparks" then sparks = object elseif object.Name == "RimScrape" then scrape = object end
	end
	local quick, pitch, back = sparks.Rate, scrape.PlaybackSpeed, sparks.Parent.CFrame.LookVector
	Check("thrown back and up", back.Z > 0.7 and back.Y > 0.2, back)
	car.Move(15, 0)
	Run(1)
	Check("slower: fewer, and a lower scrape", sparks.Rate < quick * 0.4 and sparks.Rate > 0 and scrape.PlaybackSpeed < pitch - 0.2, sparks.Rate)
	local before = made
	car.Move(50, 0)
	rays = 0
	Run(10)
	Check("ten more seconds make nothing new", made == before, made - before)
	Check("20 looks at the road a second for it", rays <= 205, rays)
	ground.Material = Enum.Material.Grass
	Run(1)
	Check("on grass: no sparks or scratch, only a dull drag", Going(car.Chassis, "ParticleEmitter", "RimSparks") == 0 and Going(car.Chassis, "Trail", "RimScratch") == 0 and scrape.Playing and scrape.Volume < 0.4)
	ground.Material = Enum.Material.Asphalt
	car.Move(35, 25)
	Run(1)
	Check("a rim in a slide neither smokes nor leaves rubber", Going(car.Chassis, "Trail", "SkidHard") <= 3 and Going(car.Chassis, "Trail", "RimScratch") == 1, Going(car.Chassis, "Trail", "SkidHard"))
	car.Move(0, 0)
	Run(1)
	Check("standing still it's quiet", Going(car.Chassis, "ParticleEmitter", "RimSparks") == 0 and not scrape.Playing)

	car.Move(40, 0)
	wheels.WheelRR:SetAttribute("Bent", 0.5)
	Run(0.3)
	local tilted = car.Hubs[4]:FindFirstChild("BentWheel")
	local old = car.Model:FindFirstChild("Shown4", true)
	Check("a bent wheel sits crooked on its hub", tilted ~= nil and not old.Enabled and math.abs(tilted.C0.LookVector.X) > 0.04, tilted and tilted.C0.LookVector)
	Check("only that one", car.Hubs[3]:FindFirstChild("BentWheel") == nil)

	car.Model:SetAttribute("EngineHurt", 1)
	car.Model:SetAttribute("Pedal", "Gas")
	local missed, was = 0, false
	Run(20, function()
		local s = Load("CarSense").Read(car.Model)
		if s.Missing and not was then missed += 1 end
		was = s.Missing
	end)
	Check("a dying engine keeps coughing", missed > 10 and missed < 45, missed)

	for _, name in { "Flat", "Bare", "Bent" } do for _, holder in wheels:GetChildren() do holder:SetAttribute(name, nil) end end
	car.Model:SetAttribute("Flats", nil)
	car.Model:SetAttribute("EngineHurt", nil)
	car.Hubs[1].Size = Vector3.new(3, 3, 3)
	Run(0.5)
	played = 0
	Run(3)
	Check("mended: nothing left of it", played == 0 and Going(car.Chassis, "ParticleEmitter", "RimSparks") == 0 and Going(car.Chassis, "Trail", "RimScratch") == 0 and Going(car.Chassis, "Sound", "RimScrape") == 0
		and not Load("CarSense").Read(car.Model).Missing, played)
	Check("and the wheel is straight again", (tilted.C0.Position - Vector3.zero).Magnitude < 1e-3 and math.abs(tilted.C0.LookVector.X) < 1e-4)

	Mine(nil)
	Seated(car, false)
	car.Move(0, 0)
	Run(1)
	wheels.WheelFL:SetAttribute("Flat", true)
	Run(1)
	Mine(car)
	Seated(car, true)
	played = 0
	Run(1)
	Check("a tyre shot out while it's parked doesn't bang later", played == 0, played)
	wheels.WheelFR:SetAttribute("Flat", true)
	Run(0.2)
	Check("the next one does", played == 1, played)

	wheels.WheelRR:SetAttribute("Bent", 0.5)
	Run(0.3)
	Check("(bent again)", math.abs(tilted.C0.LookVector.X) > 0.04)
	Mine(nil)
	camera.CFrame = CFrame.new(0, 8, 400)
	Run(1)
	for _, holder in wheels:GetChildren() do for _, name in { "Flat", "Bent" } do holder:SetAttribute(name, nil) end end
	Run(0.5)
	camera.CFrame = CFrame.new(0, 8, 25)
	Run(1)
	Check("mended while far away: the wheel is straight when it's back", math.abs(tilted.C0.LookVector.X) < 1e-4, tilted.C0.LookVector)
	played = 0
	wheels.WheelFL:SetAttribute("Flat", true)
	Run(0.2)
	Check("and its next flat bangs", played == 1, played)
	wheels.WheelFL:SetAttribute("Flat", nil)
	Mine(car)
	Run(0.5)
end


car.Move(50, 0)
Run(2)
Check("wind and road are heard at speed", Going(SoundService, "Sound") == 2, Going(SoundService, "Sound"))
wall, played = 8, 0
Run(1)
Check("something close by goes past once", played == 1, played)

wall = 5.1
Run(0.5)
Check("along a wall: sparks and scraping", Going(car.Chassis, "ParticleEmitter", "Sparks") == 1 and Going(car.Chassis, "Sound", "Scrape") == 1)
somebody = true
Run(0.6)
Check("a person throws no sparks", Going(car.Chassis, "ParticleEmitter", "Sparks") == 0 and Going(car.Chassis, "Sound", "Scrape") == 0)
somebody = false
Run(0.5)
wall = nil
Run(0.6)
Check("and it stops when the wall does", Going(car.Chassis, "ParticleEmitter", "Sparks") == 0 and Going(car.Chassis, "Sound", "Scrape") == 0)
sweeps = 0
Run(2)
Check("ten looks to the sides a second", sweeps <= 21, sweeps)
local cabin = function() local eq = SoundService.ExhaustSport:FindFirstChild("Cabin") return eq ~= nil and eq.Enabled end
Check("from behind the car nothing is muffled", not cabin())
camera.CFrame = CFrame.new(0, 4, 1)
Run(0.2)
Check("from inside it is", cabin())
camera.CFrame = CFrame.new(0, 8, 25)


car.Move(35, 25)
Run(1)
Mine(nil)
Seated(car, false)
car.Move(0, 0)
Run(1)
Check("getting out: no smoke, marks, or sounds go on", Going(car.Chassis, "ParticleEmitter") == 0 and Going(car.Chassis, "Trail") == 0 and Going(car.Chassis, "Sound") == 0
	and Going(SoundService, "Sound") == 0 and not cabin())
rays, sweeps = 0, 0
Run(2)
Check("a parked car looks for nothing", rays == 0 and sweeps == 0)
Seated(car, true)
car.Move(35, 25)
camera.CFrame = CFrame.new(0, 8, 150)
Run(1)
Check("somebody else's further off: rear wheels only", Going(car.Chassis, "Trail") == 2, Going(car.Chassis, "Trail"))
camera.CFrame = CFrame.new(0, 8, 400)
Run(1)
Check("too far away: nothing", Going(car.Chassis, "Trail") == 0 and Going(car.Chassis, "ParticleEmitter") == 0 and Going(car.Chassis, "Sound") == 0)
camera.CFrame = CFrame.new(0, 8, 25)
Seated(car, false)
car.Move(0, 0)


local function Kit(of: any): any
	local scripts: any = { Constants = { ENGINE_SPEED_ATTRIBUTE = "_speed" }, Parent = { Parent = of.Model, Chassis = of.Chassis, Engine = of.Rig.Engine } }
	local fx = { Parent = { Parent = scripts }, getSuspensionLength = function() return 1 end, playRandomPlayer = function() end }
	return Load("CarAudio")({ Parent = fx })
end
local audio = Kit(car)
Run(1)
Check("a parked car's engine is silent", Going(car.Engine, "Sound") == 0)
Seated(car, true)
Mine(car)
car.Model:SetAttribute("Pedal", "Lift")
audio.startupEngine()
Run(2)
Check("started: the recordings play, the kit's loop has made way", Going(car.Engine, "Sound", "EngineLayer") >= 1 and Going(car.Engine, "Sound", "EngineLoopPlayer") == 0)
local idle = 0
for _, sound in car.Engine:GetChildren() do if sound.Name == "EngineLayer" and sound.Playing then idle = math.max(idle, sound.PlaybackSpeed) end end
Check("idling at its own pitch", math.abs(idle - 1) < 0.05, idle)
car.Model:SetAttribute("Pedal", "Gas")
for i = 1, 45 do
	car.Move(i, 0)
	Run(0.1)
end
Check("never more than four recordings at once", Going(car.Engine, "Sound", "EngineLayer") <= 4, Going(car.Engine, "Sound", "EngineLayer"))
before = made
for i = 45, 0, -1 do
	car.Move(i, 0)
	Run(0.1)
end
Check("down through the gears makes nothing new", made == before, made - before)
car.Model:SetAttribute("Exhaust", "Straight")
Run(1)
local loud = true
for _, sound in car.Engine:GetChildren() do if sound.Name == "EngineLayer" and sound.SoundGroup.Name ~= "ExhaustStraight" then loud = false end end
Check("a straight pipe is heard through its own group", loud)


local CarState = Load("CarState")
local CarGears, CarCharacter = Load("CarGears"), Load("CarCharacter")
local shiftTip = New("Attachment")
shiftTip.Name, shiftTip.Parent = "ExhaustTip", car.Chassis
local heard = {}
for _, layer in Load("CarEngineSound").Engines.Four.Layers do heard["rbxassetid://" .. layer.Id] = layer.Loud end
for _, rate in { 20, 60, 240 } do
	fps = rate
	local box, character = CarGears.New(), CarCharacter.For(car.Model)
	local speed, changes, told, bangs, high, low = 0, 0, 0, 0, 0, math.huge
	CarState.Car = car.Model
	local wasPlayed = played
	Run(6, function()
		speed = math.min(speed + 14 / fps, 60)
		car.Move(speed, 0)
		CarGears.Step(box, character, 66, speed, 1, clock, 1 / fps)
		CarState.Revs, CarState.Load, CarState.Gear, CarState.ShiftedAt = box.Revs, box.Load, box.Gear, box.ShiftedAt
		if box.ShiftedAt ~= told then
			told = box.ShiftedAt
			changes += 1
		end
		local loud = 0
		for _, sound in car.Engine:GetChildren() do if sound.Name == "EngineLayer" and sound.Playing then loud += (sound.Volume * heard[sound.SoundId]) ^ 2 end end
		loud = math.sqrt(loud)
		if speed > 45 then high, low = math.max(high, loud), math.min(low, loud) end
	end)
	bangs = played - wasPlayed - changes
	Check(`{rate} frames a second: every gear change up is heard, with a bang`, changes == 4 and bangs == 4, `{changes} changes, {bangs} bangs`)
	Check(`{rate} frames a second: and the engine lets go for it`, low < high * 0.75, low / high)
end
fps = 60

car.Move(0, 0)
car.Chassis.Anchored = true
car.Model:SetAttribute("OnShow", true)
CarState.Revs, CarState.Load = 0.12, 0
Run(1.5)
Check("your own car revs at the car meet", Load("CarSense").Read(car.Model).Revs > 0.8, Load("CarSense").Read(car.Model).Revs)
car.Chassis.Anchored = false
car.Model:SetAttribute("OnShow", nil)
CarState.Car = nil
shiftTip:Destroy()

car.Model:SetAttribute("Turbo", true)
car.Move(35, 0)
Run(3)
Check("a turbo whistles", (function() for _, sound in car.Engine:GetChildren() do if sound.SoundId == "rbxassetid://123158775634633" and sound.Playing then return true end end return false end)())
Seated(car, false)
Mine(nil)
audio.shutdownEngine()
car.Move(0, 0)
Run(3)
Check("switched off: silent again", Going(car.Engine, "Sound", "EngineLayer") == 0 and not car.Loop.Playing and car.Loop.Volume == 0.5)

local bike = Car("Hondo Blade RR", 5)
bike.Model:SetAttribute("Bike", true)
local bikeAudio = Kit(bike)
Seated(bike, true)
Mine(bike)
bikeAudio.startupEngine()
bike.Move(40, 0)
Run(2)
Check("a motorbike keeps the loop it had", Going(bike.Engine, "Sound", "EngineLoopPlayer") == 1 and Going(bike.Engine, "Sound", "EngineLayer") == 0)
Check("pitched as before", math.abs(bike.Loop.PlaybackSpeed - (1 + 40 / 85)) < 1.48 * 0.027, bike.Loop.PlaybackSpeed)


local tip = New("Attachment")
tip.Name, tip.Parent = "ExhaustTip", car.Chassis
local flame, flash = New("ParticleEmitter"), New("PointLight")
flame.Parent, flash.Parent, flash.Enabled = tip, tip, false
local CarExhaust = Load("CarExhaust")
CarExhaust.Pop(tip, 2)
before, emitted = made, 0
for _ = 1, 20 do CarExhaust.Pop(tip, 2) end
Check("a bang is duller from inside too", tip:FindFirstChildOfClass("Sound").SoundGroup.Name == "CarEngines")
Check("bangs use the same sounds again, with fire", made == before and emitted == 20 and flash.Enabled)
Run(0.2)
Check("the flash goes out", not flash.Enabled)


luau.load(fs.readFile("src/StarterPlayerScripts/CarCrashFX.client.luau"), { debugName = "CarCrashFX", environment = environment })()
Seated(car, true)
Mine(car)
car.Move(0, 0)
Run(1)
CarState.Car = car.Model

local function Hit(rate: number, knocks: { any }): (number, number, number)
	fps = rate
	Run(2)
	local from, frame, first, count, most = clock, 0, nil, 0, 0
	local before = {}
	for _, at in Real.Terrain:GetChildren() do before[at] = true at.Name = "Old" end
	Run(0.5, function()
		frame += 1
		if knocks[frame] then CarState.Knock, CarState.KnockWay, CarState.KnockAt = knocks[frame].Magnitude, knocks[frame].Unit, clock end
		for _, at in Real.Terrain:GetChildren() do
			if at.Name ~= "Old" and at.ClassName == "Attachment" then
				at.Name = "Old"
				first = first or clock - from
				for _, sound in at:GetChildren() do
					if sound.ClassName == "Sound" then
						count += 1
						most = math.max(most, sound.Volume)
					end
				end
			end
		end
	end)
	return count, most, first or math.huge
end
local whole, loud = Hit(20, { Vector3.new(0, 0, 40) })
local split, splitLoud, late = Hit(240, { Vector3.new(0, 0, 14), Vector3.new(0, 0, 14), Vector3.new(0, 0, 12) })
Check("the same crash at 20 and 240 frames a second is one crash, as loud", whole > 0 and whole == split and math.abs(loud / splitLoud - 1) < 0.45, `{whole} and {split} sounds, {loud} and {splitLoud}`)
Check("and it's heard at once", late < 0.05, late)
local _, _, at60 = Hit(60, { Vector3.new(0, 0, 40) })
Check("at 60 too", at60 < 0.06, at60)
Check("landing a jump flat isn't a crash", (Hit(60, { Vector3.new(4, 45, 0) })) == 0)

local function Word(after: number, hit: any, knocks: { any }): (number, number)
	table.insert(later, { At = clock + 2 + after, Run = function()
		car.Model:SetAttribute("CrashHit", hit)
		told["Edan ClassicCrashHit"]()
	end })
	fps = 60
	return Hit(60, knocks), 0
end
local alone = Hit(60, { Vector3.new(0, 0, 40) })
Check("the server's word on it a moment later isn't a second crash", (Word(0.3, Vector3.new(0, 0, -40), { Vector3.new(0, 0, 40) })) == alone)
do
	Hit(60, { Vector3.new(0, 0, 40) })
	Run(0.9)
	local before = made
	car.Model:SetAttribute("CrashHit", Vector3.new(0, 0, -41))
	told["Edan ClassicCrashHit"]()
	Check("nor on a slow connection", made == before, made - before)
end
Check("nor is landing, when the server says so", (Word(0.2, Vector3.new(3, 50, 0), {})) == 0)
table.insert(later, { At = clock + 2, Run = function() Put(Vector3.new(0, 0, 30)) end })
Check("being put back by the server isn't a crash", (Word(0.3, Vector3.new(0, 0, -45), { [2] = Vector3.new(0, 0, 45) })) == 0)
Run(1)
Check("and after that a crash is heard again", (Hit(60, { Vector3.new(0, 0, 40) })) == alone)
CarState.Car = nil
Run(3)
local thump, thumpLoud = Word(0.2, Vector3.new(3, 50, 0), {})
Check("somebody else landing is one thump", thump == 1, thump)


car.Move(35, 25)
Run(1)
Check("(it slides)", Going(car.Chassis, "Trail") == 4)
car.Model.Parent = nil
cars[table.find(cars, car.Model)] = nil
Run(1)
Check("taken out of the world: nothing goes on", Going(car.Chassis, "Trail") == 0 and Going(car.Chassis, "ParticleEmitter", "Wisp") + Going(car.Chassis, "ParticleEmitter", "Cloud") == 0)

print(if failed == 0 then "\nall good" else `\n{failed} FAILED`)
if failed > 0 then error("carfx_test failed") end
