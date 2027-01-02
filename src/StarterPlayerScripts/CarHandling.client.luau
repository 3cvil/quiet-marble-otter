





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local CarCharacter = require(Client:WaitForChild("CarCharacter"))
local CarDrive = require(Client:WaitForChild("CarDrive"))
local CarState = require(Client:WaitForChild("CarState"))
local CarSteer = require(Client:WaitForChild("CarSteer"))
local CarTyre = require(Client:WaitForChild("CarTyre"))
local CarWear = require(Client:WaitForChild("CarWear"))

local LocalPlayer = Players.LocalPlayer

local MPH = 5280 / 3600
local ROAD = 0.95
local OURS = 100
local LEAN_FROM, LEAN_TO = 5, 9
local HARD_FROM, HARD_TO = 70, 140
local FALLING = 0.3
local KNOCK = 9
local KNOCK_ONE = 0.15
local SHAKEN_BY, SHAKEN_FOR = 35, 0.5

local STEP_LOW, STEP_HIGH = 0.2, 1.7
local STEP_LIFT = 24
local KERB_FOR = 0.45
local KERB_COSTS, KERB_MOST = 0.06, 0.35
local KERB_BACK = 130

local flat = Vector3.new(1, 0, 1)
local NAMES = { "WheelFR", "WheelFL", "WheelRR", "WheelRL" }
local SHOWN = { 2, 1, 4, 3 }

local stopDriving: (() -> ())? = nil

local function Drive(seat: BasePart, rig: Instance, car: Model)
	local chassis = rig:WaitForChild("Chassis", 5) :: BasePart?
	local inputs = rig:WaitForChild("Inputs", 5)
	local wheelFolder = rig:WaitForChild("Wheels", 5)
	if not (chassis and inputs and wheelFolder) then return end
	local bike = car:GetAttribute("Bike") ~= nil
	local hops = bike and not car:GetAttribute("Upright")
	local wheels = {}
	local engine, suspension = rig:FindFirstChild("Engine"), rig:FindFirstChild("Suspension")
	local motors, springs = {}, {}
	for _, name in NAMES do
		local holder = wheelFolder:FindFirstChild(name)
		local wheel = holder and holder:FindFirstChild("Wheel")
		if not (wheel and wheel:IsA("BasePart")) then return end
		table.insert(wheels, wheel)
		motors[#wheels] = engine and engine:FindFirstChild(name .. "Motor")
		springs[#wheels] = suspension and suspension:FindFirstChild(name .. "Suspension")
	end
	local rackFolder = rig:FindFirstChild("Steering")
	local rack = rackFolder and rackFolder:FindFirstChild("SteeringRack")

	if stopDriving then stopDriving() end
	local middle = Instance.new("Attachment")
	middle.Name = "Handling"
	middle.Parent = chassis
	local low = Instance.new("Attachment")
	low.Name = "HandlingLow"
	low.Parent = chassis
	local push = Instance.new("VectorForce")
	push.Name = "HandlingPush"
	push.Attachment0 = low
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.Force = Vector3.zero
	push.Parent = chassis
	local turn = Instance.new("Torque")
	turn.Name = "HandlingTurn"
	turn.Attachment0 = middle
	turn.RelativeTo = Enum.ActuatorRelativeTo.World
	turn.Torque = Vector3.zero
	turn.Parent = chassis

	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.RespectCanCollide = true
	rays.CollisionGroup = wheels[1].CollisionGroup

	local mass, inertia, weighedAt = 1, 1, 0
	local state = CarDrive.New(CarCharacter.For(car))
	local read: CarDrive.Read = { Forward = 0, Side = 0, Yaw = 0, Throttle = 0, Steer = 0, Handbrake = false, Top = 60, Reverse = 44, Pull = 15, Brakes = 1,
		Grip = 1, Sliding = 0.8, Loose = 0.55, Ground = 1, Shaken = 0, Climb = 0, Base = 12, Back = 6, Half = 3.5, Slides = { 0, 0 } }
	local steer, airFor = 0, 0
	local kerbAt, kerbPace = -math.huge, 0
	local ground, centre = Vector3.zero, Vector3.zero
	local lastVelocity: Vector3? = nil
	local gripNow = { 0, 0, 0, 0 }
	local wear, feel = CarWear.New(), CarWear.NewFeel()
	local heavier = { 1, 1, 1, 1 }


	local function Weigh()
		local seen = {}
		mass, inertia = 0, 0
		for _, part in { chassis, table.unpack(wheels) } do
			local root = part.AssemblyRootPart
			if root and not seen[root] then
				seen[root] = true
				mass += root.AssemblyMass
				local away = ((root.AssemblyCenterOfMass - chassis.Position) * flat).Magnitude
				inertia += root.AssemblyMass * away * away
			end
		end
		inertia += chassis.AssemblyMass * (chassis.Size.X ^ 2 + chassis.Size.Z ^ 2) / 12

		centre = Vector3.zero
		for root in seen do centre += chassis.CFrame:PointToObjectSpace(root.AssemblyCenterOfMass) * (root.AssemblyMass / mass) end
		local places = table.create(4)
		for i, wheel in wheels do places[i] = chassis.CFrame:PointToObjectSpace(wheel.Position) end
		local front, back = (places[1].Z + places[2].Z) / 2, (places[3].Z + places[4].Z) / 2
		read.Base, read.Back, read.Half = back - front, back - centre.Z, (places[3].X - places[4].X) / 2
		ground = Vector3.new(0, (places[1].Y + places[3].Y) / 2 - wheels[1].Size.Y / 2, centre.Z)
		centre = Vector3.new(0, centre.Y, centre.Z)
		rays.FilterDescendantsInstances = { car, workspace:FindFirstChild("Temp") }
		for _, player in Players:GetPlayers() do
			if player.Character then rays:AddToFilter(player.Character) end
		end
	end


	local function StepAhead(wheel: BasePart, way: Vector3, speed: number): (number?, number?)
		local radius = wheel.Size.Y / 2
		local foot = wheel.Position - Vector3.yAxis * radius
		local reach = radius + math.max(1, speed * 0.1)
		local hit = workspace:Raycast(foot + Vector3.yAxis * STEP_LOW, way * reach, rays)
		if not hit or hit.Normal.Y > 0.35 or hit.Normal:Dot(way) > -0.4 then return nil end
		local up = Vector3.yAxis * (STEP_HIGH + 0.3)
		if workspace:Raycast(foot + up, way * (hit.Distance + 1), rays) then return nil end
		local top = workspace:Raycast(foot + way * (hit.Distance + 0.3) + up, -up, rays)
		if not top then return nil end
		return top.Position.Y - foot.Y, math.max(hit.Distance - radius, 0)
	end


	local function Listen()
		local function Of(folder: Instance?, name: string, otherwise: number): number
			local value = folder and folder:GetAttribute(name)
			return if type(value) == "number" and value == value then value else otherwise
		end
		read.Top, read.Reverse = math.max(Of(engine, "forwardMaxSpeed", 40), 5) * MPH, math.max(Of(engine, "reverseMaxSpeed", 30), 5) * MPH
		read.Pull = Of(engine, "acceleration", 11) * MPH
		local brakes = Of(engine, "braking", 105)
		read.Brakes = brakes / math.max(Of(engine, "stock_braking", brakes), 1)
		read.Grip, read.Sliding, read.Loose = Of(wheelFolder, "staticFriction", 1), Of(wheelFolder, "kineticFriction", 0.8), Of(wheelFolder, "driftGrip", 0.55)
		CarWear.Of(car, wear)
		state.Box.Late = CarWear.Late(wear.Engine)
		for i, wheel in wheels do
			local whole = (wheel.Parent :: Instance):GetAttribute("WholeSize")
			local times = if typeof(whole) == "Vector3" then math.clamp((whole.Y / wheel.Size.Y) ^ 3, 1, 5) else 1
			if times ~= heavier[i] then heavier[i], gripNow[i] = times, 0 end
		end
	end


	local function Turn(ground: number)
		local torque, brake = (engine and engine:GetAttribute("minSpeedTorque")) or 25000, (engine and engine:GetAttribute("handBrakeTorque")) or 9000
		local density, bounce = wheelFolder:GetAttribute("density") or 1, wheelFolder:GetAttribute("elasticity") or 0
		for i, motor in motors do
			local front, right = i <= 2, i % 2 == 1
			local drive, speed = if front then state.FrontDrive else state.RearDrive, if front then state.FrontSpeed else state.RearSpeed
			local radius = wheels[i].Size.Y / 2
			local spin = (speed + (if right then -state.Differ else state.Differ)) / radius
			motor.AngularVelocity = if drive == "Lock" then 0 elseif right then spin else -spin
			motor.MotorMaxTorque = if drive == "Free" then 0 elseif drive == "Lock" then brake else torque
			local grip = (if front then state.FrontGrip else state.RearGrip) * ROAD * ground
			if math.abs(grip - gripNow[i]) > 0.03 then
				gripNow[i] = grip
				wheels[i].CustomPhysicalProperties = PhysicalProperties.new(density * heavier[i], math.clamp(grip, 0.05, 2), bounce, OURS, 1)
			end
		end
		if rack then

			local across = chassis.Size.Z / 7 * math.sin(state.Lock)
			rack.TargetPosition = math.clamp(-across, rack.LowerLimit, rack.UpperLimit)
		end
		if engine then engine:SetAttribute("_speed", (state.Engine + state.Spin) / MPH) end
	end


	local function Look(cf: CFrame, material: Enum.Material, grounded: boolean)
		local up, slides = cf.UpVector, read.Slides
		slides[1], slides[2] = 0, 0
		local lengths = 0
		for i, wheel in wheels do
			local shown = CarState.Wheels[SHOWN[i]]
			local lock = if i <= 2 then state.Lock else 0
			local look, right = cf.LookVector, cf.RightVector
			if lock ~= 0 then look, right = look * math.cos(lock) + right * math.sin(lock), right * math.cos(lock) - look * math.sin(lock) end
			local radius, moving = wheel.Size.Y / 2, wheel.AssemblyLinearVelocity
			shown.Side = moving:Dot(right)
			shown.Spin = -wheel.AssemblyAngularVelocity:Dot(right) * radius - moving:Dot(look)
			shown.At = wheel.Position - up * radius
			local spring = springs[i]
			local squash = if spring then spring.FreeLength - spring.CurrentLength else 1
			shown.Contact = grounded and squash > 0.05
			shown.Load = if spring then math.clamp(squash * spring.Stiffness * 4 / (mass * workspace.Gravity * 0.75), 0, 3) else 1
			shown.Ground = if shown.Contact then material else Enum.Material.Air
			local sliding = math.sqrt(shown.Side ^ 2 + shown.Spin ^ 2)
			shown.Slip = if shown.Contact then math.clamp(math.max(math.min(state.Used, 1) * 0.5, 0.5 * sliding / 4), 0, 1) else 0
			local axle = if i <= 2 then 1 else 2
			slides[axle] = math.max(slides[axle], math.abs(shown.Spin))
			lengths += if spring then spring.CurrentLength * (if i % 2 == 1 then 1 else -1) else 0
		end
		if springs[1] and springs[3] and springs[2] and springs[4] then
			CarState.Roll = math.deg(math.atan2(-lengths / 2, read.Half * 2))
			CarState.Pitch = math.deg(math.atan2((springs[3].CurrentLength + springs[4].CurrentLength - springs[1].CurrentLength - springs[2].CurrentLength) / 2
				- (springs[3].FreeLength - springs[1].FreeLength), read.Base))
		end
	end

	local function Tell(now: number, velocity: Vector3, grounded: boolean, dt: number)
		local box = state.Box
		CarState.Car, CarState.Top = car, read.Top
		CarState.Speed, CarState.Steer, CarState.Handbrake = read.Forward, read.Steer, read.Handbrake
		local pedal = read.Throttle * (if read.Forward < -1.5 then -1 else 1)
		CarState.Throttle = if state.Braking then 0 else math.abs(read.Throttle)
		CarState.Brake = if state.Braking then math.abs(math.min(pedal, 0)) else 0
		CarState.Revs, CarState.Load, CarState.Gear, CarState.ShiftedAt = box.Revs, box.Load, box.Gear, box.ShiftedAt
		CarState.Missing, CarState.Shaking = feel.Miss > 0, if grounded then feel.Shaking else 0
		CarState.Drifting, CarState.Grounded = state.Drifting or state.Flick ~= 0, grounded
		if rig:GetAttribute("_drifting") ~= CarState.Drifting then rig:SetAttribute("_drifting", CarState.Drifting) end
		local was = lastVelocity
		lastVelocity = velocity
		if was and now - weighedAt < 5 then
			local change = velocity - was
			local hit = (change * flat).Magnitude
			if hit > KNOCK + 250 * dt and (now - CarState.KnockAt > KNOCK_ONE or hit > CarState.Knock) then
				CarState.Knock, CarState.KnockWay, CarState.KnockAt = hit, change.Unit, now
			end
		end
	end

	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local connection: RBXScriptConnection?
	local links: { RBXScriptConnection } = {}
	local letGo: (() -> ())? = nil
	local stopped = false
	local function Stop()
		if stopped then return end
		stopped = true
		stopDriving = nil
		if connection then connection:Disconnect() end
		for _, link in links do link:Disconnect() end
		if letGo then letGo() end
		push:Destroy()
		turn:Destroy()
		middle:Destroy()
		low:Destroy()
		if CarState.Car == car then CarState.Car = nil end
	end


	local function Left(): boolean
		return not humanoid or humanoid.SeatPart ~= seat or not humanoid:IsDescendantOf(workspace) or not chassis:IsDescendantOf(workspace)
	end

	local function Step(dt: number)
		if car:GetAttribute("Wrecked") then
			push.Force, turn.Torque = Vector3.zero, Vector3.zero
			for _, motor in motors do motor.MotorMaxTorque = 0 end
			if CarState.Car == car then CarState.Car = nil end
			return
		end
		local now = os.clock()


		if chassis.AssemblyMass == math.huge then
			mass = math.huge
		elseif now - weighedAt > 1 or mass == math.huge then
			weighedAt = now
			Weigh()
			Listen()
		end
		if mass == math.huge then
			push.Force, turn.Torque = Vector3.zero, Vector3.zero
			state.Engine, state.Spin, state.Drifting, lastVelocity = 0, 0, false, nil
			if CarState.Car == car then CarState.Car = nil end
			return
		end
		local cf, velocity = chassis.CFrame, chassis.AssemblyLinearVelocity
		local look, right = cf.LookVector, cf.RightVector
		local forward, side = velocity:Dot(look), velocity:Dot(right)
		local throttle = inputs:GetAttribute("throttleInput") or 0
		local wanted = math.clamp(inputs:GetAttribute("steeringInput") or 0, -1, 1)
		local road = if cf.UpVector.Y > 0.5 then workspace:Raycast(cf.Position, -cf.UpVector * (wheels[1].Size.Y + 2.5), rays) else nil
		local yaw = -chassis.AssemblyAngularVelocity.Y
		local real = forward == forward and side == side and yaw == yaw
		if not bike and real then
			local keys = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
			steer = CarSteer.Step(steer, wanted, keys, forward / read.Top, dt, state.Drifting or read.Handbrake)
			read.Forward, read.Side, read.Yaw, read.Climb = forward, side, yaw, look.Y
			read.Throttle, read.Steer, read.Handbrake = math.clamp(throttle, -1, 1), steer, inputs:GetAttribute("handBrakeInput") == true
			read.Reach = CarSteer.Reach(forward / read.Top)
			CarWear.Step(feel, wear, forward, if state.Braking then 0 else math.abs(read.Throttle), if state.Braking then math.abs(read.Throttle) elseif read.Handbrake then 1 else 0, wheels[1].Size.Y / 2, dt, math.random)
			read.Steer *= if steer > 0 then feel.Right else feel.Left
			read.Bias, read.Front, read.Rear, read.Drag, read.Miss = feel.Bias, feel.Front, feel.Rear, feel.Drag, feel.Miss > 0
			if road then read.Ground += (CarTyre.Ground(road.Material, if road.Material == Enum.Material.Snow then road.Instance:GetAttribute("DryMaterial") else nil) - read.Ground) * (1 - math.exp(-8 * dt)) end
			read.Shaken = math.clamp(CarState.Knock / SHAKEN_BY, 0, 1) * math.clamp(1 - (now - CarState.KnockAt) / SHAKEN_FOR, 0, 1)
			Look(cf, if road then road.Material else Enum.Material.Air, road ~= nil)
		end
		if not road or not real then
			push.Force, turn.Torque = Vector3.zero, Vector3.zero
			if bike or not real then return end
			airFor += dt
			CarDrive.Air(state, read, airFor > FALLING, now, dt)
			Turn(1)
			Tell(now, velocity, false, dt)
			return
		end
		airFor = 0


		local way = (if math.abs(forward) > 4 then look * math.sign(forward) else look * math.sign(throttle)) * flat
		if way.Magnitude > 0.5 then
			way = way.Unit
			for axle = 1, 3, 2 do
				local pair = { wheels[axle], wheels[axle + 1] }
				local high, far = 0, 0
				for _, wheel in pair do
					local h, d = StepAhead(wheel, way, math.abs(forward))
					if h and d and h > high then high, far = h, d end
				end
				if high > STEP_LOW and hops then

					local hop = math.sqrt(2 * workspace.Gravity * (high + 0.25))
					local moving = math.max(math.abs(forward), 8)
					if far / moving <= hop / workspace.Gravity + dt then
						local up = math.max(hop - velocity.Y, 0)
						local on = way * math.max(8 - math.abs(forward), 0)
						local moved = {}
						for _, part in { chassis, table.unpack(wheels) } do
							local root = part.AssemblyRootPart
							if root and not moved[root] then
								moved[root] = true
								root.AssemblyLinearVelocity += Vector3.yAxis * up + on
							end
						end
						break
					end
				elseif high > STEP_LOW then
					local place = (pair[1].Position + pair[2].Position) / 2
					local pace = math.max(math.abs(forward), 8)
					local lift = math.min((high + 0.25) / math.max(far / pace, 0.05), STEP_LIFT)
					local body = 0.4 * math.clamp(1 - pace / 90, 0.1, 1)
					local rising = chassis:GetVelocityAtPosition(place).Y
					if rising < lift then
						for _, wheel in pair do
							wheel.AssemblyLinearVelocity += Vector3.yAxis * math.max(lift - wheel.AssemblyLinearVelocity.Y, 0)
						end
						chassis:ApplyImpulseAtPosition(Vector3.yAxis * (lift - rising) * chassis.AssemblyMass * body, place)
					end
					if now - kerbAt > KERB_FOR then kerbPace = math.abs(forward) end
					kerbAt = now
				end
			end
		end
		if bike then return end


		local lost = kerbPace - math.abs(forward)
		if now - kerbAt < KERB_FOR and lost > kerbPace * KERB_COSTS and lost < kerbPace * KERB_MOST and throttle * forward >= 0 and not read.Handbrake then
			chassis.AssemblyLinearVelocity += look * math.sign(forward) * math.min(lost - kerbPace * KERB_COSTS, KERB_BACK * dt)
		end

		CarDrive.Step(state, read, now, dt)
		local along, across = look * flat, right * flat
		push.Force = (across * state.PushSide + along * state.PushAlong) * mass
		local hard = math.sqrt(state.PushSide ^ 2 + state.PushAlong ^ 2)
		low.Position = ground:Lerp(centre, math.clamp(math.max((math.abs(CarState.Roll) - LEAN_FROM) / (LEAN_TO - LEAN_FROM), (hard - HARD_FROM) / (HARD_TO - HARD_FROM)), 0, 1))
		turn.Torque = Vector3.yAxis * -(state.Twist + feel.Shake) * inertia
		Turn(read.Ground)
		Tell(now, velocity, true, dt)
	end


	for _, name in { "Flats", "EngineHurt", "SteerBent" } do
		table.insert(links, car:GetAttributeChangedSignal(name):Connect(Listen))
	end



	stopDriving = Stop
	local scripts = rig:FindFirstChild("Scripts")
	local module = scripts and scripts:FindFirstChild("Controller")
	local controller: any = if not bike and module and module:IsA("ModuleScript") then require(module) else nil
	local steppedAt = -math.huge
	if controller then
		local kits = controller.update
		letGo = function() controller.update = kits end
		function controller.update(_, dt: number)
			if Left() then return Stop() end
			if not (dt > 0) then return end
			steppedAt = os.clock()
			local ok, problem = pcall(Step, dt)
			if ok then return end
			warn("CarHandling: " .. tostring(problem))
			Stop()
			controller:reset()
			if engine then engine:SetAttribute("_speed", chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector) / MPH) end
		end
	end

	connection = RunService.PreSimulation:Connect(function(dt)
		if Left() then return Stop() end
		if dt > 0 and os.clock() - steppedAt > 0.5 then Step(dt) end
	end)
end

local function Watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 20)
	if not (humanoid and humanoid:IsA("Humanoid")) then return end
	local function Sat()
		local seat = humanoid.SeatPart
		if not (seat and seat.Name == "DriverSeat") then return end
		local rig = seat:FindFirstAncestor("Car Rig")
		local car = rig and rig.Parent
		if not (car and car:IsA("Model")) or car:GetAttribute("Bicycle") then return end
		Drive(seat, rig :: Instance, car)
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Sat)
	Sat()
end
LocalPlayer.CharacterAdded:Connect(Watch)
if LocalPlayer.Character then Watch(LocalPlayer.Character) end
