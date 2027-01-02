







local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local CameraFeel = require(Client:WaitForChild("CameraFeel"))
local CarCharacter = require(Client:WaitForChild("CarCharacter"))
local CarState = require(Client:WaitForChild("CarState"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local BIND = "CarChaseCamera"
local HANDS_OFF = 3
local MAX_PITCH = math.rad(80)
local TURN_RATE, TURN_MOST = 5, math.rad(150)
local SLIDE_FROM, SLIDE_SHARE, SLIDE_MOST = 15, 0.6, math.rad(18)
local SLOPE_RATE, SLOPE_MOST = 2.5, math.rad(15)
local REVERSE_SPEED, REVERSE_AFTER = -8, 1.2
local LOOK_SECONDS, LOOK_MOST, LOOK_RATE, LOOK_HEIGHT = 3, 60, 3, 0.5
local TRAIL_SECONDS, TRAIL_MOST = 1 / 15, 5
local FOLLOW_RATE, HAND_RATE, HEIGHT_RATE = 10, 18, 16

local KNOCK, KNOCKED_FOR, KNOCKED_RATE = 25, 1.5, 0.8

local LENS_FROM, LENS_RATE = 0.35, 2.5
local SURGE, SURGE_MOST, SURGE_RATE = 0.066, 1.3, 3
local INTO, INTO_MOST, INTO_RATE = 0.09, math.rad(7), 3
local TILT, TILT_MOST, TILT_RATE = math.rad(0.02), math.rad(1.5), 4
local JOLT, JOLT_MOST, JOLT_FOR = 0.018, 0.7, 0.25
local TREMBLE, TREMBLE_FAST = 0.16, 11
local CAR_HEIGHT_RATE = 10
local BODY = 0.6
local BACK_OUT = 4
local ZOOM_CURVE, ZOOM_TOUCH = 0.5, 0.04
local CLEAR, NEAREST = 2, 6
local ZOOM_KEPT = 0.8
local REACH = 50
local RISES = 0.2
local LOWEST = 1
local OVER, OVER_RATE = 6.5, 5
local SANE = 1e5

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true

local listedAt = -math.huge


local function Room(centre: Vector3, at: Vector3): number
	if os.clock() - listedAt > 0.5 then
		listedAt = os.clock()
		local out = { workspace.Organised.Other.CarDealership["Spawned Cars"] :: Instance }
		for _, player in Players:GetPlayers() do
			if player.Character then table.insert(out, player.Character) end
		end
		rays.FilterDescendantsInstances = out
	end
	local way = at - centre
	local hit = workspace:Spherecast(centre, BODY, way, rays)
	return if hit then math.clamp(hit.Distance / way.Magnitude, 0.12, 1) else 1
end

local function Wrap(angle: number): number return math.atan2(math.sin(angle), math.cos(angle)) end
local function Share(rate: number, dt: number): number return 1 - math.exp(-rate * dt) end

return function(module: ModuleScript)
	local client = module.Parent.Parent
	local chassis = client.Parent.Parent.Chassis :: BasePart
	local inputs = chassis.Parent:FindFirstChild("Inputs")
	local InputCategorizer = require(client:WaitForChild("InputCategorizer"))
	local Category = InputCategorizer.InputCategory
	local hands = {
		[Category.KeyboardAndMouse] = require(module.KeyboardAndMouse),
		[Category.Gamepad] = require(module.Gamepad),
		[Category.Touch] = require(module.Touch),
	}
	local category = InputCategorizer.getLastInputCategory()
	local parameters = { height = 7, distance = 15 }
	local enabled, changed = false, nil

	local yaw, pitch, heading = 0, 0, 0
	local ahead, trail, height = 0, 0, 0
	local reversing, backFor = false, 0
	local manual, handsAt = false, 0
	local relative = CFrame.identity
	local lastVelocity, knockedAt = Vector3.zero, 0
	local room = 1
	local over = 0
	local paced, surge, into, tilt, behind = 0, 0, 0, 0, false
	local car = chassis.Parent.Parent
	local character = CarCharacter.For(car)
	local fresh = true
	local zoomed, zoomKnown, zoomedAt = 1, nil :: number?, math.huge
	local given = false
	local zoom, zoomBy = 0, 0
	local back: number? = nil
	local links: { RBXScriptConnection } = {}
	local fingers: { [InputObject]: boolean } = {}
	local pinch: number? = nil

	local function SetCategory(new)
		category = new
		for name, hand in hands do
			if name == new then hand:enable() else hand:disable() end
		end
	end


	local function Apart(): number?
		local first = next(fingers)
		local second = if first then next(fingers, first) else nil
		if not first or not second or next(fingers, second) then return nil end
		return (first.Position - second.Position).Magnitude
	end
	local function Listen()
		table.insert(links, UserInputService.PointerAction:Connect(function(wheel, _, spread, processed)
			if not processed then zoomBy -= wheel + spread end
		end))
		table.insert(links, UserInputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.Touch and not processed then fingers[input], pinch = true, nil end
		end))
		table.insert(links, UserInputService.InputChanged:Connect(function(input)
			if not fingers[input] then return end
			local apart = Apart()
			if apart and pinch then zoomBy -= (apart - pinch) * ZOOM_TOUCH end
			pinch = apart
		end))
		table.insert(links, UserInputService.InputEnded:Connect(function(input)
			if fingers[input] then fingers[input], pinch = nil, nil end
		end))
	end

	local function Back(): number
		local far = 0
		for _, part in ((chassis.Parent :: Instance).Parent :: Instance):GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local at, half = chassis.CFrame:ToObjectSpace(part.CFrame), part.Size / 2
				far = math.max(far, at.Z + math.abs(at.XVector.Z) * half.X + math.abs(at.YVector.Z) * half.Y + math.abs(at.ZVector.Z) * half.Z)
			end
		end
		return far
	end
	local function Zoom()
		local by = zoomBy
		zoomBy = 0
		local kept = PlayerSettings.Get("CarCamera")
		if kept ~= zoomKnown then zoomed, zoomKnown, zoomedAt = kept, kept, math.huge end
		back = back or Back()
		local near = math.min(math.max(back + CLEAR, NEAREST), parameters.distance)
		if by ~= 0 and not Players.LocalPlayer:GetAttribute("ToolbarHidden") then
			local now = parameters.distance + zoom
			local new = if by > 0 then now + by * (1 + now * ZOOM_CURVE) else (now + by) / (1 - by * ZOOM_CURVE)
			zoomed, zoomedAt = math.clamp(new, near, near + REACH) / parameters.distance, os.clock()
		elseif os.clock() - zoomedAt > ZOOM_KEPT then
			zoomedAt = math.huge
			PlayerSettings.Set("CarCamera", zoomed)
			zoomKnown = PlayerSettings.Get("CarCamera")
		end
		zoom = math.clamp(parameters.distance * zoomed, near, near + REACH) - parameters.distance
	end

	local function Start()
		local look = chassis.CFrame.LookVector
		heading = math.atan2(-look.X, -look.Z)
		yaw, pitch, height = heading, 0, chassis.Position.Y
		ahead, trail, over, backFor, reversing, manual = 0, 0, 0, 0, false, false
		paced, surge, into, tilt, behind = chassis.AssemblyLinearVelocity:Dot(look), 0, 0, 0, false
		lastVelocity, knockedAt, room = chassis.AssemblyLinearVelocity, 0, 1
		local view = workspace.CurrentCamera.CFrame
		relative = if view.Position.Magnitude < SANE then CFrame.new(-chassis.Position) * view else CFrame.new(0, parameters.height, 0)
	end

	local function Update(dt: number)
		if not chassis.Parent then return end
		CameraFeel.Chased = true
		if not (chassis.Position.Magnitude < SANE and chassis.AssemblyLinearVelocity.Magnitude < SANE) then
			fresh = true
			return
		end
		if fresh then
			fresh = false
			Start()
		end
		if CameraFeel.Posed then
			zoomBy = 0
			if hands[category] then hands[category]:getInput(dt) end
			return
		end
		Zoom()
		local look, velocity = chassis.CFrame.LookVector, chassis.AssemblyLinearVelocity
		local speed = velocity:Dot(look)
		if Vector2.new(look.X, look.Z).Magnitude > 0.3 then heading = math.atan2(-look.X, -look.Z) end

		local change = velocity - lastVelocity
		if change.Magnitude > KNOCK then knockedAt = os.clock() end
		lastVelocity = velocity
		local knocked = os.clock() - knockedAt < KNOCKED_FOR
		local mine = CarState.Car == car
		local feel = if mine then CameraFeel.Share else 0
		do
			local turning = -chassis.AssemblyAngularVelocity.Y
			local calm = feel == 0 or knocked or manual or not CarState.Grounded
			paced += (speed - paced) * Share(SURGE_RATE, dt)
			if calm then paced = speed end
			surge += (math.clamp((speed - paced) * SURGE, -SURGE_MOST, SURGE_MOST) * feel - surge) * Share(SURGE_RATE * 2, dt)
			local bend = if calm or speed < 10 then 0 else math.clamp(turning * INTO, -INTO_MOST, INTO_MOST)
			into += (bend * feel - into) * Share(INTO_RATE, dt)
			local lean = if calm or speed < 10 then 0 else math.clamp(turning * speed * TILT, -TILT_MOST, TILT_MOST)
			tilt += (lean * feel - tilt) * Share(TILT_RATE, dt)
			local top = CarState.Top
			local wide = if mine and top > 0 then math.clamp((speed / top - LENS_FROM) / (1 - LENS_FROM), 0, 1) else 0
			CameraFeel.Drive += (character.Lens * wide * wide * (3 - 2 * wide) * feel - CameraFeel.Drive) * Share(LENS_RATE, dt)
			if math.abs(CameraFeel.Drive) < 0.01 then CameraFeel.Drive = 0 end
		end

		local throttle = inputs and inputs:GetAttribute("throttleInput") or 0
		backFor = if speed < REVERSE_SPEED and throttle < 0 and not knocked then backFor + dt else 0
		if backFor > REVERSE_AFTER then reversing = true elseif speed > 3 then reversing = false end

		local hand = if hands[category] then hands[category]:getInput(dt) else Vector2.zero
		if pinch then hand = Vector2.zero end
		if hand.Magnitude ~= 0 then
			manual, handsAt = true, os.clock()
			pitch = math.clamp(pitch - hand.Y, -MAX_PITCH, MAX_PITCH)
			yaw -= hand.X
		elseif manual and os.clock() - handsAt > HANDS_OFF then
			manual = false
		end

		if not manual then
			local wanted = heading + (if reversing then math.pi else 0)
			local flat = Vector2.new(velocity.X, velocity.Z)
			if speed > 0 and not knocked and flat.Magnitude > SLIDE_FROM then
				wanted += math.clamp(Wrap(math.atan2(-velocity.X, -velocity.Z) - heading) * SLIDE_SHARE, -SLIDE_MOST, SLIDE_MOST)
			end
			yaw += math.clamp(Wrap(wanted - yaw) * Share(if knocked then KNOCKED_RATE else TURN_RATE, dt), -TURN_MOST * dt, TURN_MOST * dt)
			local slope = math.clamp(math.asin(math.clamp(look.Y, -1, 1)), -SLOPE_MOST, SLOPE_MOST)
			if knocked or chassis.CFrame.UpVector.Y < 0.7 or CameraFeel.Wheelie > 0 then slope = 0 end
			pitch += ((if reversing then -slope else slope) - pitch) * Share(SLOPE_RATE, dt)
		end

		ahead += ((if manual then 0 else math.min(math.abs(speed) * LOOK_SECONDS, LOOK_MOST)) - ahead) * Share(LOOK_RATE, dt)
		trail += (math.min(math.abs(speed) * TRAIL_SECONDS, TRAIL_MOST) - trail) * Share(LOOK_RATE, dt)

		if math.abs(chassis.Position.Y - height) > 25 then height = chassis.Position.Y end
		height += (chassis.Position.Y - height) * Share(if mine then CAR_HEIGHT_RATE else HEIGHT_RATE, dt)

		over += (CameraFeel.Wheelie * OVER - over) * Share(OVER_RATE, dt)
		local me = Players.LocalPlayer
		local looksBack = mine and not UserInputService:GetFocusedTextBox() and not me:GetAttribute("MenuList") and not me:GetAttribute("ActionsOpen")
			and PlayerSettings.Held("LookBack")
		local up = parameters.height + zoom * RISES
		local far = parameters.distance + zoom + trail + surge
		local round = math.min(if looksBack then 0 else pitch, math.asin(math.clamp((up + over - LOWEST) / math.max(far, 1), 0, 1)))
		local tip = if looksBack then 0 else pitch - round
		local gimbal = CFrame.fromEulerAnglesYXZ(round, if looksBack then heading + math.pi else yaw - into, 0)
		local from = Vector3.yAxis * (up + over) + gimbal:PointToWorldSpace(Vector3.new(0, 0, far))
		local at = Vector3.yAxis * (up * LOOK_HEIGHT - over) + gimbal.LookVector * ahead

		relative = relative:Lerp(CFrame.lookAt(from, at) * CFrame.Angles(tip, 0, 0), if looksBack ~= behind then 1 else Share(if manual then HAND_RATE else FOLLOW_RATE, dt))
		behind = looksBack

		local centre = Vector3.new(chassis.Position.X, height, chassis.Position.Z)
		local camera = workspace.CurrentCamera

		local wanted = CFrame.new(centre) * relative
		local eye = centre + Vector3.yAxis * 2.5
		local free = Room(eye, wanted.Position)
		room = if free < room then free else room + (free - room) * Share(BACK_OUT, dt)
		local place = eye:Lerp(wanted.Position, room)
		local since = os.clock() - CarState.KnockAt
		if feel > 0 and since < JOLT_FOR then
			place -= CarState.KnockWay * math.min(CarState.Knock * JOLT, JOLT_MOST) * feel * room * math.sin(since / JOLT_FOR * math.pi)
		end
		if feel > 0 and CarState.Shaking > 0.01 then
			local at, by = os.clock() * TREMBLE_FAST, TREMBLE * CarState.Shaking * feel * room
			place += wanted.RightVector * math.noise(at, 3.1) * by + wanted.UpVector * math.noise(at, 8.7) * by
		end
		camera.CFrame = (wanted.Rotation + place) * CFrame.Angles(0, 0, if looksBack then 0 else -tilt)
		camera.Focus = CFrame.new(centre)
	end

	local ChaseCamera = {}
	function ChaseCamera:setParameters(new)
		if new ~= parameters and given then
			zoomed, zoomedAt = 1, math.huge
			PlayerSettings.Set("CarCamera", 1)
		end
		given = true
		parameters = new
	end
	function ChaseCamera:enable()
		if enabled then return end
		enabled = true
		changed = InputCategorizer.lastInputCategoryChanged:Connect(SetCategory)
		SetCategory(InputCategorizer.getLastInputCategory())
		fresh, zoomBy = true, 0
		Listen()
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value, Update)
	end
	function ChaseCamera:disable()
		if not enabled then return end
		enabled = false
		if changed then changed:Disconnect() changed = nil end
		for _, link in links do link:Disconnect() end
		table.clear(links)
		table.clear(fingers)
		pinch = nil
		for _, hand in hands do hand:disable() end
		RunService:UnbindFromRenderStep(BIND)
		CameraFeel.Drive = 0
	end
	return ChaseCamera
end
