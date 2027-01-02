




local fs = require("./gamefiles")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3

local FPS = 60
local clock = 100


local Thing = {}
Thing.__index = function(self, key) return Thing[key] or (key ~= "Kids" and rawget(self, "Kids") and rawget(self, "Kids")[key]) or nil end
local function New(class: string, name: string, props)
	local thing = setmetatable(props or {}, Thing)
	thing.ClassName, thing.Name, thing.Kids, thing.Attributes = class, name, {}, {}
	return thing
end
function Thing:Add(child) self.Kids[child.Name] = child child.Parent = self return child end
function Thing:FindFirstChild(name) return self.Kids[name] end
Thing.WaitForChild = Thing.FindFirstChild
function Thing:FindFirstChildOfClass(class)
	for _, child in self.Kids do if child.ClassName == class then return child end end
	return nil
end
function Thing:GetAttribute(name) return self.Attributes[name] end
function Thing:HasTag() return false end
function Thing:IsA(class) return class == self.ClassName end
function Thing:GetPivot() return self.Kids.HumanoidRootPart.CFrame end
function Thing:GetChildren()
	local list = {}
	for _, child in self.Kids do table.insert(list, child) end
	return list
end
Thing.GetDescendants = Thing.GetChildren

local modules = {}
local storage = New("Folder", "ReplicatedStorage")
local client = storage:Add(New("Folder", "Client"))
storage:Add(New("Folder", "MeleeSounds"))
local PATHS = {
	HeavyArmour = "src/ReplicatedStorage/HeavyArmour.luau", MeleeConfig = "src/ReplicatedStorage/MeleeConfig.luau",
	MeleePoses = "src/ReplicatedStorage/MeleePoses.luau", GunTiming = "src/ReplicatedStorage/GunTiming.luau",
}
storage:Add(New("ModuleScript", "AdminRanks"))
modules.AdminRanks = {}
for name in PATHS do storage:Add(New("ModuleScript", name)) end
for _, name in { "BodyLean", "HitReactions" } do
	client:Add(New("ModuleScript", name))
	PATHS[name] = `src/ReplicatedStorage/Client/{name}.luau`
end
client:Add(New("ModuleScript", "IsFirstPerson"))
modules.IsFirstPerson = function() return false end

local world = New("Workspace", "workspace", { CurrentCamera = { CFrame = CFrame.identity } })
function world:GetServerTimeNow() return clock end
local services = {
	ReplicatedStorage = storage, RunService = { IsStudio = function() return false end }, Players = { LocalPlayer = {} },
}
local fakeGame = { GetService = function(_, name) return services[name] end }
local function Require(module)
	if modules[module.Name] then return modules[module.Name] end
	local made = luau.load(fs.readFile(PATHS[module.Name]), { debugName = module.Name, environment = {
		game = fakeGame, workspace = world, script = module, require = Require, CFrame = CFrame, Vector3 = Vector3, Color3 = Color3,
		Instance = { new = function(class) return New(class, class, { Play = function() end, Ended = { Once = function() end } }) end },
		Enum = roblox.Enum, os = setmetatable({ clock = function() return clock end }, { __index = os }),
	} })()
	modules[module.Name] = made
	return made
end
local MeleeConfig, MeleePoses = Require(storage.Kids.MeleeConfig), Require(storage.Kids.MeleePoses)
local HitReactions = Require(client.Kids.HitReactions)


local function Joint(name, x, y, z, turn, x1, y1, z1)
	return New("Motor6D", name, { C0 = CFrame.new(x, y, z) * turn, C1 = CFrame.new(x1, y1, z1) * turn, Transform = CFrame.identity })
end
local BACK = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
local RIGHT, LEFT = CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
local function Body(tool)
	local character = New("Model", "Somebody", { Parent = world })
	local root = character:Add(New("Part", "HumanoidRootPart", { CFrame = CFrame.new(0, 3, 0), AssemblyLinearVelocity = Vector3.zero }))
	local torso = character:Add(New("Part", "Torso", { Size = Vector3.new(2, 2, 1) }))
	character:Add(New("Humanoid", "Humanoid", { FloorMaterial = roblox.Enum.Material.Concrete, Health = 100, MaxHealth = 100 }))
	root:Add(Joint("RootJoint", 0, 0, 0, BACK, 0, 0, 0))
	torso:Add(Joint("Neck", 0, 1, 0, BACK, 0, -0.5, 0))
	torso:Add(Joint("Right Shoulder", 1, 0.5, 0, RIGHT, -0.5, 0.5, 0))
	torso:Add(Joint("Left Shoulder", -1, 0.5, 0, LEFT, 0.5, 0.5, 0))
	torso:Add(Joint("Right Hip", 1, -1, 0, RIGHT, 0.5, 1, 0))
	torso:Add(Joint("Left Hip", -1, -1, 0, LEFT, -0.5, 1, 0))
	if tool then character:Add(tool) end
	return character
end

local function Look(character)
	local root, torso = character.Kids.HumanoidRootPart.Kids, character.Kids.Torso.Kids
	local at = { Torso = root.RootJoint.C0 * root.RootJoint.Transform * root.RootJoint.C1:Inverse() }
	for name, part in { Neck = "Head", ["Right Shoulder"] = "RightArm", ["Left Shoulder"] = "LeftArm", ["Right Hip"] = "RightLeg", ["Left Hip"] = "LeftLeg" } do
		at[part] = at.Torso * torso[name].C0 * torso[name].Transform * torso[name].C1:Inverse()
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool then at.Handle = at.RightArm * CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0) * tool.Grip:Inverse() end
	return at
end
local function Rest(character)
	for _, part in { character.Kids.HumanoidRootPart, character.Kids.Torso } do
		for _, joint in part.Kids do joint.Transform = CFrame.identity end
	end
end



local function Tilt(degrees) return CFrame.Angles(math.rad(degrees), 0, 0) end
local TOOLS = {
	Fists = { Grip = CFrame.identity },
	Knife = { Grip = CFrame.new(0, 0.06, 0) * Tilt(55), From = Vector3.new(0, -0.26, 0), To = Vector3.new(0, 1.28, 0) },
	Machete = { Grip = CFrame.new(0, 0.065, -0.24) * Tilt(15), From = Vector3.new(0, -0.3, 0), To = Vector3.new(0, 2.02, 0) },
	Crowbar = { Grip = CFrame.new(0, 0.065, -0.24) * Tilt(15), From = Vector3.new(0, -0.35, 0), To = Vector3.new(0, 2.25, 0) },
	Bat = { Grip = CFrame.new(0, 0.043, -0.246) * Tilt(10), LeftHand = Vector3.new(0, -0.45, 0), From = Vector3.new(0, -0.95, 0), To = Vector3.new(0, 2.32, 0) },
	Sledgehammer = { Grip = CFrame.new(0, 0, -0.25), LeftHand = Vector3.new(0, -0.25, 0), From = Vector3.new(0, -0.99, 0), To = Vector3.new(0, 2.27, 0) },
}
local function Tool(key)
	local made = New("Tool", key, { Grip = TOOLS[key].Grip })
	made.Attributes = { Melee = key, LeftHand = TOOLS[key].LeftHand }
	return made
end


local bad, frames = {}, {}
local function Check(ok, what) if not ok then table.insert(bad, what) end end
local function Turned(a, b) return math.deg(select(2, (a:Inverse() * b):ToAxisAngle())) end

local function Depth(point, space, size)
	local p = space:PointToObjectSpace(point)
	return math.min(size.X / 2 - math.abs(p.X), size.Y / 2 - math.abs(p.Y), size.Z / 2 - math.abs(p.Z))
end
local CHEST, HEAD = Vector3.new(2, 2, 1), Vector3.new(1.2, 1.2, 1.2)
local FEET = { "LeftLeg", "RightLeg" }

local whooshes = 0
MeleePoses.Whoosh = nil
storage.Kids.MeleeSounds:Add(New("Folder", "Whoosh"))
storage.Kids.MeleeSounds.Kids.Whoosh.GetChildren = function()
	whooshes += 1
	return { { Clone = function() return { Volume = 1, Play = function() end, Ended = { Once = function() end } } end } }
end

local function Swing(key, kind, index, stopFor)
	local tool, config = Tool(key), MeleeConfig.Weapons[key]
	local character = Body(tool)
	if TOOLS[key].To or key == "Fists" then tool:Add(New("Part", "Handle", { Parent = tool, IsA = function() return false end })) end
	local attack = MeleeConfig.Attack(config, kind)
	local move = MeleeConfig.Moves[kind] and kind
	local name = `{key} {kind}{if kind == "Light" then " " .. index else ""}{if stopFor then " (hits)" else ""}`
	local lands, length = MeleeConfig.LandsAt(attack), MeleeConfig.Duration(attack)

	for _ = 1, 30 do
		clock += 1 / FPS
		Rest(character)
		MeleePoses.Pose(character, 1 / FPS, false)
	end
	local start = Look(character)
	local at = clock
	local values = character.Attributes
	values.MeleeSwingAt, values.MeleeHeavy, values.MeleeIndex, values.MeleeMove = at, kind == "Heavy", index, move
	whooshes = 0
	local landed = 0
	MeleePoses.OnLanding = function() landed += 1 end

	local off = 0
	local reachesFor = TOOLS[key].To or Vector3.zero
	local last, fastest, fastestAt, spin = nil, 0, 0, 0
	local inHead, inChest, low, high = -1, -1, 9, -9
	local stopped = false
	local list = {}
	for frame = 0, math.ceil((length + 0.1) * FPS * 2) do
		clock = at + frame / FPS / 2
		local t = clock - at
		if stopFor and not stopped and t >= lands then
			stopped = true
			MeleePoses.Stop(character, at, stopFor)
		end
		Rest(character)
		MeleePoses.Pose(character, 1 / FPS / 2, false)
		MeleePoses.Cleanup()
		local now = Look(character)
		table.insert(list, now)
		for part, cf in now do Check(cf.X == cf.X and cf.Position.Magnitude < 8, `{name}: {part} is lost at {t}`) end
		local hand = if MeleePoses.Attack(config.Style, kind == "Heavy", index, move).Left then now.LeftArm * Vector3.new(0, -1, 0) else now.Handle * reachesFor
		if key == "Fists" and kind == "Light" and index % 3 ~= 2 then hand = now.LeftArm * Vector3.new(0, -1, 0) end
		if kind == "Kick" then hand = now.RightLeg * Vector3.new(0, -1, 0) end
		if last then
			local speed = (hand - last.Hand).Magnitude * FPS * 2
			if speed > fastest and t < length * 0.75 then fastest, fastestAt = speed, t end
			spin = math.max(spin, Turned(last.Now.RightArm.Rotation, now.RightArm.Rotation) * 2)
		end
		last = { Hand = hand, Now = now }
		off = math.max(off, (now.Head.Position - Vector3.new(0, 1.5, 0)).Magnitude, now.Torso.Position.Magnitude)
		if TOOLS[key].To then
			for k = 0.3, 1, 0.1 do
				local point = now.Handle * TOOLS[key].From:Lerp(TOOLS[key].To, k)
				inHead, inChest = math.max(inHead, Depth(point, now.Head, HEAD)), math.max(inChest, Depth(point, now.Torso, CHEST))
			end
		end
		if not move then
			for _, leg in FEET do
				local foot = (now[leg] * Vector3.new(0, -1, 0)).Y + 3
				low, high = math.min(low, foot), math.max(high, foot)
			end
		end
	end
	local finish = list[#list]
	for part, cf in finish do
		Check((cf.Position - start[part].Position).Magnitude < 0.6 or key == "Fists", `{name}: {part} doesn't come back`)
	end
	print(string.format("%-26s lands %.3f  fastest %3d studs/s at %.3f  arm turns %3d a frame  head %.2f chest %.2f  feet %.2f to %.2f  drawn %.2f off",
		name, lands, fastest, fastestAt, spin, inHead, inChest, low, high, off))
	if kind ~= "Grab" then Check(stopFor or math.abs(fastestAt - lands) < 0.035, `{name}: fastest at {fastestAt}, lands at {lands}`) end
	Check(spin < 75, `{name}: the arm turns {spin} degrees in a frame`)
	Check(inHead < 0.1, `{name}: {inHead} into the head`)
	Check(inChest < 0.12, `{name}: {inChest} into the chest`)
	if not move then Check(low > -0.15 and high < 0.15, `{name}: feet from {low} to {high}`) end
	Check(off < 1.3, `{name}: drawn {off} studs from where they are`)
	Check(whooshes >= 1 and whooshes <= 2 and landed == 1, `{name}: {whooshes} whooshes, landed {landed} times`)
	frames[name] = list
end
for _, key in { "Fists", "Knife", "Machete", "Crowbar", "Bat", "Sledgehammer" } do
	for index = 1, #MeleePoses.Styles[MeleeConfig.Weapons[key].Style].Light do Swing(key, "Light", index) end
	Swing(key, "Heavy", 1)
	Swing(key, "Light", 1, 0.09)
	Swing(key, "Kick", 1)
end
Swing("Fists", "Grab", 1)


Check(MeleeConfig.NextIndex(7, 5) == 1 and MeleeConfig.NextIndex(2, 0.1) == 3, "the chain starts again after a rest")
for _, hit in {
	{ "from the front", CFrame.new(0, 3, -4) * CFrame.Angles(0, math.pi, 0), Vector3.new(-1, 0, -0.35).Unit },
	{ "from behind", CFrame.new(0, 3, 4), Vector3.new(0, 0, -1) },
	{ "from above", CFrame.new(0, 3, -4) * CFrame.Angles(0, math.pi, 0), Vector3.new(0, -1, -0.35).Unit },
	{ "in the stomach", CFrame.new(0, 3, -4) * CFrame.Angles(0, math.pi, 0), Vector3.new(0, 0, -1), true },
} do
	local character = Body(nil)

	for name, angle in { ["Left Hip"] = -14, ["Right Hip"] = -10 } do character.Kids.Torso.Kids[name].Transform = CFrame.Angles(0, 0, math.rad(angle)) end
	local began, before = clock, Look(character)
	HitReactions.Add(character, hit[2], hit[3], 25, 0.06, hit[4])
	local list, tipped = {}, 0
	for frame = 0, 60 do
		clock = began + frame / FPS
		HitReactions.Step()
		local now = Look(character)
		table.insert(list, now)
		tipped = math.max(tipped, Turned(before.Torso.Rotation, now.Torso.Rotation))
		for _, leg in FEET do
			local slid = (now[leg] * Vector3.new(0, -1, 0) - before[leg] * Vector3.new(0, -1, 0)).Magnitude
			Check(slid < 0.05, `hit {hit[1]}: {leg}'s foot slides {slid} at frame {frame}`)
		end
	end
	local head = list[5].Head.Position - before.Head.Position
	print(string.format("hit %-15s tips %2d degrees, head goes %.2f %.2f %.2f", hit[1], tipped, head.X, head.Y, head.Z))
	Check(tipped > 20 and tipped < 50, `hit {hit[1]}: tips {tipped}`)
	for part, cf in list[#list] do Check((cf.Position - before[part].Position).Magnitude < 0.01, `hit {hit[1]}: {part} doesn't come back`) end

	local away = (before.Head.Position - (CFrame.new(0, 3, 0):Inverse() * hit[2]).Position) * Vector3.new(1, 0, 1)
	Check((head:Dot(away) > 0) == not hit[4], `hit {hit[1]}: the head goes the wrong way`)
	frames[`Hit {hit[1]}`] = list
end

if process.args[1] then
	local out = {}
	for name, list in frames do
		out[name] = {}
		for i, now in list do
			out[name][i] = {}
			for part, cf in now do out[name][i][part] = { cf:GetComponents() } end
		end
	end
	fs.writeFile(process.args[1], serde.encode("json", out))
end

do
	local model = New("Model", "Clerk", { Parent = world })
	model:Add(New("Humanoid", "Humanoid", { FloorMaterial = roblox.Enum.Material.Concrete, Health = 100, MaxHealth = 100 }))
	model:Add(New("Part", "HumanoidRootPart", { CFrame = CFrame.new(0, 3, 0) }))
	local waist = model:Add(New("Part", "UpperTorso")):Add(Joint("Waist", 0, 0.2, 0, CFrame.identity, 0, -0.8, 0))
	local neck = model:Add(New("Part", "Head")):Add(Joint("Neck", 0, 0.8, 0, CFrame.identity, 0, -0.5, 0))
	local began = clock
	HitReactions.Add(model, CFrame.new(0, 3, 4), Vector3.new(0, 0, -1), 25, 0.06)
	local most = 0
	for frame = 0, 60 do
		clock = began + frame / FPS
		HitReactions.Step()

		local stepped = waist.Transform
		if frame % 2 == 0 then waist.Transform, neck.Transform = CFrame.identity, CFrame.identity end
		HitReactions.Again(model)
		Check(Turned(stepped, waist.Transform) < 0.01, `R15: posing twice changes frame {frame}`)
		most = math.max(most, Turned(CFrame.identity, waist.Transform))
	end
	Check(most > 20 and most < 30, `R15: tips {most}`)
	Check(waist.Transform == CFrame.identity and neck.Transform == CFrame.identity, "R15: doesn't come back")
end

for _, what in bad do print("BAD: " .. what) end
print(if #bad == 0 then "all good" else `{#bad} bad`)
if #bad > 0 then process.exit(1) end
