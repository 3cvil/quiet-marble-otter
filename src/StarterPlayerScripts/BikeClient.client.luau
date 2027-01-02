










local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local BikeAir = require(ReplicatedStorage:WaitForChild("BikeAir"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local BicycleDrive = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("BicycleDrive"))

local CameraFeel = require(ReplicatedStorage.Client:WaitForChild("CameraFeel"))
local BikeHorn = require(ReplicatedStorage.Client:WaitForChild("BikeHorn"))
local BikeRough = require(ReplicatedStorage.Client:WaitForChild("BikeRough"))

local LocalPlayer = Players.LocalPlayer

local MAX_LEAN = math.rad(24)
local LEAN_FULL_SPEED = 45
local WHEELIE_PITCH = math.rad(32)
local WHEELIE_MIN_SPEED, WHEELIE_KEEP = 8, 5
local WHEELIE_PULL, WHEELIE_DAMP = 30, 10.5
local WHEELIE_SWAY = math.rad(1.6)
local WHEELIE_DROP, WHEELIE_DROP_MOST = 5, 2.2
local PITCH_SLACK = math.rad(5)
local UPRIGHT_SLACK = math.rad(25)
local SETTLE_TIME = 0.35
local REST_PITCH = math.rad(2)
local WHEELIE_TURN = 0.9

local TURN_RADIUS = { Bicycle = 8, Motorbike = 5 }
local TURN_MOST = 3.4
local TURN_GRIP = { Bicycle = 75, Motorbike = 125 }
local WHEELIE_BOOST = 1.25
local WHEELIE_LOST = 20
local WHEELIE_PUSH = 14
local MPH = 1.4667
local DRIFT_FROM, DRIFT_UNTIL = 22, 9
local DRIFT_TURN = 2.3
local DRIFT_HOLD = math.rad(38)
local DRIFT_SETTLE = 3
local DRIFT_CAUGHT = math.rad(8)
local DRIFT_OVER = math.rad(72)
local SPIN_TURN, SPIN_DONE = 5, math.rad(165)
local SPIN_DRAG = 1.6
local DRIFT_TYRES = 0.45
local HAND_SLOWS, HAND_SLIDES = 24, 9
local ON_ROAD = 3.5


local TURN_FOLLOW, SPIN_FOLLOW = math.rad(13), math.rad(28)
local STEER_LET_GO = 9
local HOLD_TORQUE = 4000
local HOLD_RESPONSE = { Bicycle = 30, Motorbike = 60 }
local HOLD_SPIN = 5
local AIR_SPIN = 16
local MAX_SLOPE = { Bicycle = math.rad(75), Motorbike = math.rad(40) }

local wheelieHeld = false
local hopPressed = false
UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then hopPressed = true end
	if input.KeyCode == Enum.KeyCode.ButtonL3 or input.KeyCode == PlayerSettings.Key("Horn") then BikeHorn.Press() end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonL3 or input.KeyCode == PlayerSettings.Key("Horn") then BikeHorn.Release() end
end)

local function BikeOf(seat: Instance?): Model?
	if not (seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat") then return nil end
	local rig = seat.Parent
	local car = rig and rig.Name == "Car Rig" and rig.Parent
	return if car and car:IsA("Model") and car:GetAttribute("Bike") then car else nil
end



local function WheelieKey(): boolean
	if UserInputService:GetFocusedTextBox() then return false end
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadUp)
end



local function TouchButtons(bicycle: boolean): (ScreenGui, (GuiObject) -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "BikeControls"
	gui.ResetOnSpawn = false
	local row: { TextButton } = {}
	local function Button(name: string, text: string): TextButton
		local button = Instance.new("TextButton")
		button.Name = name

		button.AutoButtonColor = false
		button.BackgroundColor3 = Color3.new()
		button.BackgroundTransparency = 0.5
		button.Text = text
		button.FontFace = UIStyle.Current().Bold
		button.TextSize = 13
		button.TextColor3 = Color3.new(1, 1, 1)
		UIStyle.Outline(button)
		UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = button })
		UIStyle.Make("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
		button.InputBegan:Connect(function() button.BackgroundColor3 = Color3.fromRGB(150, 150, 150) end)
		button.InputEnded:Connect(function() button.BackgroundColor3 = Color3.new() end)
		UIStyle.Follow(button)
		button:AddTag("KeepClear")
		button.Parent = gui
		table.insert(row, button)
		return button
	end
	local wheelie = Button("Wheelie", if bicycle then "Flip" else "Wheelie")
	wheelie.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and input.UserInputState == Enum.UserInputState.Begin then wheelieHeld = true end
	end)
	wheelie.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then wheelieHeld = false end
	end)
	if bicycle then
		Button("Hop", "Hop").InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch and input.UserInputState == Enum.UserInputState.Begin then hopPressed = true end
		end)
	end
	return gui, function(brake: GuiObject)
		local size = brake.AbsoluteSize.X
		local at = brake.AbsolutePosition - gui.AbsolutePosition
		local step = size * 9 / 7
		local kit = brake:FindFirstAncestorOfClass("ScreenGui")
		local tray = kit and kit:FindFirstChild("MusicButton", true)
		local open = tray ~= nil and tray:IsA("GuiObject") and tray.Visible
		local armed = LocalPlayer:GetAttribute("GunAtPedals") ~= nil
		if open or armed then wheelieHeld = false end
		for i, button in row do
			button.Visible = not open and not armed

			button.Size, button.Position = UDim2.fromOffset(size, size), UDim2.fromOffset(at.X - step * i, at.Y - step * (3 - i))
		end
	end
end


local function Brake(): GuiObject?
	for _, gui in LocalPlayer.PlayerGui:GetChildren() do
		local controls = gui.Name == "TouchGui" and gui:FindFirstChild("Controls")
		local brake = controls and controls:FindFirstChild("BrakeButton")
		if brake and brake:IsA("GuiObject") then return brake end
	end
	return nil
end



local function Controls(seat: VehicleSeat, rig: Instance): (number, number)
	if LocalPlayer:GetAttribute("AtGame") then return 0, 0 end
	local steer, throttle = seat.SteerFloat, seat.ThrottleFloat
	local inputs = rig:FindFirstChild("Inputs")
	if inputs then
		local touchSteer = inputs:GetAttribute("steeringInput")
		local touchThrottle = inputs:GetAttribute("throttleInput")
		if math.abs(steer) < 0.01 and type(touchSteer) == "number" then steer = math.clamp(touchSteer, -1, 1) end
		if math.abs(throttle) < 0.01 and type(touchThrottle) == "number" then throttle = math.clamp(touchThrottle, -1, 1) end
	end
	return steer, throttle
end


local function Shooting(seats: { Instance }, shots: { [Instance]: number }): (number, boolean)
	local fired, aiming = 0, false
	for _, seat in seats do
		local character = (seat :: Seat).Occupant and ((seat :: Seat).Occupant :: Humanoid).Parent
		local tool = character and character:FindFirstChildOfClass("Tool")
		if not character or not tool or not tool:HasTag("Gun") then continue end
		local count = tool:GetAttribute(if character == LocalPlayer.Character then "LocalShot" else "ShotCount") or 0
		if shots[tool] and count > shots[tool] then fired += count - shots[tool] end
		shots[tool] = count
		aiming = aiming or character:GetAttribute("GunADS") == true
	end
	return fired, aiming
end


local WHEEL_REACH = 1.5
local function Slope(middle: Vector3, heading: number, steepest: number, rays: RaycastParams): (number, Vector3)
	local ahead = Vector3.new(-math.sin(heading), 0, -math.cos(heading)) * WHEEL_REACH
	local front = workspace:Raycast(middle + ahead + Vector3.yAxis * 2, Vector3.yAxis * -9, rays)
	local rear = workspace:Raycast(middle - ahead + Vector3.yAxis * 2, Vector3.yAxis * -9, rays)
	if not (front and rear) then return 0, Vector3.yAxis end
	return math.clamp(math.atan2(front.Position.Y - rear.Position.Y, WHEEL_REACH * 2), -steepest, steepest), (front.Normal + rear.Normal).Unit
end

local riding: Instance?

local function Ride(seat: VehicleSeat, bike: Model)
	riding = seat
	local chassis = bike["Car Rig"].Chassis :: BasePart
	local attachment = Instance.new("Attachment")
	attachment.Name = "BikeBalance"
	attachment.CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.zAxis)
	attachment.Parent = chassis
	local hold = Instance.new("AlignOrientation")
	hold.Name = "BikeBalance"
	hold.Mode = Enum.OrientationAlignmentMode.OneAttachment
	hold.AlignType = Enum.AlignType.AllAxes
	hold.Attachment0 = attachment
	hold.CFrame = attachment.WorldCFrame.Rotation
	hold.MaxAngularVelocity = HOLD_SPIN
	hold.MaxTorque = chassis.AssemblyMass * HOLD_TORQUE
	hold.Parent = chassis
	local bicycle = bike:GetAttribute("Bicycle") == true
	hold.Responsiveness = if bicycle then HOLD_RESPONSE.Bicycle else HOLD_RESPONSE.Motorbike

	local side = Instance.new("Attachment")
	side.Name = "BikeSide"
	side.Parent = chassis
	local roll = Instance.new("AlignOrientation")
	roll.Name = "BikeRoll"
	roll.Mode = Enum.OrientationAlignmentMode.OneAttachment
	roll.AlignType = Enum.AlignType.PrimaryAxisParallel
	roll.Attachment0 = side
	roll.Responsiveness = HOLD_RESPONSE.Bicycle
	roll.MaxAngularVelocity = AIR_SPIN
	roll.Enabled = false
	roll.Parent = chassis
	local drive = if bicycle then BicycleDrive.New(bike, seat, LocalPlayer.Character :: Model) else nil
	local steepest = if bicycle then MAX_SLOPE.Bicycle else MAX_SLOPE.Motorbike
	local gui, beside = TouchButtons(bicycle)
	gui.Enabled = false
	gui.Parent = LocalPlayer.PlayerGui

	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = { bike, LocalPlayer.Character :: Instance }
	rays.RespectCanCollide = true
	local middle = BikeAir.Middle(bike)
	local air = if bicycle then BikeAir.New(bike, middle, rays, function()
		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.Sit = false end
	end) else nil
	hopPressed = false
	local mostLean = if bike:GetAttribute("Upright") then 0 else MAX_LEAN
	local upright = bike:GetAttribute("Upright") == true
	local radius = if bicycle then TURN_RADIUS.Bicycle else TURN_RADIUS.Motorbike
	local grip = if bicycle then TURN_GRIP.Bicycle else TURN_GRIP.Motorbike
	local rig = bike["Car Rig"]

	local changed: { [string]: { Of: Instance, Was: number, Now: number, Times: number? } } = {}
	local function PutBack(name: string, was: { Of: Instance, Was: number, Now: number, Times: number? })
		if math.abs((was.Of:GetAttribute(name) or 0) - was.Now) < 1e-4 then was.Of:SetAttribute(name, was.Was) end
	end
	local function Change(of: Instance, name: string, times: number?)
		local was = changed[name]
		if times == (was and was.Times) then return end
		if was then
			changed[name] = nil
			PutBack(name, was)
		end
		if times then
			local now = of:GetAttribute(name)
			if type(now) ~= "number" then return end
			changed[name] = { Of = of, Was = now, Now = now * times, Times = times }
			of:SetAttribute(name, now * times)
		end
	end
	local seats, shots = { seat :: Instance }, {}
	for _, other in if rig:FindFirstChild("PassengerSeats") then rig.PassengerSeats:GetChildren() else {} do
		if other:IsA("Seat") then table.insert(seats, other) end
	end
	local rough = BikeRough.New()
	local function Flat(name: string): boolean
		local holder = rig.Wheels:FindFirstChild(name)
		return holder ~= nil and holder:GetAttribute("Flat") == true
	end
	local lastWay = 0
	local drifting, spinning = false, 0
	local wheelieSpeed: number? = nil
	local settling = 0
	local nose: number?, noseSpeed = nil, 0
	local Stop: () -> ()
	local look = chassis.CFrame.LookVector
	local heading = math.atan2(-look.X, -look.Z)
	local brake: GuiObject? = nil
	local step = RunService.PreSimulation:Connect(function(dt)

		if not bike:IsDescendantOf(workspace) then Stop() return end
		if not (brake and brake:IsDescendantOf(LocalPlayer.PlayerGui)) then brake = Brake() end
		local kit = brake and brake:FindFirstAncestorOfClass("ScreenGui")
		gui.Enabled = kit ~= nil and kit.Enabled and UIStyle.Touch()
		if gui.Enabled then beside(brake :: GuiObject) end
		if not gui.Enabled then wheelieHeld = false end
		local cf = chassis.CFrame
		local forward = cf.LookVector
		local speed = chassis.AssemblyLinearVelocity:Dot(forward)
		hold.MaxTorque = chassis.AssemblyMass * HOLD_TORQUE
		local steer, throttle = Controls(seat, rig)
		if not bicycle and not upright then
			local fired, aiming = Shooting(seats, shots)
			BikeRough.Step(rough, fired, aiming, Flat("WheelFL"), Flat("WheelRL"), speed, dt, math.random)
		end


		local lean = math.clamp(steer - rough.Turn * 0.3, -1.2, 1.2) * mostLean * math.clamp(math.abs(speed) / LEAN_FULL_SPEED, 0, 1)
		local pitch = math.asin(math.clamp(forward.Y, -1, 1))
		local right = cf.RightVector

		local yaw = if bicycle then math.atan2(-right.Z, right.X) else math.atan2(-forward.X, -forward.Z)
		local slope, normal = Slope(cf * middle, if air and air.Flying then heading else yaw, steepest, rays)
		roll.Enabled, hold.Enabled = false, true
		if air then
			if hopPressed then air:Hop() end
			hopPressed = false
			local airPitch, airHeading = air:Step(dt, pitch, yaw, slope, steer, throttle, wheelieHeld or WheelieKey())
			if drive then drive:Step(airPitch == nil, if air.OnPipe then nil else math.sin(slope)) end
			hold.MaxAngularVelocity = if airPitch then AIR_SPIN else HOLD_SPIN
			if airPitch and airHeading then
				nose, noseSpeed = nil, 0
				CameraFeel.Wheelie = 0
				heading, settling = airHeading, SETTLE_TIME
				hold.CFrame = CFrame.fromEulerAnglesYXZ(airPitch, airHeading, 0) * attachment.CFrame.Rotation
				return
			end
		end
		local wheelie = (wheelieHeld or WheelieKey()) and speed > (if nose then WHEELIE_KEEP else WHEELIE_MIN_SPEED) and throttle > 0

		Change(rig.Engine, "forwardMaxSpeed", if wheelie then WHEELIE_BOOST else nil)

		if wheelie and not bicycle then
			local velocity = chassis.AssemblyLinearVelocity
			local flat = Vector3.new(velocity.X, 0, velocity.Z)
			local now, top = flat.Magnitude, rig.Engine:GetAttribute("forwardMaxSpeed") * MPH

			if not wheelieSpeed or wheelieSpeed - now > WHEELIE_LOST then wheelieSpeed = now end
			wheelieSpeed = math.min(math.max(wheelieSpeed, now) + WHEELIE_PUSH * math.min(dt, 0.1), math.max(top, now))
			chassis:ApplyImpulse(flat.Unit * chassis.AssemblyMass * (wheelieSpeed - now))
		else
			wheelieSpeed = nil
		end

		local pace = math.abs(speed)
		local turn = if wheelie then WHEELIE_TURN else math.min(pace / radius, grip / math.max(pace, 1), TURN_MOST) * math.sign(speed)
		turn = turn * -steer * rough.Steer + rough.Turn
		if not bicycle then
			local velocity = chassis.AssemblyLinearVelocity
			local flat = Vector3.new(velocity.X, 0, velocity.Z)
			local brake = rig.Inputs:GetAttribute("handBrakeInput") == true

			local way = if flat.Magnitude > 2 then math.atan2(-flat.X, -flat.Z) else yaw
			local slide = math.atan2(math.sin(yaw - way), math.cos(yaw - way))
			local curving = math.clamp(math.atan2(math.sin(way - lastWay), math.cos(way - lastWay)) / math.max(dt, 1 / 1000), -2, 2)
			lastWay = way
			if not drifting then
				drifting = brake and not wheelie and speed > DRIFT_FROM and math.abs(steer) > 0.1
			elseif flat.Magnitude < DRIFT_UNTIL or (spinning == 0 and not brake and math.abs(slide) < DRIFT_CAUGHT) then
				drifting, spinning = false, 0
			end
			if drifting then
				if spinning == 0 and math.abs(slide) > DRIFT_OVER then spinning = math.sign(slide) end
				if spinning ~= 0 then
					turn = spinning * SPIN_TURN
					chassis:ApplyImpulse(-flat * chassis.AssemblyMass * math.min(SPIN_DRAG * dt, 1))
					if math.abs(slide) > SPIN_DONE or math.sign(slide) ~= spinning then drifting, spinning = false, 0 end
				elseif brake and math.abs(steer) > 0.1 then
					turn = -steer * DRIFT_TURN
				else
					turn = curving + (-steer * DRIFT_HOLD - slide) * DRIFT_SETTLE
				end
			end
			if brake and spinning == 0 and flat.Magnitude > 0.1 and workspace:Raycast(cf * middle, Vector3.yAxis * -ON_ROAD, rays) then
				chassis:ApplyImpulse(-flat.Unit * chassis.AssemblyMass * math.min((if drifting then HAND_SLIDES else HAND_SLOWS) * dt, flat.Magnitude))
			end
			local tyres = if drifting then DRIFT_TYRES elseif rough.Grip < 0.97 then math.round(rough.Grip * 10) / 10 else nil
			Change(rig.Wheels, "staticFriction", tyres)
			Change(rig.Wheels, "kineticFriction", tyres)
		end
		local off = math.atan2(math.sin(heading - yaw), math.cos(heading - yaw))
		if not bicycle and not drifting and math.abs(steer) < 0.1 then off *= math.exp(-STEER_LET_GO * rough.Back * dt) end
		local follow = math.max(if spinning ~= 0 then SPIN_FOLLOW else TURN_FOLLOW, math.abs(turn) * math.min(dt, 0.2) * 1.4)
		heading = yaw + math.clamp(off + turn * dt, -follow, follow)
		if wheelie or nose then
			local tick = math.min(dt, 0.1)
			local up = nose or pitch
			if wheelie then
				local goal = slope + WHEELIE_PITCH + math.sin(os.clock() * 1.9) * WHEELIE_SWAY
				noseSpeed += ((goal - up) * WHEELIE_PULL - noseSpeed * WHEELIE_DAMP) * tick
			else
				noseSpeed = math.max(noseSpeed - WHEELIE_DROP * tick, -WHEELIE_DROP_MOST)
			end
			nose = up + noseSpeed * tick
			if not wheelie and nose <= slope then nose, noseSpeed, settling = nil, 0, SETTLE_TIME end
		end
		CameraFeel.Wheelie = if nose then math.clamp((nose - slope) / WHEELIE_PITCH, 0, 1) else 0
		if (bicycle or upright and math.abs(pitch - slope) < UPRIGHT_SLACK) and not nose then
			local ahead = Vector3.new(-math.sin(heading), 0, -math.cos(heading))
			settling = 0
			roll.MaxTorque = hold.MaxTorque
			roll.PrimaryAxis = CFrame.fromAxisAngle(ahead, lean) * ahead:Cross(normal).Unit
			roll.Enabled, hold.Enabled = true, false
			return
		end
		local target = nose
		if not target then

			if math.abs(pitch - slope) > PITCH_SLACK then settling = SETTLE_TIME end
			settling -= dt
			target = if settling > 0 then slope - REST_PITCH else pitch
		end
		hold.CFrame = CFrame.fromEulerAnglesYXZ(target, heading, -lean) * attachment.CFrame.Rotation
	end)

	local left: RBXScriptConnection
	function Stop()
		if riding == seat then riding = nil end
		left:Disconnect()
		step:Disconnect()
		for name, was in changed do PutBack(name, was) end
		hold:Destroy()
		attachment:Destroy()
		roll:Destroy()
		if drive then drive:Destroy() end
		CameraFeel.Wheelie = 0
		side:Destroy()
		if air then air:Destroy() end
		gui:Destroy()
		wheelieHeld = false
	end
	left = seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if seat.Occupant ~= humanoid or humanoid == nil then Stop() end
	end)
end

local function Watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid

	local function Check()
		local seat = humanoid.SeatPart
		local bike = BikeOf(seat)
		if bike and seat ~= riding then Ride(seat :: VehicleSeat, bike) end
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Check)
	Check()
end
if LocalPlayer.Character then task.spawn(Watch, LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(Watch)
