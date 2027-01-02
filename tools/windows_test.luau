


local fs, luau, roblox = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox")
local Enum, Color3 = roblox.Enum, roblox.Color3

local CarWear = luau.load(fs.readFile("src/ReplicatedStorage/Client/CarWear.luau"), { debugName = "CarWear" })()
local storage = { Client = { CarWheelFit = "CarWheelFit" } }
function storage.WaitForChild() return storage end
local function Load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = {
		game = { GetService = function() return storage end }, require = function(what) return if what == "CarWheelFit" then { Drop = function(_, _, drop) return drop end } else CarWear end, workspace = { Gravity = 196.2 },
		Color3 = Color3, Vector3 = roblox.Vector3, Enum = Enum, Instance = roblox.Instance,
	} })()
end
local CarMods = Load("src/ReplicatedStorage/CarMods.luau")


local PACK = { { "Glass", "Glass", 0.55 }, { "LightGlass", "SmoothPlastic", 0.5 }, { "Main_Shell", "SmoothPlastic", 0 }, { "Under", "SmoothPlastic", 0 },
	{ "Interior", "SmoothPlastic", 0 }, { "Blinkers", "SmoothPlastic", 0 }, { "Reverse", "SmoothPlastic", 0 }, { "Headlights", "Neon", 0 }, { "Taillights", "Neon", 0 } }
local PICKUP = { { "glass", "Glass", 0.5 }, { "LF_door_glass", "Glass", 0.5 }, { "RF_door_glass", "Glass", 0.5 }, { "LR_door_glass", "Glass", 0.5 }, { "RR_door_glass", "Glass", 0.5 },
	{ "light_tail_glass", "Plastic", 0.5 }, { "LF_door_mirror", "Plastic", 0 }, { "LF_door", "SmoothPlastic", 0 }, { "Main_Shell", "SmoothPlastic", 0 },
	{ "interior", "SmoothPlastic", 0 }, { "Headlights", "Neon", 0 }, { "Taillights", "Neon", 0 } }
local CARS = {
	["Valla 240"] = { 1, PACK },
	Dubstepper = { 5, PICKUP },
	["Edan Classic"] = { 5, PICKUP },
	["Vexus Lightning"] = { 3, { { "glass", "Glass", 0.4 }, { "left_door_glass", "Glass", 0.4 }, { "right_door_glass", "Glass", 0.4 }, { "headlight_glass", "SmoothPlastic", 0.5 },
		{ "left_door_mirror", "SmoothPlastic", 0 }, { "Main_Shell", "SmoothPlastic", 0 }, { "Headlights", "Neon", 0 } } },
	["Brute Bastion"] = { 1, { { "glass", "Glass", 0.7 }, { "Windows - Door", "Metal", 0 }, { "MeshPart", "Plastic", 0 }, { "Main_Shell", "Metal", 0 }, { "Headlights", "Neon", 0 } } },
}

local function Build(name: string, parts: any): any
	local car, body = roblox.Instance.new("Model"), roblox.Instance.new("Model")
	car.Name, body.Name = name, "Model"
	body.Parent = car
	for _, made in parts do
		local part = roblox.Instance.new("Part")
		part.Name, part.Material, part.Transparency, part.Color, part.Reflectance = made[1], Enum.Material[made[2]], made[3], Color3.fromRGB(120, 60, 40), 0.2
		if made[4] then part:SetAttribute("ModPart", made[4]) end
		part.Parent = body
	end
	return car
end
local function Dark(part: any): boolean return part.Color.R < 0.05 and part.Color.G < 0.05 and part.Color.B < 0.05 end
local function Check(name: string, car: any, windows: number, parts: any, what: string): number
	local black, shine = 0, 0
	for i, part in car:FindFirstChild("Model"):GetChildren() do
		if part.Material == Enum.Material.Glass then
			assert(part.Transparency == 0 and Dark(part), `{name}, {what}: {part.Name} isn't black`)
			black += 1
			shine = part.Reflectance
		else
			assert(not Dark(part) and math.abs(part.Transparency - parts[i][3]) < 0.001, `{name}, {what}: {part.Name} was changed`)
		end
	end
	assert(black == windows, `{name}, {what}: {black} windows, wanted {windows}`)
	return shine
end

for name, about in CARS do
	local car = Build(name, about[2])
	local last = -1
	for _, tint in { "Stock", "Light", "Dark", "Limo" } do
		CarMods.Apply(car, { Tint = tint })
		local shine = Check(name, car, about[1], about[2], tint)
		assert(shine > last, `{name}: {tint} looks no different`)
		last = shine
	end
	CarMods.Apply(car, {})
	assert(Check(name, car, about[1], about[2], "back to stock") == 0, "the shine stayed")

	local shown = Build(name, about[2])
	CarMods.BlackWindows(shown)
	Check(name, shown, about[1], about[2], "on show")
end


local bike = Build("Hondo Blade RR", { { "Part", "Cobblestone", 0.6, "Glass" }, { "Main", "Metal", 0, "Paint" } })
bike:SetAttribute("Bike", true)
local screen = bike:FindFirstChild("Model"):GetChildren()[1]
CarMods.Apply(bike, {})
assert(math.abs(screen.Transparency - 0.6) < 0.001 and not Dark(screen), "a stock screen was blacked")
CarMods.Apply(bike, { Tint = "Light" })
assert(math.abs(screen.Transparency - 0.35) < 0.001 and Dark(screen), "a tinted screen")


local wreck = Build("Abandoned car", { { "Windshield", "CorrodedMetal", 0.7 }, { "Windows Trim", "CorrodedMetal", 0 } })
CarMods.BlackWindows(wreck)
local parts = wreck:FindFirstChild("Model"):GetChildren()
assert(parts[1].Transparency == 0 and Dark(parts[1]) and not Dark(parts[2]), "a wreck")
local Breakables = Load("src/ReplicatedStorage/Breakables.luau")
local function Pane(): any
	local pane = roblox.Instance.new("Part")
	pane.Material, pane.Size = Enum.Material.Glass, roblox.Vector3.new(7, 1.4, 6)
	return pane
end
local shop, window = Pane(), Pane()
window:SetAttribute("Glass", true)
assert(Breakables.IsWindow(shop) and not Breakables.IsWindow(window), "which windows break")


local V, C = roblox.Vector3, roblox.CFrame
local step, camera, seated = nil, { CFrame = C.new() }, nil
local signal = { Connect = function() return { Disconnect = function() end } end, Once = function() end }
local seatChanged = nil
local humanoid = { Health = 100, GetPropertyChangedSignal = function() return { Connect = function(_, call) seatChanged = call end } end }
local character = { WaitForChild = function() return humanoid end, GetDescendants = function() return {} end, FindFirstChild = function() return nil end,
	GetAttribute = function() return nil end, IsDescendantOf = function() return true end, DescendantAdded = signal, Destroying = signal }
local me = { Character = character, CharacterAdded = signal }
local services = {
	Players = { LocalPlayer = me, PlayerAdded = signal, GetPlayers = function() return { me } end },
	RunService = { BindToRenderStep = function(_, _, _, call) step = call end },
}
local storage = { WaitForChild = function(self) return self end }
luau.load(fs.readFile("src/StarterPlayerScripts/InCar.client.luau"), { debugName = "InCar", environment = {
	game = { GetService = function(_, name) return services[name] or storage end }, workspace = { CurrentCamera = camera }, Vector3 = V,
	Enum = { RenderPriority = { Last = { Value = 2000 } } }, task = { spawn = function(call, ...) call(...) end, defer = function() end },
	require = function() return { Start = function() end, CarOf = function() if seated then return seated, seated.Chassis end return nil, nil end } end,
} })()
local function Car(low: any, high: any): any
	local pane = { IsA = function() return true end, GetAttribute = function() return true end, CFrame = C.new((low + high) / 2), Size = high - low, LocalTransparencyModifier = 0 }
	return { Pane = pane, Chassis = { CFrame = C.new() }, GetDescendants = function() return { pane } end, GetAttribute = function() return nil end,
		SetAttribute = function(self, name, value) self[name] = value end }
end
local function Sit(car: any)
	seated = car
	humanoid.SeatPart = if car then {} else nil
	seatChanged()
end
local function Seen(car: any, at: any): boolean
	camera.CFrame = C.new(at)
	step()
	return car.Pane.LocalTransparencyModifier == 1
end
local truck, bastion, valla = Car(V.new(-3.1, 4.4, -4.8), V.new(3.1, 6.1, 5.9)), Car(V.new(-4.9, 3.5, -2.1), V.new(4.9, 7.2, 12.5)), Car(V.new(-3.9, 2.1, -4.4), V.new(3.9, 4, 7.5))
local HEAD, BONNET, BEHIND = V.new(-1.6, 4.8, 0.4), V.new(0, 4.5, -0.6), V.new(0, 7, 15)
for name, car in { Dubstepper = truck, ["Brute Bastion"] = bastion } do
	Sit(car)
	assert(not Seen(car, BEHIND) and Seen(car, HEAD) and Seen(car, BONNET) and not Seen(car, BEHIND), name .. ": seeing out")
	Seen(car, HEAD)
	assert(car.SeeOut, name .. ": and the copies of a crashed car's windows")
	Sit(nil)
	assert(not Seen(car, HEAD) and not car.SeeOut, name .. ": black again once you're out")
end
Sit(valla)
assert(Seen(valla, V.new(-1.7, 2.6, -1.4)) and not Seen(valla, V.new(0, 4.2, -2.1)), "a low car's bonnet camera is outside it")
Seen(valla, V.new(-1.7, 2.6, -1.4))
Sit(truck)
assert(Seen(truck, HEAD) and valla.Pane.LocalTransparencyModifier == 0, "the car left behind")
me.Character = nil
assert(not Seen(truck, HEAD), "your body gone while in the car")
print("windows_test passed")
