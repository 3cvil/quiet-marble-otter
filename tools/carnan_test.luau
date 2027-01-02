


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, Vector2, CFrame = roblox.Vector3, roblox.Vector2, roblox.CFrame

local NAN = 0 / 0
local BROKEN = Vector3.new(NAN, NAN, NAN)
local DT = 1 / 60
local now = 1000


local kept = 1
local function Signal()
	local list = {}
	return {
		Connect = function(_, run)
			local link = { Run = run }
			function link.Disconnect() local at = table.find(list, link) if at then table.remove(list, at) end end
			table.insert(list, link)
			return link
		end,
		Fire = function(_, ...) for _, link in table.clone(list) do link.Run(...) end end,
	}
end

local Thing = {}
Thing.__index = function(self, key)
	if key == "Position" then return self.CFrame.Position end
	if key == "AssemblyRootPart" then return self end
	if key == "AssemblyCenterOfMass" then return self.CFrame.Position end
	if key == "AssemblyMass" then return if self.Anchored then math.huge else self.Weight end
	return Thing[key]
end
local function New(class: string, name: string?, parent: any?, props: any?): any
	local new = setmetatable({ Class = class, Name = name or class, Kids = {}, Has = {}, Changed = {} }, Thing)
	for key, value in props or {} do rawset(new, key, value) end
	if parent then
		rawset(new, "Parent", parent)
		table.insert(parent.Kids, new)
	end
	return new
end
function Thing.IsA(self, class) return self.Class == class or (class == "BasePart" and (self.Class == "Part" or self.Class == "VehicleSeat")) end
function Thing.GetChildren(self) return table.clone(self.Kids) end
function Thing.GetDescendants(self)
	local list = {}
	local function Add(of) for _, kid in of.Kids do table.insert(list, kid) Add(kid) end end
	Add(self)
	return list
end
function Thing.FindFirstChild(self, name, deep)
	for _, kid in if deep then self:GetDescendants() else self.Kids do if kid.Name == name then return kid end end
	return nil
end
Thing.WaitForChild = Thing.FindFirstChild
function Thing.FindFirstChildOfClass(self, class)
	for _, kid in self.Kids do if kid.Class == class then return kid end end
	return nil
end
function Thing.FindFirstAncestor(self, name)
	local at = rawget(self, "Parent")
	while at and at.Name ~= name do at = rawget(at, "Parent") end
	return at
end
function Thing.FindFirstAncestorOfClass() return nil end
function Thing.IsDescendantOf(self, of)
	local at = rawget(self, "Parent")
	while at and at ~= of do at = rawget(at, "Parent") end
	return at ~= nil
end
function Thing.GetAttribute(self, name) return self.Has[name] end
function Thing.SetAttribute(self, name, value) self.Has[name] = value end
function Thing.GetPropertyChangedSignal(self, name) self.Changed[name] = self.Changed[name] or Signal() return self.Changed[name] end
function Thing.GetAttributeChangedSignal(self, name) return self:GetPropertyChangedSignal("@" .. name) end
function Thing.Destroy(self)
	self = self.Real or self
	local parent = rawget(self, "Parent")
	if parent then table.remove(parent.Kids, table.find(parent.Kids, self)) end
	self.Parent = nil
end
function Thing.GetVelocityAtPosition(self) return self.AssemblyLinearVelocity end
function Thing.ApplyImpulseAtPosition(self, push) if not self.Anchored then self.AssemblyLinearVelocity += push / self.Weight end end

local function Part(name: string, parent, at, size, props: any?)
	local new = New("Part", name, parent, { CFrame = at, Size = size, Anchored = false, CanCollide = true, Transparency = 0, CollisionGroup = "Car", Weight = 100,
		AssemblyLinearVelocity = Vector3.zero, AssemblyAngularVelocity = Vector3.zero })
	for key, value in props or {} do rawset(new, key, value) end
	return new
end

local presim, postsim = Signal(), Signal()
local steps: { [string]: (number) -> () } = {}
local world = New("Workspace", "Workspace")
rawset(world, "Gravity", 196.2)
rawset(world, "CurrentCamera", { CFrame = CFrame.new(0, 10, 30), Focus = CFrame.identity })
function Thing.Raycast(_, from, way)
	return if way.Y < 0 and from.Y + way.Y <= 0 then { Instance = {}, Position = Vector3.new(from.X, 0, from.Z), Normal = Vector3.yAxis, Distance = from.Y, Material = { Name = "Asphalt" } } else nil
end
function Thing.Spherecast() return nil end
local spawned = New("Folder", "Spawned Cars", New("Folder", "CarDealership", New("Folder", "Other", New("Folder", "Organised", world))))
for name, value in { Organised = world.Kids[1] } do rawset(world, name, value) end
rawset(world.Kids[1], "Other", world.Kids[1].Kids[1])
rawset(world.Kids[1].Kids[1], "CarDealership", spawned.Parent)
rawset(spawned.Parent, "Spawned Cars", spawned)
New("Folder", "ATMs", world.Kids[1].Kids[1])
New("Folder", "WaterCraft", world)

local character = New("Model", "Driver", world)
local humanoid = New("Humanoid", "Humanoid", character)
local pointer, began, moved, ended = Signal(), Signal(), Signal(), Signal()
local me = New("Player", "Me", nil, { Character = character, CharacterAdded = Signal() })
local quiet = false
local modules = {}
local client = { WaitForChild = function(_, name) return { Name = name } end }
local held: { [string]: boolean } = {}
local services = {
	ReplicatedStorage = { WaitForChild = function(_, name) return if name == "Client" then client else { Name = name } end },
	Players = { LocalPlayer = me, GetPlayers = function() return { me } end },
	RunService = { PreSimulation = presim, PostSimulation = postsim, BindToRenderStep = function(_, name, _, run) steps[name] = run end, UnbindFromRenderStep = function(_, name) steps[name] = nil end },
	UserInputService = { PointerAction = pointer, InputBegan = began, InputChanged = moved, InputEnded = ended, PreferredInput = "KeyboardAndMouse", GetFocusedTextBox = function() return nil end },
}
local kinds = {}
local environment: any = {
	game = { GetService = function(_, name) return services[name] end }, workspace = world,
	Enum = setmetatable({}, { __index = function(_, kind)
		kinds[kind] = kinds[kind] or setmetatable({}, { __index = function(_, key) return { Name = key, Value = 0 } end })
		return kinds[kind]
	end }),
	Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame,
	Instance = { new = function(class)
		local new = New(class)
		rawset(new, "Real", new)
		return setmetatable({}, { __index = new, __newindex = function(_, key, value)
			if key == "Parent" and value then table.insert(value.Kids, new) end
			rawset(new, key, value)
		end })
	end },
	RaycastParams = { new = function() return { AddToFilter = function() end } end },
	os = { clock = function() return now end },
	task = { spawn = function(run, ...) run(...) end },
	PhysicalProperties = { new = function(density, friction) return { Density = density, Friction = friction } end },
	warn = function(...) if not quiet then error(table.concat({ ... }, " ")) end end,
	script = { Parent = client },
}
function environment.require(of)
	if of.Update or not of.Name then return of end
	if of.Name == "PlayerSettings" then return { Held = function(id) return held[id] == true end, Get = function() return kept end, Set = function(_, value) kept = value end } end
	if of.Class then return of.Module end
	modules[of.Name] = modules[of.Name] or luau.load(fs.readFile("src/ReplicatedStorage/Client/" .. of.Name .. ".luau"), { debugName = of.Name, environment = environment })()
	return modules[of.Name]
end
kinds.UserInputType = { Touch = "Touch" }
local function Load(path) return luau.load(fs.readFile(path), { debugName = path, environment = environment }) end

local failed = 0
local function Check(name: string, ok: boolean, seen: any?)
	if not ok then failed += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if ok or seen == nil then "" else "   got " .. tostring(seen)))
end
local function Fine(v): boolean return v.Magnitude < 1e4 end


local function Car()
	for _, old in spawned:GetChildren() do old:Destroy() end
	local car = New("Model", "Dubstepper", spawned)
	rawset(car, "DescendantAdded", Signal())
	local rig = New("Model", "Car Rig", car)
	local at = CFrame.new(0, 2, 0)
	local chassis = Part("Chassis", rig, at, Vector3.new(6, 0.5, 14), { Weight = 1200 })
	local inputs, engine = New("Folder", "Inputs", rig), New("Folder", "Engine", rig)
	inputs.Has = { throttleInput = 0, steeringInput = 0 }
	engine.Has = { forwardMaxSpeed = 50, _speed = 0 }
	local wheels = New("Folder", "Wheels", rig)
	local all = { chassis }
	for name, x in { WheelFR = Vector3.new(4, 0, -6), WheelFL = Vector3.new(-4, 0, -6), WheelRR = Vector3.new(4, 0, 6), WheelRL = Vector3.new(-4, 0, 6) } do
		table.insert(all, Part("Wheel", New("Model", name, wheels), at * CFrame.new(x), Vector3.one * 4, { CollisionGroup = "Car Wheel" }))
	end
	Part("Body", car, at * CFrame.new(0, 2, 1), Vector3.new(8, 4, 24))
	local seat = New("VehicleSeat", "DriverSeat", rig, { CFrame = at, Size = Vector3.one, Transparency = 1, CanCollide = false, AssemblyLinearVelocity = Vector3.zero, AssemblyAngularVelocity = Vector3.zero })
	return { Model = car, Chassis = chassis, Pieces = all, Seat = seat, Inputs = inputs, Engine = engine }
end
local function Anchor(car, on: boolean) for _, piece in car.Pieces do piece.Anchored = on end end
local function Sit(car) humanoid.SeatPart = car and car.Seat humanoid:GetPropertyChangedSignal("SeatPart"):Fire() end
local function Frame(car, physics: (() -> ())?)
	now += DT
	presim:Fire(DT)
	local chassis = car.Chassis
	if not chassis.Anchored then
		for _, kid in chassis.Kids do
			if kid.Class == "VectorForce" then chassis.AssemblyLinearVelocity += kid.Force / chassis.Weight * DT end
			if kid.Class == "Torque" then chassis.AssemblyAngularVelocity += kid.Torque / (chassis.Weight * 20) * DT end
		end
		if physics then physics() end
		for _, piece in car.Pieces do piece.CFrame += piece.AssemblyLinearVelocity * DT end
	end
	postsim:Fire(DT)
end


Load("src/StarterPlayerScripts/CarHandling.client.luau")()
for _, late in { 0, 1, 5, 40 } do
	local car = Car()
	Anchor(car, true)
	Sit(car)
	for _ = 1, late do Frame(car) end
	Anchor(car, false)
	for _ = 1, 90 do Frame(car) end
	Check(`into a parked car, let go {late} frames later`, Fine(car.Chassis.AssemblyLinearVelocity) and Fine(car.Chassis.Position), car.Chassis.AssemblyLinearVelocity)
	car.Chassis.AssemblyLinearVelocity = Vector3.new(6, 0, -20)
	for _ = 1, 30 do Frame(car) end
	Check("and its tyres hold", math.abs(car.Chassis.AssemblyLinearVelocity.X) < 2, car.Chassis.AssemblyLinearVelocity)
	Anchor(car, true)
	for _ = 1, 80 do Frame(car) end
	Anchor(car, false)
	for _ = 1, 20 do Frame(car) end
	Check("held while driving, and let go", Fine(car.Chassis.AssemblyLinearVelocity) and Fine(car.Chassis.Position), car.Chassis.AssemblyLinearVelocity)
	Sit(nil)
	Frame(car)
end


do
	local car = Car()
	local rig = car.Seat.Parent
	local suspension, steering = New("Folder", "Suspension", rig), New("Folder", "Steering", rig)
	local motors = {}
	for _, name in { "WheelFR", "WheelFL", "WheelRR", "WheelRL" } do
		motors[name] = New("HingeConstraint", name .. "Motor", car.Engine, { AngularVelocity = 0, MotorMaxTorque = 0 })
		New("SpringConstraint", name .. "Suspension", suspension, { FreeLength = 3.8, CurrentLength = 2.8, Stiffness = 6000 })
	end
	local rack = New("PrismaticConstraint", "SteeringRack", steering, { LowerLimit = -1.6, UpperLimit = 1.6, TargetPosition = 0 })
	local kits, resets = 0, 0
	local controller = { update = function() kits += 1 end, reset = function() resets += 1 end }
	local kitUpdate = controller.update
	New("ModuleScript", "Controller", New("Folder", "Scripts", rig), { Module = controller })
	local state = environment.require({ Name = "CarState" })
	local function Kit(frames: number)
		for _ = 1, frames do
			if humanoid.SeatPart == car.Seat then controller:update(DT) end
			Frame(car)
		end
	end
	Sit(car)
	car.Inputs.Has.throttleInput = 1
	car.Chassis.AssemblyLinearVelocity = Vector3.new(0, 0, -20)
	Kit(20)
	Check("the kit's own update waits", kits == 0, kits)
	Check("the wheels turn forwards, each its own way round", motors.WheelRR.AngularVelocity > 5 and motors.WheelRL.AngularVelocity < -5, motors.WheelRR.AngularVelocity)
	Check("the state is told", state.Car == car.Model and state.Speed > 10 and state.Gear >= 1 and state.Grounded and state.Wheels[1].Contact, state.Gear)
	car.Inputs.Has.steeringInput = 1
	Kit(20)
	Check("steering right moves the rack the kit's way", rack.TargetPosition < -0.1, rack.TargetPosition)
	local knocked = state.KnockAt
	Anchor(car, true)
	Kit(2)
	Check("held by the server: nothing to hear from it", state.Car == nil)
	Anchor(car, false)
	car.Chassis.AssemblyLinearVelocity, car.Inputs.Has.throttleInput = Vector3.zero, 0
	Kit(2)
	Check("let go: the wheels start from rest, and it's no crash", state.Car == car.Model and math.abs(motors.WheelRR.AngularVelocity) < 0.5 and state.KnockAt == knocked, motors.WheelRR.AngularVelocity)
	car.Inputs.Has.throttleInput = 1
	car.Chassis.AssemblyLinearVelocity = Vector3.new(0, 0, -20)
	car.Inputs.Has.handBrakeInput = true
	Kit(2)
	Check("the handbrake locks the back", motors.WheelRR.AngularVelocity == 0 and motors.WheelRR.MotorMaxTorque == 9000, motors.WheelRR.MotorMaxTorque)
	car.Model:SetAttribute("Wrecked", true)
	Kit(2)
	Check("wrecked: nothing drives it", motors.WheelRR.MotorMaxTorque == 0 and state.Car == nil, motors.WheelRR.MotorMaxTorque)
	car.Model:SetAttribute("Wrecked", nil)
	Kit(2)
	Sit(nil)
	Kit(2)
	Check("out: the push is gone, the kit has its update back and the state says so", controller.update == kitUpdate and state.Car == nil
		and car.Chassis:FindFirstChild("HandlingPush") == nil and car.Chassis:FindFirstChild("HandlingTurn") == nil)
	Sit(car)
	quiet = true
	Kit(2)
	car.Inputs.Has.throttleInput = {}
	local fine = pcall(controller.update, controller, DT)
	car.Inputs.Has.throttleInput = 1
	Kit(3)
	quiet = false
	Check("something breaks: the kit drives", fine and kits >= 3 and resets == 1, kits)
	Sit(nil)
	Frame(car)
	Sit(car)
	car.Inputs.Has.handBrakeInput = false
	car.Chassis.AssemblyLinearVelocity = Vector3.new(0, 0, -20)
	for _ = 1, 60 do Frame(car) end
	Check("a kit that never calls: it's driven all the same", motors.WheelRR.AngularVelocity > 5, motors.WheelRR.AngularVelocity)
	Sit(nil)
	Frame(car)
end


Load("src/StarterPlayerScripts/CarShield.client.luau")()
do
	local car = Car()
	Sit(car)
	car.Chassis.AssemblyLinearVelocity = Vector3.new(0, 0, -30)
	for _ = 1, 10 do Frame(car) end
	Frame(car, function() car.Chassis.AssemblyLinearVelocity = BROKEN car.Engine.Has._speed = NAN end)
	Check("broken in a step: taken back that frame", Fine(car.Chassis.AssemblyLinearVelocity) and Fine(car.Chassis.Position), car.Chassis.AssemblyLinearVelocity)
	Check("the wheels' speed too", car.Engine.Has._speed == 0, car.Engine.Has._speed)
	for _ = 1, 5 do Frame(car) end
	Check("drives on", car.Chassis.AssemblyLinearVelocity.Z < -20, car.Chassis.AssemblyLinearVelocity)
	car.Chassis.AssemblyLinearVelocity, car.Chassis.AssemblyAngularVelocity, car.Chassis.CFrame = BROKEN, BROKEN, CFrame.new(NAN, NAN, NAN)
	Frame(car)
	Check("broken between two frames: taken back", Fine(car.Chassis.AssemblyLinearVelocity) and Fine(car.Chassis.Position), car.Chassis.Position)
	for _ = 1, 5 do Frame(car) end
	Check("and it doesn't come back", Fine(car.Chassis.AssemblyLinearVelocity) and Fine(car.Chassis.Position), car.Chassis.Position)

	car.Inputs.Has.steeringInput = 1
	car.Chassis.AssemblyLinearVelocity = Vector3.new(0, 0, -30)
	for _ = 1, 10 do Frame(car) end
	car.Chassis.AssemblyAngularVelocity = BROKEN
	for _ = 1, 5 do Frame(car) end
	local broken = 0
	for _ = 1, 30 do Frame(car, function() if not Fine(car.Chassis.AssemblyAngularVelocity) then broken += 1 end end) end
	Check("broken in a bend: gone after", broken == 0, broken .. " of 30 frames")
	Sit(nil)
	Frame(car)
end


local Make = Load("src/ReplicatedStorage/Client/CarChaseCamera.luau")()
local hand = Vector2.new(0, 0)
local function Module(car)
	local categories = { InputCategory = { KeyboardAndMouse = "KeyboardAndMouse", Gamepad = "Gamepad", Touch = "Touch" }, lastInputCategoryChanged = Signal(), getLastInputCategory = function() return "KeyboardAndMouse" end }
	local function Hand() return { getInput = function() return hand end, enable = function() end, disable = function() end } end
	local client = { Parent = { Parent = car.Model:FindFirstChild("Car Rig") }, WaitForChild = function() return categories end }
	rawset(car.Model:FindFirstChild("Car Rig"), "Chassis", car.Chassis)
	return Make({ Parent = { Parent = client }, KeyboardAndMouse = Hand(), Gamepad = Hand(), Touch = Hand() })
end
do
	local camera = world.CurrentCamera
	local car = Car()
	local chase = Module(car)
	local close, wide = { height = 7, distance = 15 }, { height = 11, distance = 35 }
	local function Look(seconds: number) for _ = 1, seconds * 60 do now += DT steps.CarChaseCamera(DT) end return (camera.CFrame.Position - car.Chassis.Position) end
	local function Behind(seconds) return Look(seconds).Z end
	chase:setParameters(close)
	chase:enable()
	Check("sits at the set distance", math.abs(Behind(3) - 15) < 0.5, Behind(0))
	local good = camera.CFrame
	local was = car.Chassis.CFrame
	car.Chassis.CFrame, car.Chassis.AssemblyLinearVelocity = CFrame.new(NAN, NAN, NAN), BROKEN
	Look(1)
	Check("a broken car: the view stays where it was", (camera.CFrame.Position - good.Position).Magnitude < 0.01, camera.CFrame.Position)
	car.Chassis.CFrame, car.Chassis.AssemblyLinearVelocity = was, Vector3.zero
	Check("mended: it follows again", math.abs(Behind(3) - 15) < 0.5, Behind(0))
	chase:disable()
	camera.CFrame = CFrame.new(NAN, NAN, NAN)
	chase:enable()
	Check("got in with a broken view: mended", math.abs(Behind(3) - 15) < 0.5, Behind(0))

	pointer:Fire(-1, Vector2.new(0, 0), 0, false)
	Check("wheel back: further", math.abs(Behind(3) - 23.5) < 0.5, Behind(0))
	pointer:Fire(-1, Vector2.new(0, 0), 0, true)
	Check("over a menu: nothing", math.abs(Behind(3) - 23.5) < 0.5, Behind(0))
	me:SetAttribute("ToolbarHidden", true)
	pointer:Fire(-1, Vector2.new(0, 0), 0, false)
	Look(0.1)
	me:SetAttribute("ToolbarHidden", false)
	Check("zooming the big map: nothing, then or after", math.abs(Behind(3) - 23.5) < 0.5, Behind(0))
	for _ = 1, 40 do pointer:Fire(-1, Vector2.new(0, 0), 0, false) Look(0.05) end
	local far = Behind(3)
	Check("no further than the limit", far > 55 and far < 70, far)
	for _ = 1, 40 do pointer:Fire(1, Vector2.new(0, 0), 0, false) Look(0.05) end
	local near = Look(3)
	Check("never into the car", near.Z > 13 and near.Z < 15.6 and near.Y > 4, near)
	chase:disable()
	chase:setParameters(close)
	chase:enable()
	pointer:Fire(-1, Vector2.new(0, 0), 0, false)
	Look(3)
	chase:setParameters(wide)
	Check("the camera key: the next set distance, zoom dropped", math.abs(Behind(3) - 35) < 0.5, Behind(0))

	local a, b, pedal = { UserInputType = "Touch", Position = Vector3.new(100, 100, 0) }, { UserInputType = "Touch", Position = Vector3.new(200, 100, 0) }, { UserInputType = "Touch", Position = Vector3.new(700, 400, 0) }
	began:Fire(pedal, true)
	began:Fire(a, false)
	moved:Fire(a)
	Check("a thumb on the pedal and a finger: no zoom", math.abs(Behind(2) - 35) < 0.5, Behind(0))
	began:Fire(b, false)
	moved:Fire(b)
	b.Position = Vector3.new(300, 100, 0)
	moved:Fire(b)
	Check("two fingers apart: nearer", Behind(3) < 20, Behind(0))
	ended:Fire(b)

	local feel = environment.require({ Name = "CameraFeel" })
	local before = Look(2)
	feel.Posed = true
	pointer:Fire(-1, Vector2.new(0, 0), 0, false)
	hand = Vector2.new(0.2, 0.1)
	camera.CFrame = CFrame.identity
	Look(1)
	Check("the tuning menu has the camera: hands off", camera.CFrame == CFrame.identity, camera.CFrame)
	feel.Posed, hand = false, Vector2.new(0, 0)
	Check("and it comes back at once, just as it was", (Look(1 / 60) - before).Magnitude < 0.01, before)
	chase:disable()


	local state = environment.require({ Name = "CarState" })
	chase:setParameters(close)
	chase:enable()
	state.Car, state.Top, state.Grounded = car.Model, 60, true
	car.Chassis.AssemblyLinearVelocity = Vector3.new(0, 0, -60)
	Look(4)
	Check("flat out: the view is wider", feel.Drive > 3 and feel.Drive < 9, feel.Drive)
	held.LookBack = true
	Look(0.05)
	Check("looks back at once", camera.CFrame.LookVector.Z > 0.7, camera.CFrame.LookVector)
	held.LookBack = false
	Look(0.05)
	Check("and forward again", camera.CFrame.LookVector.Z < -0.7, camera.CFrame.LookVector)
	car.Chassis.AssemblyAngularVelocity = Vector3.new(0, -1.5, 0)
	Look(2)
	local right = camera.CFrame.RightVector
	Check("into a right bend: looks right, leans under 2 degrees", camera.CFrame.LookVector.X > 0.05 and right.Y < 0 and math.deg(math.asin(-right.Y)) < 2, math.deg(math.asin(-right.Y)))
	feel.Share = 0
	Look(4)
	Check("Camera shake off: none of it", feel.Drive == 0 and math.abs(camera.CFrame.LookVector.X) < 0.01 and math.abs(camera.CFrame.RightVector.Y) < 0.002, feel.Drive)
	feel.Share = 1
	Look(4)
	chase:disable()
	Check("got out: the view is as it was", feel.Drive == 0, feel.Drive)
	state.Car = nil
	Check("got out: it lets go", steps.CarChaseCamera == nil)
end

if failed > 0 then error(failed .. " failed") end
print("all passed")
