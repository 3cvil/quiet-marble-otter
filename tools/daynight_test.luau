


local fs, luau, roblox = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox")
local FRAME = 1 / 60



local clock = 100
local waiting = {}
local task = {
	wait = function() table.insert(waiting, coroutine.running()) return coroutine.yield() end,
	spawn = function(call, ...)
		local thread = if type(call) == "thread" then call else coroutine.create(call)
		local ok, problem = coroutine.resume(thread, ...)
		assert(ok, problem)
		return thread
	end,
}
local function Signal()
	local calls = {}
	return { Connect = function(_, call) table.insert(calls, call) return { Disconnect = function() table.remove(calls, table.find(calls, call)) end } end,
		Fire = function(_, ...) for _, call in table.clone(calls) do call(...) end end }
end



local nothing = Signal()
local function Thing(class: string, fields: any)
	local signals = {}
	fields.IsA = function(_, name) return name == class or (name == "Light" and class:find("Light") ~= nil) or (name == "BasePart" and class == "Part") end
	fields.GetAttribute = function(_, name) return (fields.Attributes or {})[name] end
	fields.SetAttribute = function(_, name, value)
		fields.Attributes = fields.Attributes or {}
		fields.Attributes[name] = value
	end
	fields.GetAttributeChangedSignal = function(_, name) signals[name] = signals[name] or Signal() return signals[name] end
	fields.GetPropertyChangedSignal = fields.GetAttributeChangedSignal
	fields.FindFirstAncestorWhichIsA = function() return fields.Model end
	fields.FindFirstChildOfClass = function() return nil end
	fields.FindFirstChild = function(_, name) return fields[name] end
	fields.GetChildren = function() return {} end
	fields.HasTag = function(_, tag) return fields.Tag == tag end
	fields.IsDescendantOf = function() return fields.Parent ~= nil end
	fields.AncestryChanged, fields.Destroying = Signal(), Signal()
	return fields
end

local lamps, glows, windows = {}, {}, {}
for i = 1, 500 do
	local model = Thing("Model", { Name = "Street Light", Attributes = { Dead = i % 50 == 0 or nil } })
	table.insert(lamps, Thing("PointLight", { Model = model, Parent = Thing("Part", { Position = roblox.Vector3.new(i * 15, 0, 0) }), Brightness = 1, Range = 20, Enabled = false }))
end
for i = 1, 90 do table.insert(glows, Thing("Part", { Material = "Plastic", Color = "grey", Attributes = { NightColor = "gold" } })) end

local doorBulb = Thing("Part", { Position = roblox.Vector3.zero, Material = "Plastic", Color = "grey", Tag = "LitAtNight", Attributes = { NightColor = "gold" } })
local doorLight = Thing("PointLight", { Model = Thing("Model", { Name = "Door light" }), Parent = doorBulb, Brightness = 0.8, Range = 14, Enabled = true })
table.insert(lamps, doorLight)
table.insert(glows, doorBulb)

local deadGlass = Thing("Part", { Material = "Plastic", Color = "grey", Model = Thing("Model", { Name = "Street Light", Attributes = { Dead = true } }) })
table.insert(glows, deadGlass)
for i = 1, 1000 do table.insert(windows, Thing("Part", { Position = roblox.Vector3.new(i * 3.7, i % 9 * 11, i * 1.3) })) end

local lightingChanged = Signal()
local moved, hour = 0, 12
local lighting = setmetatable({ GetAttribute = function() return nil end, FindFirstChildOfClass = function() return {} end, GetPropertyChangedSignal = function() return lightingChanged end }, {
	__index = function(_, key) return if key == "ClockTime" then hour else nil end,
	__newindex = function(self, key, value)
		if key ~= "ClockTime" then rawset(self, key, value) return end
		moved += 1
		hour = value
		lightingChanged:Fire()
	end })
local camera = { CFrame = roblox.CFrame.new() }
local workspace = { CurrentCamera = camera, Terrain = { GetChildren = function() return {} end }, GetDescendants = function() return lamps end, GetServerTimeNow = function() return clock end, GetAttribute = function() return nil end }
local heartbeat = Signal()
local services = {
	Lighting = lighting, RunService = { Heartbeat = heartbeat },
	CollectionService = { GetInstanceAddedSignal = function() return nothing end, GetTagged = function(_, tag) return table.clone(if tag == "LitAtNight" then glows else windows) end },
	ReplicatedStorage = { Client = { WaitForChild = function(_, name) return name end } },
}
services.ReplicatedStorage.WaitForChild = function(_, name) return if name == "Client" then services.ReplicatedStorage.Client else name end

local cityHour, dressed = 12, 0
local show = { Look = nil, Box = nil } :: any
local lightCame: any = nil
local modules: any = {
	DayNight = { Clock = function() return cityHour end }, Hell = { On = function() return false end },
	ScreenGrade = { Set = function() end }, StreamIn = { LIGHTS = {}, Each = function(_, react) lightCame = react end },
	SkyOver = { Get = function() return show.Look, if show.Look then 1 else 0, show.Box end, Dress = function() dressed += 1 end, Undress = function() end },
}
local env = setmetatable({
	game = { GetService = function(_, name) return services[name] end }, workspace = workspace, task = task,
	require = function(name) return assert(modules[name], name) end, Instance = { new = function() return {} end },
	Enum = { Material = { Neon = "Neon", Glass = "Glass", SmoothPlastic = "SmoothPlastic" } }, Color3 = roblox.Color3, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, NumberRange = roblox.NumberRange,
	typeof = function(value) return if type(value) == "userdata" then "Color3" else type(value) end,
}, { __index = getfenv() })
local mathToo = table.clone(math) :: any
mathToo.noise = function() return 0 end
env.math = mathToo
local function Load(path: string): any return luau.load(fs.readFile(path), { debugName = path, environment = env })() end
modules.Spread = Load("src/ReplicatedStorage/Client/Spread.luau")

local changed = 0
local function State(): { any }
	local now = {}
	for _, lamp in lamps do table.insert(now, lamp.Enabled) end
	for _, glow in glows do table.insert(now, glow.Material) end
	for _, window in windows do table.insert(now, window.Material .. window.Color.R) end
	return now
end
local function Frame()
	local before = State()
	clock += FRAME
	local due = waiting
	waiting = {}
	for _, thread in due do task.spawn(thread) end
	heartbeat:Fire(FRAME)
	changed = 0
	for i, was in State() do if before[i] ~= was then changed += 1 end end
end

local function Right(night: boolean, what: string)
	for i, lamp in lamps do assert(lamp.Enabled == (night and (i % 50 ~= 0)), `{what}: lamp {i} is wrong`) end
	for i, glow in glows do assert(glow.Material == if night and glow ~= deadGlass then "Neon" else "Plastic", `{what}: glow {i} is wrong`) end
	assert(math.abs(doorLight.Brightness - 0.8) < 0.001 and doorLight.Range == 14, `{what}: the light over the door was turned up`)
	local lit = 0
	for _, window in windows do if window.Material == "SmoothPlastic" then lit += 1 end end
	assert(if night then lit > 100 and lit < 300 else lit == 0, `{what}: {lit} windows are lit`)
end

for _, window in windows do window.Material, window.Color = "Glass", roblox.Color3.new() end
Load("src/StarterPlayerScripts/DayNightClient.client.luau")
Load("src/StarterPlayerScripts/NightWindows.client.luau")



for _ = 1, 60 do Frame() end
Right(false, "by day")
moved = 0
for _ = 1, 600 do
	cityHour += 0.0001
	Frame()
end
assert(moved >= 80 and moved <= 101, `the sun was moved {moved} times in ten seconds`)



local function Turn(what: string, night: boolean)
	local most, frames = 0, 0
	for i = 1, 40 do
		Frame()
		most = math.max(most, changed)
		if changed > 0 then frames = i end
	end
	Right(night, what)
	assert(most < 200, `{what}: {most} changed in one frame`)
	assert(frames <= 24, `{what}: the last one changed after {frames} frames`)
end
cityHour = 23
Turn("at night", true)


local function Shaded(what: string, first: number)
	for _ = 1, 90 do Frame() end
	for i, lamp in lamps do
		local should = lamp ~= doorLight and i >= first and i < first + 4
		assert((lamp.Shadows == true) == should, `{what}: lamp {i} is wrong`)
	end
end
Shaded("shadows at the start of the street", 1)
camera.CFrame = roblox.CFrame.new(1500 - 7, 0, 0)
for _ = 1, 90 do Frame() end
local with = {}
for i, lamp in lamps do if lamp.Shadows then table.insert(with, i) end end
assert(table.concat(with, " ") == "98 99 101 102", `shadows further on: {table.concat(with, " ")}`)
camera.CFrame = roblox.CFrame.new(0, 900, 0)
for _ = 1, 90 do Frame() end
for i, lamp in lamps do assert(not lamp.Shadows, `shadows from high up: lamp {i}`) end

do
	local bulb = Thing("Part", { Name = "Bulb", Position = roblox.Vector3.new(-200, 5, 0) })
	local light = Thing("PointLight", { Parent = bulb, Model = Thing("Model", { Name = "abandoned" }), Brightness = 1.3, Range = 22, Enabled = true, Shadows = false })
	lightCame(light)
	for turn = 1, 2 do
		camera.CFrame = roblox.CFrame.new(-190, 0, 0)
		for _ = 1, 90 do Frame() end
		assert(light.Shadows == true and light.Enabled and light.Brightness == 1.3, "the bulb in an empty house lights the alley, turn " .. turn)
		camera.CFrame = roblox.CFrame.new(-400, 0, 0)
		for _ = 1, 90 do Frame() end
		assert(light.Shadows == false, "the bulb has shadows from afar")
		light.Parent = nil
		for _ = 1, 90 do Frame() end
		light.Parent = bulb
		lightCame(light)
	end
	light.Parent = nil
end
camera.CFrame = roblox.CFrame.new()
cityHour = 12
Turn("in the morning", false)


cityHour = 23
for _ = 1, 40 do
	Frame()
	if changed > 0 then break end
end
Frame()
cityHour = 12
Turn("night cut short", false)


cityHour = 23
for _ = 1, 40 do
	Frame()
	if changed > 0 then break end
end
local gone = {}
for i = 1, 500, 7 do
	lamps[i].Parent = nil
	gone[i] = lamps[i].Enabled
end
for _ = 1, 30 do Frame() end
for i, was in gone do assert(lamps[i].Enabled == was, "a lamp that's gone was switched") end
for i in gone do lamps[i].Parent, lamps[i].Enabled = Thing("Part", {}), i % 50 ~= 0 end
Right(true, "the lamps that stayed")
cityHour = 12
for _ = 1, 40 do Frame() end



local LOOK = { Brightness = 1, Sun = roblox.Color3.new(), Ambient = roblox.Color3.new(), OutdoorAmbient = roblox.Color3.new(), Atmosphere = roblox.Color3.new(), Decay = roblox.Color3.new(),
	Density = 0.3, Haze = 1, Glare = 0, Tint = roblox.Color3.new(), Saturation = 0, Contrast = 0, Clock = 2, Cover = 0.5, Thick = 0.5, Cloud = roblox.Color3.new(), Bloom = 0, Rays = 0 }
show.Look = LOOK
moved, dressed = 0, 0
for _ = 1, 120 do Frame() end
assert(hour == cityHour and moved <= 21, `no box up yet: the sun was moved {moved} times in two seconds`)
assert(dressed == 120, "the show's sky isn't drawn every frame")
show.Box = "box"
Frame()
assert(hour == 2, "the sun swings after the show's box is up")
for _ = 1, 40 do Frame() end
Right(true, "in a show's night")
show.Box = nil
Frame()
assert(hour == cityHour, "the show's hour stays when its box goes")
for _ = 1, 40 do Frame() end
Right(false, "after its night")

show.Box = "box"
for _ = 1, 40 do Frame() end
assert(hour == 2)
show.Look, show.Box = nil, nil
Frame()
assert(hour == cityHour, "a show that broke leaves its hour behind")
for _ = 1, 40 do Frame() end
Right(false, "after a broken show")

print("daynight_test: ok")
