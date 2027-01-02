
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local V = Vector3.new
local fake = {}


fake.Any = setmetatable({}, {
	__index = function(self) return self end, __call = function(self) return self end, __newindex = function() end,
	__iter = function() return next, {} end, __concat = function() return "" end,
	__add = function(self) return self end, __sub = function(self) return self end, __mul = function(self) return self end, __div = function(self) return self end,
	__unm = function(self) return self end, __eq = function() return false end, __lt = function() return false end, __le = function() return false end,
}) :: any

local IS = {
	Part = { "BasePart" }, MeshPart = { "BasePart" }, Motor6D = { "JointInstance" }, Weld = { "JointInstance" }, IntValue = { "ValueBase" }, Tool = { "BackpackItem" },
}
local METHODS: any = {}

local function Event(self: any, name: string): any
	local heard = rawget(self, name)
	if not heard then
		heard = { Runs = {} }
		function heard.Connect(_, run) heard.Runs[run] = true return { Disconnect = function() heard.Runs[run] = nil end } end
		rawset(self, name, heard)
	end
	return heard
end
local NOTHING = { Connect = function() return { Disconnect = function() end } end }
function fake.New(class: string, name: string?, props: any?): any
	local self: any = setmetatable({ ClassName = class, Name = name or class, Kids = {}, Attributes = {}, Tags = {}, Fields = props or {} }, {
		__index = function(self, key)
			local method = METHODS[key]
			if method then return method end
			local fields = rawget(self, "Fields")
			if fields[key] ~= nil then return fields[key] end
			if key == "Parent" then return rawget(self, "Holder") end
			if key == "Position" then return fields.CFrame.Position end
			if key == "AttributeChanged" then return Event(self, "AttributeHeard") end
			if key == "DescendantAdded" or key == "ChildAdded" or key == "AncestryChanged" then return NOTHING end
			for _, kid in rawget(self, "Kids") do if kid.Name == key then return kid end end
			return nil
		end,
		__newindex = function(self, key, value)
			if key == "Parent" then
				local old = rawget(self, "Holder")
				if old and old.Kids then table.remove(old.Kids, table.find(old.Kids, self) or #old.Kids + 1) end
				rawset(self, "Holder", value)
				if value and value.Kids then table.insert(value.Kids, self) end
			elseif key == "Position" and type(value) == "userdata" then
				self.Fields.CFrame = self.Fields.CFrame.Rotation + value
			else
				self.Fields[key] = value
			end
		end,
		__iter = function(self) return next, self.Kids end,
	})
	return self
end
local function IsA(self, class) return self.ClassName == class or class == "Instance" or (IS[self.ClassName] ~= nil and table.find(IS[self.ClassName], class) ~= nil) end
function METHODS.IsA(self, class) return IsA(self, class) end
function METHODS.GetChildren(self) return table.clone(self.Kids) end
function METHODS.GetDescendants(self)
	local list = {}
	local function Walk(at) for _, kid in at.Kids do table.insert(list, kid) Walk(kid) end end
	Walk(self)
	return list
end
function METHODS.FindFirstChild(self, name, deep)
	for _, kid in if deep then self:GetDescendants() else self.Kids do if kid.Name == name then return kid end end
	return nil
end
METHODS.WaitForChild = METHODS.FindFirstChild
function METHODS.FindFirstChildOfClass(self, class) for _, kid in self.Kids do if kid.ClassName == class then return kid end end return nil end
function METHODS.FindFirstChildWhichIsA(self, class) for _, kid in self.Kids do if IsA(kid, class) then return kid end end return nil end
function METHODS.FindFirstAncestor() return nil end
function METHODS.IsDescendantOf(self) return self.Parent ~= nil end
function METHODS.GetPivot(self) return self.Fields.PrimaryPart.CFrame end
function METHODS.GetAttribute(self, name) return self.Attributes[name] end
function METHODS.SetAttribute(self, name, value)
	local was = self.Attributes[name]
	self.Attributes[name] = value
	if was ~= value then for run in Event(self, "AttributeHeard").Runs do run(name) end end
end
function METHODS.HasTag(self, tag) return self.Tags[tag] == true end
function METHODS.AddTag(self, tag) self.Tags[tag] = true end
function METHODS.GetPlayingAnimationTracks(self) return self.Fields.Tracks or {} end
function METHODS.GetPropertyChangedSignal() return NOTHING end
METHODS.GetAttributeChangedSignal = METHODS.GetPropertyChangedSignal
function METHODS.Clone(self)
	local copy = fake.New(self.ClassName, self.Name, table.clone(self.Fields))
	copy.Attributes, copy.Tags = table.clone(self.Attributes), table.clone(self.Tags)
	for _, kid in self.Kids do kid:Clone().Parent = copy end
	return copy
end
function METHODS.Destroy(self) self.Parent = nil rawset(self, "Gone", true) end
function METHODS.ClearAllChildren(self) table.clear(self.Kids) end

function fake.Part(name: string, size: any, parent: any?): any
	local part = fake.New("Part", name, { Size = size, CFrame = CFrame.new(), Transparency = 0, Color = { ToHex = function() return "c" end }, Material = fake.Any, AssemblyLinearVelocity = Vector3.zero, LocalTransparencyModifier = 0 })
	part.Parent = parent
	return part
end


local SIDE = CFrame.fromMatrix(Vector3.zero, V(0, 0, -1), V(0, 1, 0), V(1, 0, 0))
local UP = CFrame.fromMatrix(Vector3.zero, V(-1, 0, 0), V(0, 0, 1), V(0, 1, 0))
local LIMBS = {
	{ "Right Shoulder", "Right Arm", V(1, 0.5, 0), V(-0.5, 0.5, 0), 1 }, { "Left Shoulder", "Left Arm", V(-1, 0.5, 0), V(0.5, 0.5, 0), -1 },
	{ "Right Hip", "Right Leg", V(1, -1, 0), V(0.5, 1, 0), 1 }, { "Left Hip", "Left Leg", V(-1, -1, 0), V(-0.5, 1, 0), -1 },
}

function fake.Body(width: number, scale: number): any
	local body = fake.New("Model", "Body")
	local root = fake.Part("HumanoidRootPart", V(2, 2, 1) * scale, body)
	root.Fields.CFrame = CFrame.new(0, 3 * scale, 0)
	body.Fields.PrimaryPart = root
	local torso = fake.Part("Torso", V(2 * width, 2, 1) * scale, body)
	local head = fake.Part("Head", V(2, 1, 1) * scale, body)
	local function Joint(name, from, to, c0, c1)
		local joint = fake.New("Motor6D", name, { Part0 = from, Part1 = to, C0 = c0, C1 = c1, Transform = CFrame.new() })
		joint.Parent = from
	end
	Joint("RootJoint", root, torso, UP, UP)
	Joint("Neck", torso, head, CFrame.new(V(0, 1, 0) * scale) * UP, CFrame.new(V(0, -0.5, 0) * scale) * UP)
	for _, limb in LIMBS do
		local part = fake.Part(limb[2], V(width, 2, width) * scale, body)
		local turn = if limb[5] == 1 then SIDE else SIDE:Inverse()
		Joint(limb[1], torso, part, CFrame.new(V(limb[3].X * width, limb[3].Y, 0) * scale) * turn, CFrame.new(V(limb[4].X * width, limb[4].Y, 0) * scale) * turn)
	end
	local humanoid = fake.New("Humanoid", "Humanoid", { Health = 100, FloorMaterial = "Grass", Sit = false })
	humanoid.Parent = body
	fake.New("Animator", "Animator").Parent = humanoid
	return body
end


function fake.Gun(gun: any, body: any): any
	local tool = fake.New("Tool", gun.Name, { Enabled = true })
	tool:AddTag("Gun")
	for key, value in gun.Attributes do tool:SetAttribute(key, value) end
	local handle = nil
	for _, part in gun.Parts do
		local made = fake.Part(part.Name, part.Size, tool)
		made.Fields.CFrame, made.Fields.At = part.At, part.At
		made.Fields.Transparency = if part.Seen then 0 else 1
		if part.Name == "Handle" then handle = made end
	end
	fake.New("Motor6D", "Slide", { Part0 = handle }).Parent = handle
	fake.New("IntValue", "Ammo", { Value = 10 }).Parent = tool
	local arm = body:FindFirstChild("Right Arm")
	fake.New("Weld", "RightGrip", { Part0 = arm, Part1 = handle, C0 = CFrame.new(), C1 = CFrame.new() }).Parent = arm
	tool.Parent = body
	return tool
end


function fake.Settle(body: any)
	local function Put(joint) joint.Part1.Fields.CFrame = joint.Part0.CFrame * joint.C0 * (joint.Transform or CFrame.new()) * joint.C1:Inverse() end
	Put(body.HumanoidRootPart.RootJoint)
	for _, joint in body.Torso.Kids do if joint.ClassName == "Motor6D" then Put(joint) end end
	local tool = body:FindFirstChildOfClass("Tool")
	local grip = body["Right Arm"]:FindFirstChild("RightGrip")
	if not tool or not grip then return end
	Put(grip)
	for _, part in tool.Kids do if part.Fields.At then part.Fields.CFrame = tool.Handle.CFrame * part.Fields.At end end
end

function fake.Rest(body: any)
	for _, joint in body:GetDescendants() do if joint.ClassName == "Motor6D" and joint.Fields.Transform then joint.Fields.Transform = CFrame.new() end end
end




function fake.Stage(): any
	local fs, luau = require("./gamefiles"), require("@lune/luau")
	local stage: any = { Now = 1000, Bodies = {}, First = false, Aim = false, Bound = {}, Snow = 0, Look = CFrame.new(0, 4.5, 0) }
	local Any = fake.Any
	local Enum: any = setmetatable({}, { __index = function(_, kind)
		return setmetatable({}, { __index = function(_, item) return if kind == "RenderPriority" then { Value = 200 } elseif kind == "AnimationPriority" then { Value = if item == "Core" then 1000 elseif item == "Idle" then 0 else 2 } else `{kind}.{item}` end })
	end })
	local camera: any = fake.New("Camera", "Camera", { CFrame = stage.Look, CameraType = "CameraType.Custom", FieldOfView = 70, ViewportSize = roblox.Vector2.new(1280, 720) })
	camera.Fields.ViewportPointToRay = function(self) return { Origin = self.CFrame.Position, Direction = self.CFrame.LookVector } end
	camera.Fields.WorldToViewportPoint = function() return Vector3.zero end
	local workspace: any = fake.New("Workspace", "Workspace", {
		CurrentCamera = camera, Raycast = function(_, from, way) return if stage.Ray then stage.Ray(from, way) else nil end, GetServerTimeNow = function() return stage.Now end,
	})
	workspace.Fields.GetAttribute = function(_, name) return if name == "Snowing" then stage.Snow else nil end
	local gui = fake.New("PlayerGui", "PlayerGui")
	local function Player(body, id: number): any
		local player = fake.New("Player", "Player" .. id, { UserId = id, Character = body })
		player.Fields.WaitForChild = function() return gui end
		player.Fields.GetMouse = function() return Any end
		return player
	end
	local me = Player(nil, 1)
	stage.Players = { me }
	function stage.Join(body: any, id: number): any
		local player = if #stage.Bodies == 0 then me else Player(body, id)
		player.Fields.Character, player.Fields.UserId = body, id
		if #stage.Bodies > 0 then table.insert(stage.Players, player) end
		body.Parent = workspace
		table.insert(stage.Bodies, body)
		return player
	end
	local pose: any = nil

	local heard = {}
	local function Heard(tag: string): any
		heard[tag] = heard[tag] or { Added = {}, Removed = {}, Has = {} }
		return heard[tag]
	end
	function stage.Tag(thing: any, tag: string, on: boolean)
		thing.Tags[tag] = if on then true else nil
		local has = Heard(tag).Has
		if on then table.insert(has, thing) else table.remove(has, table.find(has, thing) or #has + 1) end
		for _, run in if on then Heard(tag).Added else Heard(tag).Removed do run(thing) end
	end
	local services: any = {
		Players = { LocalPlayer = me, GetPlayers = function() return stage.Players end, GetPlayerFromCharacter = function(_, body)
			for _, player in stage.Players do if player.Character == body then return player end end
			return nil
		end, GetPlayerByUserId = function(_, id)
			for _, player in stage.Players do if player.UserId == id then return player end end
			return nil
		end },
		RunService = { IsStudio = function() return false end, Heartbeat = { Connect = function() end }, PreSimulation = { Connect = function(_, run) pose = run end },
			BindToRenderStep = function(_, name, _, run) stage.Bound[name] = run end },
		CollectionService = {
			GetTagged = function(_, tag) return table.clone(Heard(tag).Has) end,
			GetInstanceAddedSignal = function(_, tag) return { Connect = function(_, run) table.insert(Heard(tag).Added, run) end } end,
			GetInstanceRemovedSignal = function(_, tag) return { Connect = function(_, run) table.insert(Heard(tag).Removed, run) end } end,
		},
		GuiService = { ReducedMotionEnabled = false }, UserInputService = Any,
	}
	local modules: any = {
		AdminRanks = {}, HeavyArmour = { Worn = function(body) return body ~= nil and body:GetAttribute("HeavyArmour") == true end, Scale = function() return 1 end },
		MeleePoses = { Local = {}, Pose = function() end, Cleanup = function() end, Held = function(t) return t end, Stopped = function(_, _, t) return t end },
		MeleeConfig = { Of = function() return nil, nil end }, BikePoses = { On = function() return false end, Pose = function() end },
		CameraFeel = { Fov = 0, Punch = 0, Share = 0, Phase = 0, Strength = 0, LandedAt = 0, JumpedAt = 0, LandSpeed = 0 }, BagToss = { Pose = function() end, Robbing = function(body) return body:GetAttribute("TestRobbing") == true end, Away = function() return 0 end },
		TurretPose = { Pose = function() end, Cleanup = function() end }, PlayerSettings = { Get = function(name) return if name == "PistolGrip" or name == "WalkStyle" then 0 else 1 end, Held = function() return stage.Aim end, Key = function() return nil end },
		GunSpread = { KickLook = function() return 1 end, Mounted = function() return nil end, Window = function() return nil end, Lean = function() return Vector3.new(1.5, 1.2, 0) end, OutOfWindow = function() return true end },
		GunMods = { For = function() return nil end, AimSpeed = function() return 1 end, Fitted = function() return {} end, Kit = function(tool)
			local kit = {}
			for id in string.gmatch(tool:GetAttribute("Mods") or "", "[^,]+") do kit[id] = true end
			return kit
		end },
		AmmoTypes = { Of = function(tool) return if tool:GetAttribute("Category") == "Shotgun" then "Shells" else "Rifle" end, Calibre = function() return "9mm" end, ShellFed = function(tool) return tool:GetAttribute("Category") == "Shotgun" end },
		GunModVisuals = {}, UIStyle = { Touch = function() return false end }, GunCrosshair = { Offset = function() return nil end, Middle = function() return roblox.Vector2.new(0, 0) end, SetAimingDownSights = function() end },
		SightDots = { Make = function() return nil end }, IsFirstPerson = function() return stage.First end, FreeLook = { View = function(view) return view end },
		WallRoom = { Ignore = function() return {} end, Hit = function() return nil end },
	}

	local folder: any = {}
	setmetatable(folder, { __index = function(_, name)
		if name == "WaitForChild" or name == "FindFirstChild" then return function(_, child) return folder[child] end end
		if name == "RemoteEvents" or name == "KeyframeAnims" or name == "Client" or name == "Movement" or name == "Weapons" or name == "Guns" then return folder end
		if name == "Sprint" then return { GetKeyframes = function() return {} end } end
		if name == "GunAim" or name == "HeadLook" then return { FireServer = function() end } end
		return name
	end })
	services.ReplicatedStorage = folder
	local environment: any
	local function Load(path: string): any
		return luau.load(fs.readFile(path), { debugName = path, environment = environment })()
	end
	environment = {
		script = { Parent = folder }, workspace = workspace, Vector3 = Vector3, Vector2 = roblox.Vector2, CFrame = CFrame, Enum = Enum,
		Color3 = Any, UDim = Any, UDim2 = Any, NumberSequence = Any, NumberSequenceKeypoint = Any, RaycastParams = Any, CollisionGroup = Any,
		Instance = { new = function(class, parent)
			local made = fake.New(class, class, { CFrame = CFrame.new(), Transparency = 0, Size = Vector3.one, AbsoluteSize = Vector3.one * 100 })
			made.Parent = parent
			return made
		end },
		os = { clock = function() return stage.Now end }, typeof = function(value)
			if type(value) ~= "userdata" then return type(value) end
			return if (value :: any).XVector then "CFrame" elseif (value :: any).Z then "Vector3" else "Vector2"
		end,
		game = { GetService = function(_, name) return services[name] or Any end },
		require = function(name)
			if type(name) ~= "string" then return Any end
			if modules[name] == nil then
				local path = `src/ReplicatedStorage/{name}.luau`
				modules[name] = Load(if fs.isFile(path) then path else `src/ReplicatedStorage/Client/{name}.luau`)
			end
			return modules[name]
		end,
	}
	stage.Module = environment.require
	stage.Camera = camera
	Load("src/StarterPlayerScripts/GunPoses.client.luau")
	stage.Module("CameraFeel")
	function stage.Step(dt: number)
		stage.Now += dt
		for _, body in stage.Bodies do fake.Rest(body) end
		pose(dt)
		for _, body in stage.Bodies do fake.Settle(body) end
	end
	function stage.Draw(dt: number)
		stage.Bound.GunTrail(dt)
		stage.Bound.GunViewmodel(dt)
	end
	return stage
end



function fake.Overlap(a: any, b: any): number
	local ax, bx = { a[1].XVector, a[1].YVector, a[1].ZVector }, { b[1].XVector, b[1].YVector, b[1].ZVector }
	local axes = { ax[1], ax[2], ax[3], bx[1], bx[2], bx[3] }
	for _, p in ax do for _, q in bx do
		local cross = p:Cross(q)
		if cross.Magnitude > 0.05 then table.insert(axes, cross.Unit) end
	end end
	local between, least = b[1].Position - a[1].Position, math.huge
	for _, axis in axes do
		local function Half(of, size) return (math.abs(of[1]:Dot(axis)) * size.X + math.abs(of[2]:Dot(axis)) * size.Y + math.abs(of[3]:Dot(axis)) * size.Z) / 2 end
		least = math.min(least, Half(ax, a[2]) + Half(bx, b[2]) - math.abs(between:Dot(axis)))
		if least <= 0 then return 0 end
	end
	return least
end

return fake
