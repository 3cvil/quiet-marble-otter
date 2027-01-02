


local rbx = require("@lune/roblox")
local World = require("./fakegui")
local Vector3, CFrame, Color3 = rbx.Vector3, rbx.CFrame, rbx.Color3

local failed = 0
local function Check(name: string, ok: boolean, seen: any?)
	if not ok then failed += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if seen == nil then "" else "   " .. tostring(seen)))
end


local function Build(quality: number)
	local world: any = World({ Settings = { Particles = 1 } })
	local env = world.Environment
	local count = { Meshes = 0, Open = 0, Loaded = 0, Clock = 0, Slow = 0 }
	world.Count = count
	env.os = { clock = function() count.Clock += count.Slow return world.Now + count.Clock end }
	env.RaycastParams = { new = function() return {} end }
	env.typeof = function(v) return if type(v) == "userdata" or type(v) == "vector" then rbx.typeof and rbx.typeof(v) or "Vector3" else type(v) end
	env.Content = { fromObject = function(object) return { Object = object } end, fromAssetId = function(id) return { Id = id } end, none = { None = true } }
	local real = env.Enum
	env.Enum = setmetatable({}, { __index = function(_, key)
		if key == "CreateContentResult" then return { Success = "Success" } end
		if key == "MeshAttribute" then return { Normal = "Normal", UV = "UV" } end
		if key == "ImageCombineType" then return { Overwrite = 1, AlphaBlend = 2 } end
		return real[key]
	end })
	local function Mesh(points)
		count.Meshes += 1
		count.Open += 1
		local mesh: any = { Points = points or {}, Next = 0 }
		function mesh:AddVertex(at) table.insert(mesh.Points, at) return #mesh.Points end
		for _, name in { "AddUV", "AddTriangle", "AddNormal" } do mesh[name] = function() mesh.Next += 1 return mesh.Next end end
		for _, name in { "SetFaceUVs", "SetFaceNormals", "BatchSetValues" } do mesh[name] = function() assert(not mesh.Dead, "a mesh that is gone") end end
		function mesh:GetVertices() local ids = {} for i in mesh.Points do ids[i] = i end return ids end
		function mesh:BatchGetValues() return table.clone(mesh.Points) end
		function mesh:GetFaces() return { 1 } end
		function mesh:GetFaceVertices() return { 1, 2, 3 } end
		function mesh:BatchGetVertexAttributes(_, ids) local out = {} for i in ids do out[i] = { i } end return out end
		function mesh:Destroy() assert(not mesh.Dead) mesh.Dead = true count.Open -= 1 end
		return mesh
	end
	world.Services.AssetService = {
		CreateEditableMesh = function() return Mesh() end,
		CreateEditableMeshAsync = function()
			if count.Most and count.Open >= count.Most then return nil end
			count.Loaded += 1
			env.task.wait(0.02)
			local points = {}
			for x = -1, 1 do for y = -1, 1 do for z = -4, 4 do table.insert(points, Vector3.new(x * 3.5, y * 1.5, z * 2.25)) end end end
			return Mesh(points)
		end,
		CreateEditableImage = function(_, what)
			return { Size = what.Size, WritePixelsBuffer = function() end, DrawRectangle = function() end, DrawImage = function() end, Destroy = function() end }
		end,
		CreateDataModelContentAsync = function() return "Success", { Picture = true } end,
		CreateMeshPartAsync = function()
			local part = world.New("MeshPart")
			part.MeshSize = Vector3.new(7, 3, 18)
			return part
		end,
	}
	world.Services.Debris = { AddItem = function(_, object, seconds) env.task.delay(seconds, function() object:Destroy() end) end }
	world.Services.Workspace = env.workspace
	world.Modules["ReplicatedStorage/Client/CarSense"] = { Quality = function() return quality end }
	local cages = world.New("Folder")
	cages:SetAttribute("Ours", "11 12 13")
	world.Objects["ReplicatedStorage/CarCages"] = cages
	local nets = world.New("MeshPart")
	world.Objects["ReplicatedStorage/CarNets"] = nets
	local function Cage(part: any, off: Vector3, long: number)
		local target = world.New("WrapTarget")
		target.Name = part.MeshId:match("%d+")
		local half = Vector3.new(3.6, 1.6, math.round((long / 2 + 0.06) * 10) / 10)
		for name, value in { At = CFrame.new(off), Half = half, Middle = Vector3.new(0, 1, 0), Tall = 1, From = -half.Z, To = 0, Scale = 1 } :: any do
			target:SetAttribute(name, value)
		end
		target.Parent = nets
	end
	env.workspace.CurrentCamera.CFrame = CFrame.new(0, 5, 0)
	world.Player._d.Extra.Character = false
	local street = world.New("Folder")
	street.Parent = env.workspace

	function world.Car(at: Vector3, long: number?): any
		local car = world.New("Model")
		car.Name = "Car"
		local function Part(class, name, off, size, parent, id)
			local part = world.New(class)
			part.Name, part.Size, part.CFrame, part.LocalTransparencyModifier = name, size, CFrame.new(at + off), 0
			part.AssemblyLinearVelocity = Vector3.zero
			if class == "MeshPart" then
				part.MeshId, part.MeshSize, part.TextureID = "rbxassetid://" .. id, size, ""
				part:SetAttribute("Paint", true)
				Cage(part, off, long or 18)
			end
			part.Parent = parent
			return part
		end
		local rig, body = world.New("Folder"), world.New("Folder")
		rig.Name, body.Name, rig.Parent, body.Parent = "Car Rig", "Model", car, car
		Part("Part", "Chassis", Vector3.zero, Vector3.new(4, 1, 8), rig).Transparency = 1
		Part("MeshPart", "Main_Shell", Vector3.new(0, 1, 0), Vector3.new(7, 3, long or 18), body, 11)
		for i, x in { -3, 3, -3, 3 } do Part("MeshPart", "Door" .. i, Vector3.new(x, 1, i - 2), Vector3.new(0.4, 2, 3), body, 12) end
		car.Parent = street
		return car
	end
	world.Street = street
	return world
end
local function Eye(world, at: Vector3) world.Environment.workspace.CurrentCamera.CFrame = CFrame.new(at) end


do
	local world = Build(1)
	local Net = world.Require("Client/CarNet")
	local body = { Low = Vector3.new(-3.5, -1, -9), High = Vector3.new(3.5, 3, 9) }
	local plan = Net.Plan(body, 1)
	Net.Sheet(plan)
	Net.Place(plan, Vector3.new(3, 1, 0))
	Check("only the sums make no mesh", world.Count.Meshes == 0)
	local mesh = Net.Make(plan)
	Check("one to bend does", mesh ~= nil and world.Count.Meshes == 1 and #plan.Points > 300 and #plan.Ids == #plan.Points, #plan.Points)
	Check("no point twice", (function()
		local seen = {}
		for _, at in plan.Points do
			local key = ("%.3f %.3f %.3f"):format(at.X, at.Y, at.Z)
			if seen[key] then return false end
			seen[key] = true
		end
		return true
	end)())
	local task, waits = world.Environment.task, 0
	task.spawn(function() Net.Make(Net.Plan(body, 2), function() waits += 1 task.wait(0.01) end) end)
	world.Run(30)
	Check("made a little at a time", waits > 50, waits)

	local part, decal = world.New("Part"), world.New("Decal")
	part.LocalTransparencyModifier, decal.Parent = 0, part
	Net.Follow(part, decal)
	part.LocalTransparencyModifier = 1
	Check("the dirt hides with its part", decal.LocalTransparencyModifier == 1)
	decal:Destroy()
	Check("and leaves nothing on it", part:GetPropertyChangedSignal("LocalTransparencyModifier"):Count() == 0)
end


local function Paint(quality: number)
	local world = Build(quality)
	local Rules = world.Require("Client/FinishRules")
	Rules.Dirt = function() return Vector3.new(160, 140, 110), 0.5 end
	local Finish = world.Require("Client/CarFinish")
	local did = { Dirt = 0, Scrapes = 0 }
	for name in { Dirt = true, Scrapes = true } do
		local Real = Finish["Paint" .. name]
		Finish["Paint" .. name] = function(...) did[name] += 1 return Real(...) end
	end
	Finish.Watch(world.Street)
	return world, Finish, Rules, did
end
local function Scratch(rules, long: number, more: number?): string
	local list = {}
	for i = 0, more or 0 do table.insert(list, { At = Vector3.new(3.5, 1 + i, 0), Way = Vector3.new(-1, 0, 0), Along = Vector3.new(0, 0, 1), Long = long, Tall = 0.5, Heavy = 0.5 }) end
	return rules.Pack(list)
end
local function Grimes(car): number
	local count = 0
	for _, thing in car:GetDescendants() do if thing:IsA("Decal") and thing.Name == "Grime" then count += 1 end end
	return count
end

do
	local world, Finish, Rules, did = Paint(0.5)
	local cars = {}
	for i = 1, 4 do
		cars[i] = world.Car(Vector3.new(i * 12 - 30, 0, 20), 17 + i / 2)
		cars[i]:SetAttribute("Dirt", Rules.PackDirt(0.5, 0))
	end
	local function Looks(times: number) for _ = 1, times do Finish.Look() world.Run(0.4) end end
	Looks(8)
	Check("four dirty cars are painted", did.Dirt == 4 and Grimes(cars[1]) == 5 and Grimes(cars[4]) == 5, did.Dirt)
	for i = 1, 12 do
		Eye(world, Vector3.new(if i % 2 == 0 then -40 else 40, 5, 20))
		Looks(3)
	end
	Check("and turning round among them paints no more", did.Dirt <= 5, did.Dirt)


	cars[4]:SetAttribute("Scrapes", Scratch(Rules, 1))
	Eye(world, Vector3.new(cars[4].Model.Main_Shell.Position.X, 5, 15))
	Looks(4)
	local before = did.Scrapes
	Check("a scratch is painted", before >= 1, before)
	local text = Rules.PackDirt(0.5 - 1 / 16, 0)
	Check("(two letters, one phone picture)", text ~= Rules.PackDirt(0.5, 0) and math.ceil((Rules.UnpackDirt(text)) * 8) == 4)
	cars[4]:SetAttribute("Dirt", text)
	Looks(4)
	Check("dirt no phone shows paints nothing", did.Scrapes == before, did.Scrapes - before)


	for i = 1, 15 do
		cars[4]:SetAttribute("Scrapes", Scratch(Rules, 1 + i * 0.2))
		Looks(1)
	end
	Check("a scratch that grows is painted now and then", did.Scrapes - before >= 2 and did.Scrapes - before <= 5, did.Scrapes - before)
	Looks(6)
	before = did.Scrapes
	Check("and as it ended up", string.find(Finish.Painted[cars[4]].Text, Scratch(Rules, 4), 1, true) ~= nil)
	cars[4]:SetAttribute("Scrapes", Scratch(Rules, 4.2))
	Looks(1)
	cars[4]:SetAttribute("Scrapes", Scratch(Rules, 4.2, 1))
	Looks(1)
	Check("a new one shows at once", string.find(Finish.Painted[cars[4]].Text, Scratch(Rules, 4.2, 1), 1, true) ~= nil)
	cars[4]:SetAttribute("Scrapes", Scratch(Rules, 4.4, 1))
	cars[4]:SetAttribute("Dents", "A")
	Looks(1)
	Check("and so does a crash", string.find(Finish.Painted[cars[4]].Text, Scratch(Rules, 4.4, 1), 1, true) ~= nil)
	cars[4]:SetAttribute("Scrapes", nil)
	cars[4]:SetAttribute("Dirt", nil)
	Looks(1)
	Check("a wash and a repair at once", Finish.Painted[cars[4]] == nil and Grimes(cars[4]) == 0)


	for _ = 1, 5 do
		Eye(world, Vector3.new(0, 5, 900))
		Looks(1)
		Eye(world, Vector3.new(0, 5, 0))
		Looks(6)
	end
	Check("one link for each part's dirt", cars[1].Model.Main_Shell:GetPropertyChangedSignal("LocalTransparencyModifier"):Count() == 1)
	Check("no warnings", #world.Warnings == 0, world.Warnings[1])
end

do
	local world, Finish, Rules, did = Paint(0.5)
	local car, other = world.Car(Vector3.new(0, 0, 20)), world.Car(Vector3.new(0, 0, 300), 20)
	for _, one in { car, other } do one:SetAttribute("Dirt", Rules.PackDirt(0.5, 0)) end
	world.Count.Slow = 0.00005
	Finish.Look()
	world.Run(0.1)
	Check("still at it", did.Dirt == 1 and Finish.Painted[car] ~= nil and Grimes(car) == 0)
	Eye(world, Vector3.new(0, 5, 290))
	Finish.Look()
	world.Run(0.1)
	Finish.Look()
	Check("the next one's turn", Finish.Painted[car] == nil and Finish.Painted[other] ~= nil)
	world.Count.Slow = 0
	world.Run(1)
	Check("is painted", Grimes(other) == 5, Grimes(other))
	Check("without a word", #world.Warnings == 0, world.Warnings[1])
end

do
	local world, Finish, Rules, did = Paint(0.5)
	local car = world.Car(Vector3.new(0, 0, 20))
	for _, target in world.Objects["ReplicatedStorage/CarNets"]:GetChildren() do target:Destroy() end
	car:SetAttribute("Dirt", Rules.PackDirt(0.5, 0))
	for _ = 1, 6 do Finish.Look() world.Run(0.5) end
	Check("no cages, no dirt", Grimes(car) == 0 and did.Dirt == 1 and #world.Warnings == 0, did.Dirt)
end


do
	local world = Build(1)
	local Rules = world.Require("Client/DentRules")
	local Dents = world.Require("Client/CarDents")
	Dents.Watch(world.Street)
	local at = 0.4
	world.Environment.workspace._d.Extra.Blockcast = function(_, _, _, way) return if way.Z < -0.5 then { Distance = at, Normal = Vector3.new(0, 0, 1) } else nil end
	for _, same in { true, false } do
		local car = world.Car(Vector3.new(0, 0, 10))
		Dents.Look()
		Dents.Knock(car, Vector3.new(0, 0, -70))
		world.Run(1)
		local b = Dents.Bent[car]
		Check("you see your own dent at once", b ~= nil and b.Drawn and #Rules.Unpack(b.Text) == 1)
		if not b then break end
		local loaded, hits = world.Count.Loaded, Rules.Unpack(b.Text)
		hits[1].Deep += if same then 0.08 else 0.6
		car:SetAttribute("Dents", Rules.Pack(hits))
		Dents.Look()
		world.Run(1)
		Check(if same then "the server's, if it's the same, isn't bent again" else "and is if it's another", (world.Count.Loaded == loaded) == same and b.Text == car:GetAttribute("Dents") and b.Drawn, world.Count.Loaded - loaded)
		car:Destroy()
		world.Run(5)
	end

	local took = {}
	for _, word in { false, true } do
		local car = world.Car(Vector3.new(0, 0, 10))
		Dents.Look()
		world.Count.Slow = 0.002
		Dents.Knock(car, Vector3.new(0, 0, -70))
		local began, b = world.Now, Dents.Bent[car]
		if word then car:SetAttribute("Dents", b.Text) end
		Dents.Look()
		while not b.Drawn and world.Now - began < 5 do world.Run(0.02) end
		table.insert(took, world.Now - began)
		world.Count.Slow = 0
		car:Destroy()
		world.Run(5)
	end
	Check("and it is drawn no slower for that", took[2] <= took[1] + 0.03, `{took[1]} {took[2]}`)

	world.Count.Most = 1
	local car = world.Car(Vector3.new(0, 0, 10))
	Dents.Look()
	Dents.Knock(car, Vector3.new(0, 0, -70))
	world.Run(2)
	Check("with little memory they are bent after each other", Dents.Bent[car] ~= nil and Dents.Bent[car].Drawn and #world.Warnings == 0, world.Warnings[1])
	car:Destroy()
	world.Run(5)
	Check("no mesh left open", world.Count.Open == 0, world.Count.Open)
	Check("no warnings", #world.Warnings == 0, world.Warnings[1])
end


do
	local world = Build(1)
	local place = world.Environment.workspace
	local at = place
	for _, name in { "Organised", "Other", "CarDealership", "Spawned Cars" } do
		local folder = world.New("Folder")
		folder.Name, folder.Parent = name, at
		at = folder
	end
	world.Services.Lighting._d.Extra.ClockTime = 12
	world.Modules["ReplicatedStorage/Hell"] = { On = function() return false end }
	world.Modules["ReplicatedStorage/Client/CarExhaust"] = { Pop = function() end, Crackle = function() end }
	world.Modules["StarterPlayerScripts/GameInputs"] = { Pressed = function() end }
	local Lamps = world.Require("Client/CarLamps")
	local sums, last, Of = 0, nil :: any, Lamps.Of
	Lamps.Of = function(car) sums += 1 last = Of(car) return last end
	world.Start("CarLights")
	local function Parked(where: Vector3)
		local car = world.Car(where)
		local seat = world.New("Seat")
		seat.Name, seat.Parent = "DriverSeat", car["Car Rig"]
		car:SetAttribute("ModsReady", true)
		car.Parent = at
		return car, seat
	end
	local function Glows(car): number
		local count = 0
		for _, thing in car:GetDescendants() do if thing:IsA("SpotLight") then count += 1 end end
		return count
	end
	local car, seat = Parked(Vector3.new(0, 0, 20))
	local away = Parked(Vector3.new(0, 0, 2000))
	world.Run(3)
	Check("a car near you has its lamps, one far off none", Glows(car) == 1 and Glows(away) == 0)
	Eye(world, Vector3.new(0, 5, 1600))
	world.Run(0.1)
	Check("till you get there", Glows(away) == 1)
	Eye(world, Vector3.new(0, 5, 0))
	world.Run(2)
	sums = 0
	world.Run(3)
	Check("a parked one is looked at twice a second", sums >= 4 and sums <= 8, sums)
	seat._d.Extra.Occupant = true
	world.Run(0.1)
	Check("somebody gets in: lit at once", last.Head == "Day")
	sums = 0
	world.Run(1)
	Check("and is kept up with", sums >= 14, sums)
	seat._d.Extra.Occupant = nil
	world.Run(9)
	sums = 0
	car:SetAttribute("EngineHurt", 0.9)
	world.Run(0.1)
	Check("badly hurt while parked: its hazards start at once", sums >= 1 and last.TurnLeft)
	sums = 0
	world.Run(1)
	Check("and keep flashing", sums >= 14, sums)
	for _, one in { car, away } do one:Destroy() end
	world.Run(0.2)
end

print(if failed == 0 then "\nAll car paint tests pass" else `\n{failed} FAILED`)
if failed > 0 then error("carpaint_test failed", 0) end
