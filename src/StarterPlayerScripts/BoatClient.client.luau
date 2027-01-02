

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local CraftDrive = require(Client:WaitForChild("CraftDrive"))
local Doppler = require(Client:WaitForChild("Doppler"))
local WaterCraft = require(ReplicatedStorage:WaitForChild("WaterCraft"))
local DropManFX = require(Client:WaitForChild("DropManFX"))
local PlaneFX = require(Client:WaitForChild("PlaneFX"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local panel = require(Client:WaitForChild("ActivityPanel")).New("Boat")
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Boats")
local Make = UIStyle.Make

local ENGINE, SPLASH = "rbxassetid://155607139", "rbxassetid://9120585252"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SEEN = 600
local LocalPlayer = Players.LocalPlayer

local drive, driving, aboard
local effects: { [Model]: any } = {}
local run



local function AddEffects(craft: Model)
	local info = WaterCraft.Kinds[craft:GetAttribute("Kind")]
	local hull = craft:WaitForChild("Hull", 10) :: BasePart?
	local helm = craft:WaitForChild("Helm", 10)
	if not info or not hull or not helm or effects[craft] then return end
	local stern, line = info.Hull.Z / 2, -info.Rest + 0.12
	local function Spot(x: number, y: number, z: number, turn: CFrame?): Attachment
		return Make("Attachment", { CFrame = CFrame.new(x, y, z) * (turn or CFrame.identity), Parent = hull })
	end

	local foam = Make("ParticleEmitter", {
		Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(235, 244, 248)), LightInfluence = 1, Rate = 0,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(0.04), SpreadAngle = Vector2.zero, Lifetime = NumberRange.new(1.8, 3), Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, info.Wake), NumberSequenceKeypoint.new(1, info.Wake * 1.9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 1) }),
		Parent = Spot(0, line + 0.05, stern),
	})
	local function Spray(at: Attachment, size: number, life: number)
		return Make("ParticleEmitter", {
			Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(240, 247, 250)), LightInfluence = 1, Rate = 0,
			Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(20, 20), Acceleration = Vector3.new(0, -40, 0),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Drag = 1, EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.2), NumberSequenceKeypoint.new(1, size * 0.65) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.65), NumberSequenceKeypoint.new(1, 1) }), Parent = at,
		})
	end
	local sprays = { Spray(Spot(0, line, stern + 0.4, CFrame.Angles(math.rad(62), 0, 0)), info.Wake * 0.75, 0.6) }
	for _, side in { -1, 1 } do
		table.insert(sprays, Spray(Spot(side * info.Hull.X / 2, line, -stern * 0.35, CFrame.Angles(0, 0, math.rad(-58 * side))), info.Wake * 0.5, 0.45))
	end
	local function Noise(name: string, id: string, reach: number, volume: number): Sound
		return Make("Sound", { Name = name, SoundId = id, Volume = volume, RollOffMode = Enum.RollOffMode.InverseTapered,
			RollOffMinDistance = 14, RollOffMaxDistance = reach, Parent = hull })
	end
	local engine = Noise("Engine", ENGINE, 320, 0)
	engine.Looped = true
	if not craft:IsDescendantOf(workspace) then return end
	effects[craft] = { Info = info, Hull = hull, Helm = helm, Foam = foam, Sprays = sprays, Engine = engine, Splash = Noise("Splash", SPLASH, 260, 0.6), Revs = 0, Flying = false, Bend = Doppler.New() }
end

local function Effects(craft: Model, fx: any, dt: number)
	local info, hull = fx.Info, fx.Hull
	local near = (hull.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < SEEN
	local velocity = hull.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local above = hull.Position.Y - (WaterCraft.Surface + info.Rest)
	local wet = above < 1 and WaterCraft.OverSea(hull.Position)
	local share = math.clamp(speed / info.Speed, 0, 1)
	fx.Foam.Rate = if near and wet and speed > 6 then 8 + share * 30 else 0
	for i, spray in fx.Sprays do
		spray.Rate = if near and wet and speed > 8 then share * (if i == 1 then 70 else 40) else 0
	end
	if above > 1.6 then
		fx.Flying = true
	elseif fx.Flying and wet then
		fx.Flying = false
		if near then
			for _, spray in fx.Sprays do spray:Emit(14) end
			fx.Splash.PlaybackSpeed = 1.1 + math.random() * 0.25
			fx.Splash:Play()
		end
	end
	if near and fx.Helm.Occupant then
		if not fx.Engine.IsPlaying then fx.Engine:Play() end
		local throttle = if craft == driving and drive then math.abs(drive.Throttle) else math.min(share * 1.2, 1)
		local revs = 0.15 + share * 0.5 + throttle * 0.3 + (if wet then 0 else 0.2)
		fx.Revs += (revs - fx.Revs) * math.min(dt * 6, 1)
		fx.Engine.PlaybackSpeed = info.Pitch * (0.55 + fx.Revs * 0.9) * Doppler.Step(fx.Bend, hull, dt)
		fx.Engine.Volume = 0.25 + fx.Revs * 0.35
	elseif fx.Engine.IsPlaying then
		fx.Engine:Stop()
		fx.Revs = 0
	end
end



local function GetOff(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.SeatPart then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
	return Enum.ContextActionResult.Sink
end

local function Board(seat: BasePart?)
	local craft = seat and seat.Parent
	if not (craft and CollectionService:HasTag(craft, WaterCraft.Tag)) then craft = nil end
	if craft ~= aboard then
		aboard = craft
		if craft then
			ContextActionService:BindAction("LeaveCraft", GetOff, UserInputService.TouchEnabled, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
			ContextActionService:SetTitle("LeaveCraft", "Get off")
			ContextActionService:SetPosition("LeaveCraft", UDim2.new(1, -170, 1, -150))
		else
			ContextActionService:UnbindAction("LeaveCraft")
		end
	end
	local mine = if craft and seat and seat.Name == "Helm" and (craft :: Model).PrimaryPart then craft else nil
	if mine ~= driving then
		if drive then drive:Destroy() end
		driving, drive = mine, if mine then CraftDrive.New(mine, seat :: VehicleSeat) else nil
	end
end


local function ShowPrompts(seated: boolean)
	local eye = workspace.CurrentCamera.CFrame.Position
	for craft, fx in effects do
		if (fx.Hull.Position - eye).Magnitude > 150 then continue end
		local mine, manned = craft:GetAttribute("Owner") == LocalPlayer.UserId, fx.Helm.Occupant ~= nil
		for _, prompt in craft:GetDescendants() do
			if prompt:IsA("ProximityPrompt") then
				prompt.Enabled = not seated and (if prompt.Name == "Board" then mine and not manned else manned and not mine)
			end
		end
	end
	local city = workspace:FindFirstChild("City")
	local activities = city and city:FindFirstChild("Activities")
	local dock = activities and activities:FindFirstChild("Boat hire")
	for kind in WaterCraft.Kinds do
		local sign = dock and dock:FindFirstChild(kind)
		if not sign then continue end
		local own = LocalPlayer:GetAttribute("Owns_" .. kind) == true
		for _, prompt in sign:GetDescendants() do
			if not prompt:IsA("ProximityPrompt") then continue end
			prompt.Enabled = not seated and not (own and prompt.Name == "Buy")
			if own and prompt.Name == "Take" then prompt.ActionText = "Spawn" end
		end
	end
	local smuggler = activities and activities:FindFirstChild("Package Run")
	local prompt = smuggler and smuggler:FindFirstChild("Run", true)
	if prompt then
		local booked = LocalPlayer:GetAttribute("SeaBooked") == true
		prompt.Enabled = not seated and not LocalPlayer:GetAttribute("SeaRun")
		local words = if booked then "Cancel run" else prompt:GetAttribute("Offer")
		if words and prompt.ActionText ~= words then prompt.ActionText = words end
	end
end



local function Beacon(at: Vector3, colour: Color3): Part
	return Make("Part", {
		Name = "Beacon", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon,
		Shape = Enum.PartType.Cylinder, Size = Vector3.new(70, 3, 3), Color = colour, Transparency = 0.55,
		CFrame = CFrame.new(at + Vector3.new(0, 35, 0)) * CFrame.Angles(0, 0, math.rad(90)), Parent = workspace,
	})
end
local beep = Make("Sound", { Name = "BoatBeep", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, Parent = SoundService })


local LIGHT, NEAR, FAR = 0.55, 30, 80
local function FadeBeacon()
	local beacon = run and run.Stage == "Get" and run.Beacon
	if not beacon then return end
	local away = (workspace.CurrentCamera.CFrame.Position - beacon.Position) * Vector3.new(1, 0, 1)
	local clear = LIGHT + (1 - LIGHT) * (1 - math.clamp((away.Magnitude - NEAR) / (FAR - NEAR), 0, 1))
	TweenService:Create(beacon, TweenInfo.new(0.5), { Transparency = clear }):Play()
end

local function DropBeacon()
	local beacon = run and run.Beacon
	if not beacon then return end
	run.Beacon = nil
	TweenService:Create(beacon, TweenInfo.new(0.5), { Transparency = 1 }):Play()
	task.delay(0.6, beacon.Destroy, beacon)
end



remote.OnClientEvent:Connect(function(action, stage, left, at, street, flight)
	DropBeacon()
	if action ~= "Run" then
		run = nil
		return
	end
	run = { Stage = stage, Ends = os.clock() + left, Street = street, Flight = flight }
	if stage == "Plane" then return end
	run.Beacon = Beacon(if stage == "Take" then at + Vector3.new(0, 8, 0) else at, if stage == "Take" then Color3.fromRGB(90, 220, 120) else Color3.fromRGB(255, 190, 60))
	run.Beacon.Transparency = 1
	if stage == "Get" then FadeBeacon() else TweenService:Create(run.Beacon, TweenInfo.new(0.5), { Transparency = LIGHT }):Play() end
	beep:Play()
end)

local function Clock(seconds: number): string
	seconds = math.max(math.ceil(seconds), 0)
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end


local function Out(): boolean
	for craft in effects do
		if craft:GetAttribute("Owner") == LocalPlayer.UserId then return true end
	end
	return false
end

local function Panel()
	local race = LocalPlayer.PlayerGui:FindFirstChild("Race")
	local ends = aboard and aboard:GetAttribute("Ends")
	local far = drive ~= nil and drive.Far
	local booked = LocalPlayer:GetAttribute("SeaBooked") == true
	panel.Gui.Enabled = (run ~= nil or ends ~= nil or far or booked) and not (race and race.Enabled)
	if not panel.Gui.Enabled then return end
	if far then
		panel.Top.Text, panel.Bottom.Text = "You're too far out", "Turn back"
	elseif run then
		if run.Stage == "Plane" then

			local plane, eye = PlaneFX.At(run.Flight), workspace.CurrentCamera.CFrame
			local way = plane and (plane - eye.Position) * Vector3.new(1, 0, 1)
			panel.Top.Text = if not way then "Watch where it lands" elseif way:Dot(eye.LookVector) < 0 then "The plane is behind you" else "The plane is coming"
			panel.Bottom.Text = if way then "Stay here. It drops you a package" else "Then go and pick it up"
		else
			panel.Top.Text = if run.Stage == "Take" then "Take it to " .. run.Street else "Pick up the package"
			panel.Bottom.Text = Clock(run.Ends - os.clock()) .. " left"
		end
	elseif booked then
		panel.Top.Text = if driving then "Drive out to sea" elseif aboard then "Take the wheel" elseif Out() then "Get on your boat" else "Get a boat at the dock"
		panel.Bottom.Text = "A plane will drop you a package"
	else
		panel.Top.Text = aboard.Name
		panel.Bottom.Text = Clock(ends - workspace:GetServerTimeNow()) .. " of hire left"
	end
end



PlaneFX.Start()
DropManFX.Start()
CollectionService:GetInstanceAddedSignal(WaterCraft.Tag):Connect(AddEffects)
CollectionService:GetInstanceRemovedSignal(WaterCraft.Tag):Connect(function(craft) effects[craft] = nil end)
for _, craft in CollectionService:GetTagged(WaterCraft.Tag) do task.spawn(AddEffects, craft) end

local sinceSlow = 0
RunService.PreSimulation:Connect(function(dt)
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.Health > 0 and humanoid.SeatPart or nil
	if seat or aboard then Board(seat) end
	if drive and driving.Parent and not driving.PrimaryPart.Anchored then drive:Step(dt) end
	for craft, fx in effects do Effects(craft, fx, dt) end
	sinceSlow += dt
	if sinceSlow > 0.25 then
		sinceSlow = 0
		ShowPrompts(seat ~= nil)
		Panel()
		FadeBeacon()
	end
end)
