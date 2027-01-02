





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local UISound = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("UISound"))
local Logo = require(game:GetService("ReplicatedFirst"):WaitForChild("Logo"))

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera
local THEME = UIStyle.Current()
local BOLD = Font.new(THEME.Family, Enum.FontWeight.Bold)
local HEAVY = Font.new(THEME.Family, Enum.FontWeight.Heavy)
local MEDIUM = THEME.Font
local WHITE = Color3.new(1, 1, 1)

local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do if key ~= "Parent" then instance[key] = value end end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end

ScreenFlow.HoldHud("JoinFlow", true)




local cover: ScreenGui? = nil
local function FadeCover(gui: any, seconds: number, shown: boolean)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad)
	for _, item in gui:GetDescendants() do
		if item:FindFirstAncestorOfClass("CanvasGroup") then continue end
		if item:IsA("CanvasGroup") then
			TweenService:Create(item, info, { GroupTransparency = if shown then 0 else 1 }):Play()
		elseif item:IsA("TextLabel") then
			TweenService:Create(item, info, { TextTransparency = if shown then 0 else 1 }):Play()
		elseif item:IsA("Frame") then
			TweenService:Create(item, info, { BackgroundTransparency = if shown then item:GetAttribute("Rest") or 0 else 1 }):Play()
		end
	end
end
local function Cover(seconds: number?)
	if cover then return end
	local from = if seconds then 1 else 0
	local gui = New("ScreenGui", { Name = "JoinCover", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 200 })
	local back = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = from, BorderSizePixel = 0, Active = true, Size = UDim2.fromScale(1, 1), Parent = gui },
		{ New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(3, 2, 2), Color3.new(0, 0, 0)) }) })
	local centre = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(520, 150), Parent = back })
	centre:SetAttribute("Rest", 1)
	Logo.Make({ Height = 80, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Transparency = from, Parent = centre })
	New("Frame", { BackgroundColor3 = Color3.fromRGB(176, 28, 32), BackgroundTransparency = from, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 88), Size = UDim2.fromOffset(220, 3), Parent = centre })
	local track = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = if seconds then 1 else 0.88, BorderSizePixel = 0, ClipsDescendants = true,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 134), Size = UDim2.fromOffset(260, 2), Parent = centre })
	track:SetAttribute("Rest", 0.88)
	local runner = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = from, BorderSizePixel = 0, Position = UDim2.fromScale(-0.3, 0), Size = UDim2.fromScale(0.3, 1), Parent = track })
	gui.Parent = PlayerGui
	cover = gui
	TweenService:Create(runner, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(1, 0) }):Play()
	if seconds then
		FadeCover(gui, seconds, true)
		task.wait(seconds)
	end
end



local flow = Player:GetAttribute("JoinFlow")
while not flow do
	task.wait(0.1)
	if game:IsLoaded() and not PlayerGui:FindFirstChild("LoadingScreen") then Cover() end
	flow = Player:GetAttribute("JoinFlow")
end
Cover()
local function Uncover(seconds: number?)
	local gui = cover
	if not gui then return end
	cover = nil
	local time = seconds or 0.6
	FadeCover(gui, time, false)
	task.delay(time, function() gui:Destroy() end)
end



local function Settle(limit: number)
	local from = os.clock()
	local before = math.huge
	repeat
		local second, frames, worst = os.clock(), 0, 0
		repeat
			worst = math.max(worst, RunService.RenderStepped:Wait())
			frames += 1
		until os.clock() - second >= 1
		local average = (os.clock() - second) / frames
		if worst < 0.05 or (average > before * 0.8 and worst < average * 2) then return end
		before = average
	until os.clock() - from > limit
end

local function LoadingDone()
	while PlayerGui:FindFirstChild("LoadingScreen") do task.wait(0.1) end
end



local stung = false
local function WaitForSting()
	if stung then return end
	stung = true
	Player:SetAttribute("SceneReady", true)
	local waited = 0
	while not Player:GetAttribute("StingOver") and waited < 45 do waited += math.min(task.wait(), 0.1) end
end


local function Enter()
	local spawnsBefore = Player:GetAttribute("SpawnCount") or 0
	ReplicatedStorage.RemoteEvents.Character.MenuPlay:FireServer()
	Cover(0.3)
	local menu = PlayerGui:FindFirstChild("MainMenu")
	if menu then menu:Destroy() end

	local waited = 0
	while (Player:GetAttribute("SpawnCount") or 0) <= spawnsBefore and waited < 10 do waited += task.wait() end
	local character = Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid then Camera.CameraSubject = humanoid end
	Camera.CameraType = Enum.CameraType.Custom
	if root then
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
		Camera.CFrame = CFrame.lookAt(root.Position - look * 12 + Vector3.new(0, 4, 0), root.Position)
		pcall(Player.RequestStreamAroundAsync, Player, root.Position, 3)
	end

	local arrived = os.clock()
	repeat task.wait(0.1) until os.clock() - arrived > 4 or (os.clock() - arrived > 0.4 and ContentProvider.RequestQueueSize < 8)
	local settingsGui = PlayerGui:FindFirstChild("SettingsMenu")
	if settingsGui then settingsGui.DisplayOrder = 30 end

	ScreenFlow.HoldHud("MenuSettings", false, settingsGui)
	ScreenFlow.HoldHud("JoinFlow", false)
	ScreenFlow.HoldHud("Menu", false)
	Settle(10)
	UISound.Play("Spawn")
	Uncover(0.7)
end








local SHOT = require(ReplicatedStorage:WaitForChild("GunSounds")).Make(require(ReplicatedStorage:WaitForChild("GunSounds")).ProfileNamed("Glock 17"))
local SHOT_SOUND = SHOT.SoundId
local KICK_SOUND = "rbxassetid://9114137801"
local BULLET_HOLE = "rbxassetid://11543553259"
local GLOCK_SOUNDS = require(ReplicatedStorage:WaitForChild("SaveIds")).Tool("Glock 17").Sounds
local CLICK_SOUND = GLOCK_SOUNDS.Click.SoundId
local RACK_SOUND = GLOCK_SOUNDS.SlidePulledBack.SoundId
local SIREN_SOUND = "rbxassetid://9112871933"

local MUSIC = "rbxassetid://84445915449795"
local AMBIENCE = "rbxassetid://9112759731"
local SMASH_SOUND = "rbxassetid://9120957463"

local KICK_THUD = "rbxassetid://9120915583"

local DOOR_BUST = "rbxassetid://9113647302"
local DOOR_SPLIT = "rbxassetid://9120805470"
local DOOR_THUD = "rbxassetid://9120915095"
local FLOOR_THUD = "rbxassetid://9120915564"
local BODY_FALL = "rbxassetid://9113480915"
local CASINGS = "rbxassetid://9113631067"
local RUNNING = "rbxassetid://73223310244868"
local EAR_RING = "rbxassetid://98392426611447"

local endIntro: (() -> ())? = nil

local function PlayIntro()
	ScreenFlow.SetBlack(true)
	local O = Vector3.new(2300, 300, 0)
	local function V(x, z, y) return O + Vector3.new(x, y or 0, z) end

	local scene = Instance.new("Folder")
	scene.Name = "IntroScene"
	local set = ReplicatedStorage.Intro.Set:Clone()
	set.Parent = scene
	local effects = Instance.new("Folder")
	effects.Parent = scene
	local GunFX = require(ReplicatedStorage:WaitForChild("GunFX")) :: any


	local actors = {}
	for _, template in ReplicatedStorage.Intro.Actors:GetChildren() do
		local model = template:Clone()
		model.Parent = scene
		local root = model.HumanoidRootPart
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local joints = {}
		for _, joint in model:GetDescendants() do
			if joint:IsA("AnimationConstraint") then joints[joint.Name] = { Joint = joint, Now = Vector3.zero, Want = Vector3.zero } end
		end
		local gun = model:FindFirstChild("Pistol")
		actors[model.Name] = {
			Model = model, Root = root, Joints = joints, Keys = {}, Walk = 0,
			Height = humanoid.HipHeight + root.Size.Y / 2,
			Muzzle = gun and gun:FindFirstChild("Muzzle", true),
		}
	end
	local you = actors.You

	you.Model.Head.LocalTransparencyModifier = 1
	for _, part in you.Model:GetDescendants() do
		local accessory = part:FindFirstAncestorWhichIsA("Accessory")
		if part:IsA("BasePart") and accessory and not accessory.Name:find("watch") then
			part.LocalTransparencyModifier = 1
		end
		if part:IsA("BasePart") and (part.Name:find("Torso") or part.Name:find("UpperArm") or part.Name:find("Leg") or part.Name:find("Foot")) then
			part.LocalTransparencyModifier = 1
		end
		if part:IsA("Decal") then part.Transparency = 1 end
	end
	local eyeHeight = you.Model.Head.Position.Y - you.Root.Position.Y + 0.15


	local function A(x, y, z) return Vector3.new(x, y or 0, z or 0) end
	local POSES = {
		Stand = {},
		Low = { RightShoulder = A(0.2, 0, -0.15), RightElbow = A(0.35), LeftShoulder = A(0.3, 0, 0.35), LeftElbow = A(0.6) },
		Ready = { RightShoulder = A(0.55, 0, -0.25), RightElbow = A(0.9), LeftShoulder = A(0.55, 0, 0.45), LeftElbow = A(0.9) },
		AimPOV = { RightShoulder = A(1.5, 0, -0.2), RightElbow = A(0.1), LeftShoulder = A(1.3, 0, 0.6), LeftElbow = A(0.35) },
		Aim = { RightShoulder = A(1.5, 0, -0.12), RightElbow = A(0.08), LeftShoulder = A(1.4, 0, 0.55), LeftElbow = A(0.35) },
		WindUp = { RightShoulder = A(0.6, 0, -0.25), RightElbow = A(0.9), LeftShoulder = A(0.4, 0, 0.3), LeftElbow = A(0.8),
			RightHip = A(-0.45), RightKnee = A(-1.0), Waist = A(-0.12) },
		Kick = { RightShoulder = A(0.3, 0, -0.5), RightElbow = A(0.9), LeftShoulder = A(0.2, 0, 0.6), LeftElbow = A(0.5),
			RightHip = A(1.45), RightKnee = A(-0.1), LeftKnee = A(-0.25), Waist = A(0.28) },
		Crouch = { RightHip = A(1.3), LeftHip = A(1.15, 0, -0.1), RightKnee = A(-2.2), LeftKnee = A(-2.0), Waist = A(-0.3),
			RightShoulder = A(1.1, 0, -0.2), RightElbow = A(0.6), LeftShoulder = A(1.0, 0, 0.5), LeftElbow = A(0.7) },
		Dead = { RightShoulder = A(0.1, 0, 0.5), LeftShoulder = A(0.05, 0, -0.45),
			LeftHip = A(0.45, 0, 0.15), RightKnee = A(-0.25), LeftKnee = A(-0.6), Neck = A(0.15, 0.75, 0), Waist = A(0, 0.15, 0) },
		Wounded = { RightShoulder = A(1.7, 0, -0.35), RightElbow = A(0.8), LeftShoulder = A(2.0, 0, 0.8), RightKnee = A(-0.9), LeftHip = A(0.6), LeftKnee = A(-0.5), Neck = A(-0.45, 0.3) },

		RackA = { RightShoulder = A(0.9, 0, -0.05), RightElbow = A(1.15), LeftShoulder = A(1.15, 0, 0.4), LeftElbow = A(1.2), Neck = A(-0.85, 0.15), Waist = A(-0.3, 0.08) },
		RackB = { RightShoulder = A(0.85, 0, 0.1), RightElbow = A(1.2), LeftShoulder = A(0.7, 0, 0.1), LeftElbow = A(1.9), Neck = A(-0.8, -0.15), Waist = A(-0.25, -0.08) },
	}

	for name, actor in actors do
		actor.Lag = if name == "You" then 0 else math.random() * 0.14
		actor.Seed = math.random() * 50
		actor.Vel = Vector3.zero
		actor.Duck, actor.DuckVel, actor.DuckWant = 0, 0, 0
		actor.Phase, actor.Stride = 0, 0
		for _, j in actor.Joints do j.Vel = Vector3.zero end
	end
	local function Pose(name, pose)
		if name == "You" and pose == "Aim" then pose = "AimPOV" end
		local actor = actors[name]
		local function Apply()
			for jointName, j in actor.Joints do j.Want = POSES[pose][jointName] or Vector3.zero end
		end
		if actor.Lag > 0 then task.delay(actor.Lag, Apply) else Apply() end
	end
	local function SetJoint(name, joint, angles) actors[name].Joints[joint].Want = angles end
	local function Duck(name, amount) actors[name].DuckWant = amount end



	local function Keys(name, list)
		local actor = actors[name]
		for _, k in list do
			local pos = V(k[2], k[3], actor.Height + (k[6] or 0))
			local face = Vector3.new(k[4], 0, k[5]).Unit
			table.insert(actor.Keys, { T = k[1], CF = CFrame.lookAt(pos, pos + face) })
		end
	end
	Keys("Lead", { { 0, 0, 2.65, 0.25, 1 }, { 1.95, 0, 2.65, 0.25, 1 }, { 2.6, 0, 2.65, 0, -1 }, { 5.45, 0, 2.65, 0, -1 }, { 6.1, 0, -2.5, 0, -1 }, { 10.6, -0.3, -24.5, 0, -1 }, { 11.7, -2.1, -28.4, -0.45, -1 }, { 12.8, -2.1, -28.4, -0.45, -1 }, { 13.3, -1.9, -28.4, 0.4, -1 }, { 13.9, -1.9, -28.4, 0.4, -1 }, { 14.5, -2.0, -26.2, 1, -0.7 },
		{ 15.3, -2.0, -26.2, 1, -0.7 }, { 15.8, -1.9, -28.4, 1, -0.7 }, { 18.6, -1.9, -28.4, 1, -0.7 }, { 19.5, -1.6, -32.6, 0.3, -1 }, { 20.4, -1.2, -34.8, 0.5, -1 }, { 21.4, -0.6, -35.6, 0.7, -0.7 } })
	Keys("You", { { 0, 1.3, 7.6, -0.15, -1 }, { 5.9, 1.3, 7.6, -0.15, -1 }, { 6.6, 0.0, 1.0, 0, -1 }, { 8.0, 0.2, -8, 0, -1 }, { 9.1, 1.0, -13.7, 0, -1 }, { 10.35, 1.0, -13.9, 0, -1 },
		{ 11.3, 0.5, -22.6, 0, -1 }, { 12.2, 1.2, -28.2, 0, -1 }, { 12.9, 2.3, -31.6, 0, -1 }, { 13.65, 2.3, -31.6, 0, -1 },
		{ 16.3, 0.2, -31.0, 0, -1 }, { 18.4, 0.2, -31.0, 0, -1 }, { 19.6, 4.6, -34.0, 0, -1 }, { 20.6, 6.2, -38.0, 0, -1 }, { 21.2, 8.0, -38.0, 1, 0 }, { 23, 8.0, -38.0, 1, 0 } })
	Keys("Second", { { 0, -3.3, 1.7, 1, -0.5 }, { 1.1, -3.3, 1.7, 0.5, -1 }, { 2.8, -3.0, 1.45, 1, -0.6 }, { 4.3, -3.15, 1.6, 0.7, -1 }, { 5.7, -2.9, 1.35, 1, -0.5 }, { 6.9, -1.2, -1.0, 0, -1 }, { 12.0, -1.4, -24.0, 0, -1 }, { 23, -1.4, -24.0, 0.3, -1 } })
	Keys("Third", { { 0, -5, 3.8, -0.3, 1 }, { 1.5, -4.7, 3.5, 1, -1.3 }, { 3.1, -4.5, 3.2, 0.6, -1 }, { 4.7, -4.8, 3.6, 1, -0.7 }, { 6.4, -4.6, 3.3, 1, -1 }, { 7.9, 0.4, -0.5, 0, -1 }, { 12.4, 0.4, -22.5, 0, -1 }, { 19.4, 0.4, -22.5, 0, -1 },
		{ 21.2, -3, -33, -0.6, -1 }, { 23, -3, -33, -0.6, -1 } })
	Keys("Fourth", { { 0, 3.8, 4.4, -0.6, -1 }, { 6.5, 3.8, 4.4, -0.6, -1 }, { 7.0, -0.1, 2.6, 0, -1 }, { 7.4, -0.1, -1.5, 0, -1 }, { 7.9, 0.6, -5.6, 0.5, -1 },
		{ 8.4, 5.2, -6.2, 1, 0 }, { 23, 5.2, -6.2, 1, 0 } })

	Keys("RivalC", { { 0, 11.5, -37.6, -0.6, 1 } })

	Keys("RivalA", { { 0, 7.0, -15.2, -1, 0.05 } })
	Keys("RivalB", { { 0, -12.3, -50.3, 1, -0.2 }, { 14.5, -12.3, -50.3, 1, -0.2 }, { 15.0, -6.5, -46.8, 0.37, 0.93 } })

	for _, name in { "Second", "Third", "Fourth" } do Pose(name, "Ready") end
	Pose("Lead", "Low")
	Pose("You", "Low")
	Pose("RivalC", "Crouch")
	Pose("RivalA", "Crouch")
	Pose("RivalB", "Crouch")
	actors.RivalA.Duck, actors.RivalA.DuckWant = -1.6, -1.6
	actors.RivalB.Duck, actors.RivalB.DuckWant = -2.0, -2.0
	actors.RivalC.Duck, actors.RivalC.DuckWant = -2.0, -2.0



	local aimLock = nil
	local nod, nodWant = 0, 0
	local gunLower, gunLowerWant = 1, 1
	local LOOKS = {
		{ 0, function() return actors.Lead.Model.Head.Position end, 4, 0, 70 },
		{ 2.4, V(0.2, -1, 4.3), 3 },
		{ 5.4, V(0.4, -12, 4.4), 4, 0, 74 },
		{ 6.6, V(0.5, -30, 4.3), 3.5 },
		{ 7.6, V(6, -6, 3.8), 4.5, -0.03 },
		{ 8.3, V(0.4, -30, 4.3), 4 },
		{ 8.7, V(-4.5, -14, 8), 3.2, 0.02 },
		{ 9.1, function() return actors.RivalA.Root.Position + Vector3.new(0, 0.9, 0) end, 8, -0.03 },
		{ 10.2, V(0.6, -36, 4.4), 3, 0, 66 },
		{ 12.3, V(-9, -41, 3.4), 2.4, 0.02, 66 },
		{ 13.15, V(6, -37, 4.2), 3.2 },
		{ 13.45, V(11.5, -37.4, 5.4), 9, 0, 76 },
		{ 13.75, V(4, -33, 5), 6, -0.08, 78 },
		{ 14.4, V(4.5, -33, 4.4), 3, -0.04 },
		{ 14.55, function() return actors.RivalB.Root.Position + Vector3.new(0, 0.8, 0) end, 6, 0.02, 70 },
		{ 15.6, V(4.5, -33, 4.4), 4, -0.04 },
		{ 16.15, V(11.2, -35.6, 4.2), 7, 0.05, 62 },
		{ 16.75, function() return actors.RivalC.Root.Position + Vector3.new(0, 0.9, 0) end, 9, 0.03, 62 },
		{ 17.5, V(11.8, -38.5, 1.5), 3, 0, 70 },
		{ 18.6, V(9, -38, 2.5), 2.5, 0, 68 },
		{ 20.6, function() return actors.RivalC.Model.UpperTorso.Position end, 2.6, 0, 60 },
		{ 21.2, function() return actors.RivalC.Model.Head.Position end, 5, 0, 50 },
		{ 22.55, function() return actors.RivalC.Model.UpperTorso.Position end, 6, 0, 58 },
		{ 23.15, function() return actors.RivalC.Model.Head.Position end, 9, 0, 58 },
	}


	local recoil, recoilVel = Vector2.zero, Vector2.zero
	local ads, adsVel, adsWant = 0, 0, 0
	local shake, action, fovKick, fovWant = 0, 0, 0, 70


	local function Emit(position, color, count, speed, lightColor)
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = position
		attachment.Parent = workspace.Terrain
		local p = Instance.new("ParticleEmitter")
		p.Texture = "rbxasset://textures/particles/smoke_main.dds"
		p.Color = ColorSequence.new(color)
		p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1.1) })
		p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		p.Lifetime = NumberRange.new(0.35, 0.9)
		p.Speed = NumberRange.new(speed * 0.15, speed * 0.35)
		p.Drag = 4
		p.SpreadAngle = Vector2.new(180, 180)
		p.Acceleration = Vector3.new(0, 0.8, 0)
		p.Rotation = NumberRange.new(0, 360)
		p.LightInfluence = 1
		p.Enabled = false
		p.Parent = attachment
		p:Emit(math.ceil(count * 0.6))
		if lightColor then
			local light = Instance.new("PointLight")
			light.Color = lightColor
			light.Brightness = 2.5
			light.Range = 16
			light.Parent = attachment
			task.delay(0.05, function() light:Destroy() end)
		end
		task.delay(2, function() attachment:Destroy() end)
		return attachment
	end
	local function SoundAt(position, id, volume, speed, skip)
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = position
		attachment.Parent = workspace.Terrain
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = math.min(volume * 0.5, 0.9)
		sound.PlaybackSpeed = speed or (0.95 + math.random() * 0.1)
		sound.RollOffMinDistance = 20
		sound.Parent = attachment
		sound.TimePosition = skip or 0
		sound:Play()
		task.delay(4, function() attachment:Destroy() end)
	end


	local wallParams = RaycastParams.new()
	wallParams.FilterType = Enum.RaycastFilterType.Include
	wallParams.FilterDescendantsInstances = { scene:FindFirstChild("Set") }


	local function BulletSmoke(from, to)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.WorldPosition, a1.WorldPosition = from, to
		a0.Parent, a1.Parent = workspace.Terrain, workspace.Terrain
		local trail = Instance.new("Beam")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Texture = "rbxasset://textures/particles/smoke_main.dds"
		trail.TextureMode = Enum.TextureMode.Stretch
		trail.Width0, trail.Width1 = 0.1, 0.3
		trail.FaceCamera = true
		trail.LightInfluence = 1
		trail.Color = ColorSequence.new(Color3.fromRGB(200, 196, 190))
		trail.Transparency = NumberSequence.new(0.55)
		trail.Parent = a0
		task.spawn(function()
			for i = 1, 15 do
				task.wait(0.06)
				trail.Transparency = NumberSequence.new(0.55 + 0.45 * i / 15)
			end
		end)
		local wisp = Instance.new("ParticleEmitter")
		wisp.Texture = "rbxasset://textures/particles/smoke_main.dds"
		wisp.Color = ColorSequence.new(Color3.fromRGB(185, 182, 176))
		wisp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1.4) })
		wisp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		wisp.Lifetime = NumberRange.new(1.4, 2.4)
		wisp.Speed = NumberRange.new(0.3, 0.8)
		wisp.SpreadAngle = Vector2.new(40, 40)
		wisp.Acceleration = Vector3.new(0, 1.2, 0)
		wisp.Drag = 1
		wisp.Rotation = NumberRange.new(0, 360)
		wisp.RotSpeed = NumberRange.new(-30, 30)
		wisp.LightInfluence = 1
		wisp.Enabled = false
		wisp.Parent = a0
		wisp:Emit(4)
		task.delay(2.6, function() a0:Destroy() a1:Destroy() end)
	end


	local function BulletHole(position, normal)
		local size = 0.34 + math.random() * 0.12
		local holder = Instance.new("Part")
		holder.Size = Vector3.new(size, size, 0.02)
		holder.Transparency = 1
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = true, false, false, false, false
		holder.CFrame = CFrame.lookAt(position + normal * 0.012, position + normal * 2) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
		New("Decal", { Texture = BULLET_HOLE, Face = Enum.NormalId.Front, Parent = holder })
		holder.Parent = effects
	end


	local function ClothHole(part, position, normal)
		if part.Name == "Head" or part:FindFirstAncestorWhichIsA("Accessory") then return end
		position += normal * 0.1
		local size = 0.42 + math.random() * 0.1
		local holder = Instance.new("Part")
		holder.Size = Vector3.new(size, size, 0.02)
		holder.Transparency = 1
		holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow, holder.Massless = false, false, false, false, true
		holder.Name = "ClothHole"
		holder.CFrame = CFrame.lookAt(position + normal * 0.03, position + normal * 2) * CFrame.Angles(0, 0, math.random() * math.pi * 2)

		New("Decal", { Texture = BULLET_HOLE, Color3 = Color3.fromRGB(150, 138, 120), Transparency = 0.35, Face = Enum.NormalId.Front, Parent = holder })
		local hole = Instance.new("Part")
		hole.Size = Vector3.new(size * 0.55, size * 0.55, 0.02)
		hole.Transparency = 1
		hole.CanCollide, hole.CanQuery, hole.CanTouch, hole.CastShadow, hole.Massless = false, false, false, false, true
		hole.CFrame = holder.CFrame * CFrame.new(0, 0, -0.005)
		New("Decal", { Texture = BULLET_HOLE, Color3 = Color3.fromRGB(20, 16, 15), Face = Enum.NormalId.Front, Parent = hole })
		New("WeldConstraint", { Part0 = holder, Part1 = hole, Parent = hole })
		hole.Parent = holder
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = part, holder
		weld.Parent = holder
		holder.Parent = part.Parent

		Emit(position, Color3.fromRGB(70, 66, 62), 4, 5)
	end


	local Shot

	local yourBangs, nextBang = {}, 0
	for i = 1, 6 do
		local bang = SHOT:Clone()
		bang.Volume = 0.8
		bang.Parent = SoundService
		yourBangs[i] = bang
	end


	local function Fire(name, target, nearMiss)
		local actor = actors[name]
		if name == "You" then Shot(name, target) return end
		nearMiss = nearMiss == "NearMiss"
		if nearMiss then
			local cam = Camera.CFrame
			target = cam.Position + cam.RightVector * 0.85 + cam.UpVector * 0.35
		end

		local flat = (target - actor.Root.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.1 then
			actor.Rot = CFrame.lookAt(Vector3.zero, flat).Rotation
			actor.AimUntil = os.clock() + 0.8
		end
		task.spawn(function()
			RunService.RenderStepped:Wait()
			RunService.RenderStepped:Wait()
			Shot(name, target, nearMiss)
		end)
	end


	local function Jerk(hitPart, dir)
		for _, a in actors do
			if a.Model:IsAncestorOf(hitPart) then
				local d = a.Root.CFrame:VectorToObjectSpace(dir)
				local back = if d.Z > 0 then 1 else -1
				local twist = -d.X * 5 + (math.random() - 0.5) * 3
				local function Kick(joint, v) local j = a.Joints[joint] if j then j.Vel += v end end
				Kick("Waist", A(back * 9, twist, (math.random() - 0.5) * 4))
				Kick("Neck", A(back * 12, twist * 1.5, (math.random() - 0.5) * 6))
				Kick("RightShoulder", A((math.random() - 0.3) * 14, 0, (math.random() - 0.5) * 8))
				Kick("LeftShoulder", A((math.random() - 0.3) * 14, 0, (math.random() - 0.5) * 8))
				if a.Pos then a.Pos += dir * Vector3.new(1, 0, 1) * 0.12 end
				return
			end
		end
	end
	function Shot(name, target, nearMiss)
		local actor = actors[name]
		local muzzle = if actor.Muzzle then actor.Muzzle.Position else actor.Root.Position + actor.Root.CFrame.LookVector * 2

		local gun = actor.Model:FindFirstChild("Pistol")
		local slidePart = gun and gun:FindFirstChild("Slide")
		if slidePart and slidePart:IsA("BasePart") and actor.Muzzle and not nearMiss then
			local forward = slidePart.CFrame.LookVector
			if (actor.Muzzle.Position - slidePart.Position):Dot(forward) < 0 then forward = -forward end
			target = muzzle + forward * (target - muzzle).Magnitude
		end
		Emit(muzzle, Color3.fromRGB(170, 165, 158), 6, 8, Color3.fromRGB(255, 180, 90))

		local dir = (target - muzzle).Unit
		local blocked = workspace:Raycast(muzzle, target - muzzle + dir * 40, wallParams)
		if nearMiss then

			local past = target + dir * 0.5
			blocked = workspace:Raycast(past, dir * 40, wallParams)
		end

		local bodies = {}

		for other, a in actors do
			if other ~= name then
				for _, p in a.Model:GetChildren() do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then table.insert(bodies, p) end end
			end
		end
		local bodyParams = RaycastParams.new()
		bodyParams.FilterType = Enum.RaycastFilterType.Include
		bodyParams.FilterDescendantsInstances = bodies
		local body = not nearMiss and workspace:Raycast(muzzle, target - muzzle + dir * 1.5, bodyParams)
		if body and (not blocked or body.Distance < blocked.Distance) then
			target, blocked = body.Position, nil
			local hitPart, hitAt, hitNormal = body.Instance, body.Position, body.Normal
			task.delay(body.Distance / 900, function()
				ClothHole(hitPart, hitAt, hitNormal)
				Jerk(hitPart, dir)
			end)
		end
		if blocked then
			target = blocked.Position
			task.delay((target - muzzle).Magnitude / 900, function()
				BulletHole(blocked.Position, blocked.Normal)
			end)
		end
		local length = (target - muzzle).Magnitude
		BulletSmoke(muzzle, target)
		if gun then GunFX.StagedShot(gun, muzzle, target, name == "You") end

		local camPos = Camera.CFrame.Position
		local along = math.clamp((camPos - muzzle):Dot(dir), 0, length)
		local miss = (muzzle + dir * along - camPos).Magnitude
		if not nearMiss and name:sub(1, 5) == "Rival" and miss < 5 and along < length then
			task.delay(along / 900, function()
				SoundAt(muzzle + dir * along, "rbxassetid://" .. (if math.random() < 0.5 then "9114115640" else "9114115733"), 1.2 * (1 - miss / 6), 0.95 + math.random() * 0.1)
				shake = math.max(shake, 0.25 * (1 - miss / 5))
			end)
		end
		if nearMiss then

			task.delay((target - muzzle).Magnitude / 900, function()
				SoundAt(Camera.CFrame.Position + Camera.CFrame.RightVector * 0.8, "rbxassetid://9114115640", 1.2, 1)
				shake = math.max(shake, 0.35)
			end)
		end
		task.delay(length / 900, function()
			Emit(target, Color3.fromRGB(190, 180, 165), 10, 18)
		end)
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = muzzle
		attachment.Parent = workspace.Terrain
		if name == "You" then

			nextBang = nextBang % #yourBangs + 1
			local bang = yourBangs[nextBang]
			bang.PlaybackSpeed = 0.94 + math.random() * 0.1
			bang.TimePosition = bang.PlaybackRegion.Min
			bang:Play()
		else
			local bang = SHOT:Clone()
			bang.Volume = 0.6
			bang.PlaybackSpeed = 0.94 + math.random() * 0.1
			bang.RollOffMinDistance = 25
			bang.Parent = attachment
			bang:Play()
		end
		task.delay(4, function() attachment:Destroy() end)
		if math.random() < 0.6 then
			task.delay(0.35 + math.random() * 0.2, function() SoundAt(muzzle - Vector3.new(0, 4, 0), CASINGS, if name == "You" then 0.35 else 0.18) end)
		end
		if name == "You" then
			recoilVel += Vector2.new(2.4, (math.random() - 0.5) * 0.9)
			fovKick = 2.5
			shake = math.max(shake, 0.2)
			action = 1
		elseif (target - Camera.CFrame.Position).Magnitude < 7 then
			shake = math.max(shake, 0.6)
			action = 1
		end
	end
	local function Chest(name) return actors[name].Root.Position + Vector3.new(0, 0.9, 0) end


	local function Drop(name, back, face)
		local actor = actors[name]

		local torso = actor.Model:FindFirstChild("UpperTorso")
		if torso then
			local marks = 0
			for _, d in actor.Model:GetDescendants() do if d.Name == "ClothHole" then marks += 1 end end
			local hitParams = RaycastParams.new()
			hitParams.FilterType = Enum.RaycastFilterType.Include
			hitParams.FilterDescendantsInstances = { torso }
			for i = marks + 1, 2 + math.random(0, 1) do
				local spot = torso.CFrame * CFrame.new((math.random() - 0.5) * 1.0, -0.15 + (math.random() - 0.5) * 0.6, -3)
				local hit = workspace:Raycast(spot.Position, -torso.CFrame.LookVector * 3, hitParams)
				if hit then ClothHole(hit.Instance, hit.Position, hit.Normal) end
			end
		end
		Pose(name, "Dead")
		local from = actor.Root.CFrame
		local base = if face then CFrame.lookAt(from.Position, from.Position + face) else from
		local flat = base * CFrame.new(0, 0, back) * CFrame.Angles(1.45, 0, 0)
		local to = CFrame.new(flat.Position.X, O.Y + 0.75, flat.Position.Z) * flat.Rotation
		actor.Fall = { Start = os.clock(), From = from, To = to }

		local gun = actor.Model:FindFirstChild("Pistol")
		if gun then
			local handle, slide = gun.Handle, gun.Slide
			local grip = gun:FindFirstChild("Grip", true)
			if grip then grip:Destroy() end
			gun.Parent = actor.Model.Parent
			handle.Anchored = true
			local spot = Vector3.new(to.Position.X - 0.6, O.Y + 0.14, to.Position.Z - 2.2)
			local rest = CFrame.new(spot) * CFrame.Angles(0, math.random() * 6.28, 0) * CFrame.Angles(0, 0, math.pi / 2)
				* slide.CFrame:ToObjectSpace(handle.CFrame)
			local start = handle.CFrame

			handle.CFrame = rest
			rest += spot - slide.Position
			handle.CFrame = start
			task.spawn(function()
				local t0 = os.clock()
				while gun.Parent do
					local a = math.min((os.clock() - t0) / 0.45, 1)
					handle.CFrame = start:Lerp(rest, a * a) + Vector3.new(0, math.sin(a * math.pi) * 0.8, 0)
					if a >= 1 then break end
					RunService.RenderStepped:Wait()
				end
				SoundAt(spot, BODY_FALL, 0.3, 1.9)
				SoundAt(spot, CASINGS, 0.4, 0.7)
			end)
		end
		Emit(actor.Root.Position + Vector3.new(0, 0.6, 0), Color3.fromRGB(160, 150, 140), 6, 6)
		task.delay(0.45, function() SoundAt(to.Position, BODY_FALL, 0.9) end)
	end


	local function Jam(name)
		local actor = actors[name]
		local handle = actor.Model.Pistol.Handle
		local motor = handle:FindFirstChild("Slide")
		local muzzle, slide = actor.Model.Pistol.Muzzle, actor.Model.Pistol.Slide
		local function SlideBack(amount)
			if not (motor and motor:IsA("Motor6D")) then return end
			local back = (slide.Position - muzzle.Position).Unit
			motor.Transform = CFrame.new((handle.CFrame * motor.C0):VectorToObjectSpace(back) * amount)
		end
		SoundAt(actor.Root.Position, CLICK_SOUND, 0.9, 1)
		SoundAt(actor.Root.Position, CLICK_SOUND, 0.8, 1.05)
		SlideBack(0.22)
		Duck(name, -0.45)
		task.spawn(function()
			local pull = false
			while not actor.Fall and actor.Root:IsDescendantOf(workspace) do
				pull = not pull
				actor.Lag = 0
				Pose(name, if pull then "RackB" else "RackA")
				SlideBack(if pull then 0.55 else 0.22)
				if pull then SoundAt(actor.Root.Position, RACK_SOUND, 0.75, 0.95 + math.random() * 0.2) end
				task.wait(if pull then 0.08 + math.random() * 0.03 else 0.1 + math.random() * 0.05)
			end
			SlideBack(0.22)
		end)
	end

	local door = set.Door
	local hinge = CFrame.new(V(-1.8, -0.5, 4.05))
	local doorAngle, doorWant, doorSpeed = 0, 0, 20
	local doorFallAt = nil

	local function Splinters(count, power)
		for i = 1, count do
			local piece = Instance.new("Part")
			piece.Size = Vector3.new(0.12 + math.random() * 0.2, 0.3 + math.random() * 1.2, 0.08 + math.random() * 0.12)
			if power < 1 then piece.Size *= 0.5 end
			piece.Color = if i % 3 == 0 then Color3.fromRGB(176, 140, 96) else door.Color
			piece.Material = Enum.Material.Wood
			piece.CFrame = CFrame.new(V(1.8, -0.5, 2 + math.random() * 5)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			piece.CanQuery = false
			piece.Parent = effects
			local velocity = Vector3.new(-4 + math.random() * 10, 4 + math.random() * 10, -(18 + math.random() * 22)) * power
			if power < 1 then velocity *= Vector3.new(1, 1, -1) end
			piece.AssemblyLinearVelocity = velocity
			piece.AssemblyAngularVelocity = Vector3.new(math.random() * 30, math.random() * 30, math.random() * 30)
		end
	end
	local function Kick(strength)
		SoundAt(V(0, -0.5, 4), KICK_THUD, 1.6 + strength * 1.6, 1.0 - strength * 0.25)
		SoundAt(V(0, -0.5, 4), KICK_SOUND, 1.2 + strength * 1.0, 0.95 - strength * 0.1, 0.24)
		SoundAt(V(0, -0.5, 4), DOOR_BUST, 0.8 + strength * 1.6, 1.08 - strength * 0.12)
		if strength > 0.9 then SoundAt(V(0, -0.5, 4), DOOR_SPLIT, 2.2, 0.95) end
		shake = math.max(shake, 0.25 + strength * 0.75)
		set.DoorDust.Dust:Emit(math.floor(4 + strength * 26))
		if strength < 0.9 then Splinters(math.floor(strength * 6), 0.4) end
	end

	scene.Parent = workspace


	local ui = New("ScreenGui", { Name = "Intro", IgnoreGuiInset = true, ClipToDeviceSafeArea = false, ResetOnSpawn = false, DisplayOrder = 95, Parent = PlayerGui })
	ScreenFlow.HoldHud("Intro", true, ui)
	for _, top in { true, false } do
		New("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 400, 0.08, 100),
			AnchorPoint = Vector2.new(0, if top then 0 else 1), Position = UDim2.new(0, -200, if top then 0 else 1, if top then -100 else 100), Parent = ui },
			{ New("UISizeConstraint", { MinSize = Vector2.new(0, 166) }) })
	end
	local caption = New("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, math.max(36, TvSize.Edge() + 12), 0.92, -20),
		Size = UDim2.fromOffset(500, 44), FontFace = BOLD, TextSize = 22, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom, TextTransparency = 1, Text = "", RichText = true, Parent = ui },
		{ New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 1 }) })
	local skip = New("TextButton", { Name = "Skip", Text = "Skip", FontFace = BOLD, TextSize = 16, TextColor3 = WHITE, AutoButtonColor = true, AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -math.max(28, TvSize.Edge() + 12), 1, -13), Size = UDim2.fromOffset(120, 40), ZIndex = 5, Parent = ui })
	UIStyle.Dress(skip, THEME.Panel)
	for _, object in { caption, skip } do TvSize.Grow(object) end
	local function Caption(text, seconds)
		caption.Text = text

		local stroke = caption:FindFirstChildOfClass("UIStroke")
		TweenService:Create(caption, TweenInfo.new(0.6), { TextTransparency = 0 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.6), { Transparency = 0.4 }):Play()
		task.delay(seconds, function()
			TweenService:Create(caption, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		end)
	end
	local siren = New("Sound", { SoundId = SIREN_SOUND, Volume = 0, Looped = true, Parent = SoundService })
	local music = New("Sound", { SoundId = MUSIC, Volume = 0, Looped = true, Parent = SoundService })
	local muffle = New("EqualizerSoundEffect", { HighGain = 0, MidGain = 0, LowGain = 0, Parent = music })
	local ambience = New("Sound", { SoundId = AMBIENCE, Volume = 0.5, Looped = true, Parent = SoundService })
	local running = New("Sound", { SoundId = RUNNING, Volume = 0, Looped = true, Parent = SoundService })
	local function Music(volume, high, mid, seconds)
		TweenService:Create(music, TweenInfo.new(seconds), { Volume = volume }):Play()
		TweenService:Create(muffle, TweenInfo.new(seconds), { HighGain = high, MidGain = mid }):Play()
	end
	local function Steps(on)
		if on then running:Play() end
		TweenService:Create(running, TweenInfo.new(0.4), { Volume = if on then 0.45 else 0 }):Play()
	end


	local toLoad = scene:GetDescendants()
	for _, s in { siren, music, ambience, running } do table.insert(toLoad, s) end
	for _, id in { SHOT_SOUND, KICK_SOUND, DOOR_BUST, DOOR_SPLIT, SMASH_SOUND, BODY_FALL, CASINGS, CLICK_SOUND, RACK_SOUND, KICK_THUD, DOOR_THUD, FLOOR_THUD } do
		local s = Instance.new("Sound") s.SoundId = id table.insert(toLoad, s)
	end
	local loaded = false
	task.spawn(function() pcall(ContentProvider.PreloadAsync, ContentProvider, toLoad) loaded = true end)
	local waitStart = os.clock()
	while not loaded and os.clock() - waitStart < 8 do task.wait(0.1) end
	WaitForSting()

	local savedClock, savedFov = Lighting.ClockTime, Camera.FieldOfView
	local savedReverb = SoundService.AmbientReverb
	SoundService.AmbientReverb = Enum.ReverbType.Room
	local savedAmbient, savedOutdoor, savedBrightness = Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness

	local function Night(t: number?)
		local outside = 1 - math.clamp(((t or 0) - 5.6) / 1.4, 0, 1)
		Lighting.ClockTime = 0.2
		Lighting.Brightness = 1.2
		Lighting.ColorShift_Top = Color3.new()
		Lighting.Ambient = Color3.fromRGB(104, 106, 126):Lerp(Color3.fromRGB(150, 148, 164), outside)
		Lighting.OutdoorAmbient = Color3.fromRGB(84, 90, 116):Lerp(Color3.fromRGB(130, 132, 152), outside)
	end
	Night()
	local nightHold = Lighting.Changed:Connect(function(property)
		if property == "ClockTime" and Lighting.ClockTime ~= 0.2 then Night() end
	end)


	local dof = New("DepthOfFieldEffect", { Name = "IntroDOF", FarIntensity = 0.15, NearIntensity = 0, InFocusRadius = 10, FocusDistance = 12, Parent = Lighting })
	local FILM: ScreenGrade.Look = { Contrast = 0.06, Saturation = -0.18, Tint = Color3.fromRGB(232, 238, 255) }
	ScreenGrade.Set("Intro", FILM, 1)
	ScreenGrade.Only("Intro")
	local bloom = New("BloomEffect", { Name = "IntroBloom", Intensity = 0.35, Size = 24, Threshold = 1.4, Parent = Lighting })
	music:Play()
	Music(0.3, -18, -6, 1.5)
	RunService.RenderStepped:Wait()
	Uncover(0.8)


	local skipped = false
	skip.Activated:Connect(function() skipped = true end)
	local playButton = New("TextButton", { Name = "Play", Text = "Play", FontFace = BOLD, TextSize = 24, AutoButtonColor = true, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromOffset(200, 54), ZIndex = 4, Parent = ui }, { New("UIScale", { Scale = TvSize.Window() }) })
	UIStyle.Dress(playButton, THEME.Button)
	playButton.MouseEnter:Connect(function() TweenService:Create(playButton.UIScale, TweenInfo.new(0.12), { Scale = 1.05 * TvSize.Window() }):Play() end)
	playButton.MouseLeave:Connect(function() TweenService:Create(playButton.UIScale, TweenInfo.new(0.12), { Scale = TvSize.Window() }):Play() end)
	local playPressed, playAt = false, nil
	local function PressPlay()
		if playPressed or not playButton.Parent then return end
		playPressed, playAt = true, os.clock()
		UISound.Play("Click")
		playButton:Destroy()
		ambience:Play()
		Music(0.45, 0, 0, 1.5)
	end
	playButton.Activated:Connect(PressPlay)

	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then playButton.Text = "Play [Enter]" end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then playButton.Text, skip.Text = "Play [A]", "Skip [B]" end
	local padConn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return then PressPlay()
		elseif input.KeyCode == Enum.KeyCode.ButtonB and not skipped then
			skipped = true
			if playButton.Parent then playButton:Destroy() end
		end
	end)
	ui.Destroying:Once(function() padConn:Disconnect() end)

	if RunService:IsStudio() and workspace:GetAttribute("StudioAutoPlay") then task.delay(1.5, PressPlay) end
	skip.Activated:Connect(function() if playButton.Parent then playButton:Destroy() end end)
	endIntro = function()
		skipped = true
		if playButton.Parent then playButton:Destroy() end
	end


	local function Kicks(t0, strength)
		return { t0 - 0.3, function() Pose("Lead", "WindUp") end }, { t0, function()
			Pose("Lead", "Kick")
			Kick(strength)
			task.delay(0.35, function() Pose("Lead", if strength > 0.9 then "Aim" else "Ready") end)
		end }
	end
	local EVENTS = {
		{ 0.3, function() Caption("<font size=\"14\" transparency=\"0.35\">WEST BRIMSDON</font>\n2:14 AM", 3) end },

		{ 0.3, function() SetJoint("Third", "Neck", A(0.05, -0.6)) end },
		{ 2.0, function() Pose("Lead", "Ready") end },
		{ 2.3, function() Pose("You", "Ready") gunLowerWant = 0 end },
		{ 1.2, function() SetJoint("Third", "Neck", A(0, 0)) end },

		{ 3.4, function() SetJoint("Second", "Neck", A(0.1, -0.7)) end },
		{ 3.95, function() SetJoint("Second", "Neck", A(0, 0)) end },
		{ 4.3, function() SetJoint("Third", "Neck", A(-0.35, 0.45)) end },
		{ 4.95, function() SetJoint("Third", "Neck", A(0.1, -0.3)) end },

		{ 1.5, function() SetJoint("Lead", "Neck", A(-0.6, 0)) end },
		{ 1.8, function() SetJoint("Lead", "Neck", A(0, 0)) end },
		{ 1.55, function() SetJoint("Second", "Neck", A(-0.35, 0.5)) end },
		{ 1.85, function() SetJoint("Second", "Neck", A(0, 0.5)) end },
		{ 2.3, function() SetJoint("Second", "Neck", A(0, 0)) end },
		{ 2.9, function() doorWant = 0.07 task.delay(0.15, function() doorWant = 0 end) end },
		{ 3.9, function() doorWant = 0.16 task.delay(0.18, function() doorWant = 0.06 end) end },
		{ 5.2, function()
			doorFallAt = 5.2
			Splinters(26, 1)
			SoundAt(V(0, -0.5, 4), DOOR_THUD, 1.8, 0.75)
			SoundAt(V(0, -1.5, 4), SMASH_SOUND, 1.4, 1.0, 0.3)
			task.delay(0.42, function()
				SoundAt(V(0, -2.5, 1), FLOOR_THUD, 1.5, 0.8, 0.1)
				shake = math.max(shake, 0.5)
			end)
		end },
		{ 5.35, function() for _, n in { "Second", "Third", "Fourth", "You" } do Pose(n, "Aim") end end },

		{ 5.8, function()
			Steps(true)
			Music(0.3, -14, -5, 1.2)
			TweenService:Create(ambience, TweenInfo.new(2), { Volume = 0.15 }):Play()
		end },


		{ 9.15, function() Duck("RivalA", 0) Pose("RivalA", "Aim") Music(0.5, 0, 0, 0.4) end },
		{ 9.3, function() Fire("RivalA", V(1.4, -14.8, 5.3), "NearMiss") end },
		{ 9.45, function() Jam("RivalA") aimLock = { Get = function() return Chest("RivalA") end, Until = 10.3 } end },
		{ 9.35, function() gunLowerWant = 1 end },

		{ 9.55, function() gunLowerWant = 0 end },
		{ 9.68, function() Fire("You", Chest("RivalA")) end },
		{ 9.78, function() adsWant = 1 end },
		{ 9.98, function() Fire("You", Chest("RivalA")) end },
		{ 10.14, function() Fire("You", Chest("RivalA")) end },
		{ 10.2, function() Drop("RivalA", 1.0) end },
		{ 10.45, function() adsWant = 0 end },
		{ 14.8, function() aimLock = { Get = function() return Chest("RivalB") end, Until = 15.12 } end },

		{ 15.12, function() aimLock = { Get = function() return Chest("RivalC") end, Until = 15.55 } end },
		{ 16.95, function() aimLock = { Get = function() return Chest("RivalC") end, Until = 17.45 } end },
		{ 23.0, function() aimLock = { Get = function() return actors.RivalC.Model.Head.Position end, Until = 23.35 } end },
		{ 10.6, function() Music(0.3, -14, -5, 1.2) end },
		{ 12.2, function() Steps(false) end },

		{ 14.45, function() Duck("RivalB", 0) Pose("RivalB", "Aim") end },
		{ 14.6, function() Duck("You", 0) end },
		{ 14.75, function() Pose("You", "Aim") adsWant = 1 end },
		{ 15.3, function() Fire("Third", Chest("RivalB")) end },
		{ 15.42, function() Fire("Third", Chest("RivalB")) end },
		{ 15.46, function() Drop("RivalB", 1.0) end },
		{ 15.55, function() Pose("You", "Ready") adsWant = 0 Duck("You", -0.9) end },

		{ 13.15, function() Duck("RivalC", 0) Pose("RivalC", "Aim") end },
		{ 13.45, function() Music(0.5, 0, 0, 0.4) action = 1 end },
		{ 13.55, function() Fire("RivalC", V(2.4, -29.4, 5.6), true) end },
		{ 13.7, function() Pose("You", "Ready") Duck("You", -0.9) end },
		{ 13.75, function() Fire("RivalC", V(3.1, -30.1, 4.4), true) end },
		{ 13.9, function() Fire("RivalC", V(0.9, -28.6, 3.8)) end },
		{ 13.8, function() Fire("Lead", V(11.2, -35.2, 4.6)) end },
		{ 13.92, function() Fire("Lead", V(12, -36.2, 5.2)) end },
		{ 14.15, function() Duck("RivalC", -2) Pose("RivalC", "Crouch") end },
		{ 14.75, function() Duck("RivalC", 0) Pose("RivalC", "Aim") end },
		{ 15.02, function() Fire("RivalC", V(3.1, -30.0, 4.8), "NearMiss") end },
		{ 15.32, function() Fire("You", Chest("RivalC")) end },
		{ 15.42, function() Fire("You", Chest("RivalC")) end },
		{ 15.95, function() Fire("Lead", V(11, -35, 3.6)) end },
		{ 15.5, function() Duck("RivalC", -2) Pose("RivalC", "Crouch") end },

		{ 16.0, function() Duck("You", 0) end },
		{ 16.15, function() Pose("You", "Aim") adsWant = 1 end },
		{ 16.45, function() Fire("You", V(10.8, -35.0, 3.2), true) end },
		{ 16.65, function() Fire("You", V(11.8, -35, 3.0), true) end },
		{ 16.65, function() Duck("RivalC", 0) Pose("RivalC", "Aim") end },
		{ 17.0, function() Fire("RivalC", V(1.2, -29.5, 6.4)) end },
		{ 17.05, function() Fire("You", Chest("RivalC")) end },
		{ 17.25, function() Fire("You", Chest("RivalC")) end },
		{ 17.4, function() Fire("You", Chest("RivalC")) end },
		{ 17.45, function() Drop("RivalC", 0.6, Vector3.new(-1, 0, -0.15)) end },

		{ 17.6, function() Music(0.22, -35, -14, 0.3) end },
		{ 17.9, function() Pose("You", "Ready") Pose("Lead", "Ready") adsWant = 0 end },
		{ 18.4, function() Steps(true) Music(0.38, -12, -4, 2.5) end },
		{ 20.8, function() Steps(false) end },

		{ 20.9, function() SetJoint("RivalC", "Neck", A(-0.9, 0, 0)) end },
		{ 21.45, function() SetJoint("RivalC", "Neck", A(-0.9, 0.4, 0)) end },
		{ 21.75, function() SetJoint("RivalC", "Neck", A(-0.9, -0.4, 0)) end },
		{ 22.05, function() SetJoint("RivalC", "Neck", A(-0.9, 0.38, 0)) end },
		{ 22.35, function() SetJoint("RivalC", "Neck", A(-0.9, -0.38, 0)) end },
		{ 22.6, function() SetJoint("RivalC", "Neck", A(-0.9, 0, 0)) end },
		{ 22.65, function() Pose("You", "Aim") adsWant = 1 end },
		{ 23.32, function()
			SetJoint("RivalC", "Neck", A(0.1, 0.7, 0))
		end },

		{ 23.3, function()
			Fire("You", actors.RivalC.Model.Head.Position)

			local tail = SHOT:Clone()
			tail.Volume, tail.PlaybackSpeed = 0.8, 0.88
			local echo = Instance.new("ReverbSoundEffect")
			echo.DecayTime, echo.Density, echo.WetLevel, echo.DryLevel = 4, 1, 0, -4
			echo.Parent = tail
			tail.Parent = SoundService
			tail:Play()
			local ring = Instance.new("Sound")
			ring.SoundId, ring.Volume, ring.Looped = EAR_RING, 0, true
			ring.Parent = SoundService
			ring:Play()
			TweenService:Create(ring, TweenInfo.new(0.25), { Volume = 0.1 }):Play()
			task.delay(1.2, function()
				TweenService:Create(ring, TweenInfo.new(7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
			end)
			task.delay(9, function() tail:Destroy() ring:Destroy() end)
			task.delay(0.07, function()
				ScreenFlow.SetBlack(true)
				music:Stop()
				ambience.Volume, running.Volume = 0, 0
			end)
		end },
	}
	for _, e in { Kicks(2.9, 0.3) } do table.insert(EVENTS, e) end
	for _, e in { Kicks(3.9, 0.6) } do table.insert(EVENTS, e) end
	for _, e in { Kicks(5.15, 1) } do table.insert(EVENTS, e) end
	local END = 23.6


	local function Spring(pos, vel, want, w, damping, dt)
		vel += ((want - pos) * (w * w) - vel * (2 * damping * w)) * dt
		return pos + vel * dt, vel
	end

	local CREW = { "Lead", "Second", "Third", "Fourth", "You" }

	local gunTuck = 0
	local started = os.clock()
	local last = started
	local fired = {}
	local eyeOffset = Vector3.new(0, eyeHeight, 0)

	local yourGun = you.Model.Pistol



	local SIGHT_X, SIGHT_Y, SIGHT_Z, SIGHT_PITCH = 0, -0.13, -1.3, 0.062
	local function SightFrame()
		local slide = yourGun.Slide
		local forward, up = slide.CFrame.LookVector, slide.CFrame.UpVector
		if (yourGun.Muzzle.Position - slide.Position):Dot(forward) < 0 then forward = -forward end
		if (slide.Position - yourGun.Magazine.Position):Dot(up) < 0 then up = -up end
		return CFrame.lookAt(slide.Position, slide.Position + forward, up)
	end
	local look = (V(0.2, -1, 4.2) - (you.Keys[1].CF.Position + eyeOffset)).Unit
	local lookVel = Vector3.zero
	local roll, rollVel = 0, 0
	local autoDuck, autoDuckVel, lastYouPos = 0, 0, nil
	local fov, fovVel = 70, 0
	local focus = 12
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { you.Model, effects }
	Camera.CameraType = Enum.CameraType.Scriptable
	if not skipped then task.spawn(ScreenFlow.Fade, false, 1.4) end
	while not skipped do
		RunService.RenderStepped:Wait()
		local now = os.clock()
		if not playPressed then started = now end
		local pause = RunService:IsStudio() and workspace:GetAttribute("IntroPause")
		if pause then started = now - pause end
		local t, dt = now - started, math.min(now - last, 1 / 20)
		last = now
		if t >= END then break end
		Night(t)


		for a = 1, #CREW - 1 do
			for b = a + 1, #CREW do
				local p, q = actors[CREW[a]], actors[CREW[b]]
				if p.Pos and q.Pos then
					local gap = (q.Pos - p.Pos) * Vector3.new(1, 0, 1)
					local d = gap.Magnitude
					local room = if CREW[b] == "You" then 3.2 else 2.1
					if d > 0.01 and d < room then
						local push = gap.Unit * (room - d)
						if CREW[b] == "You" then p.Pos -= push else p.Pos -= push / 2 q.Pos += push / 2 end
					end
				end
			end
		end


		for name, actor in actors do
			local target = actor.Keys[1].CF
			for i = 1, #actor.Keys - 1 do
				local k1, k2 = actor.Keys[i], actor.Keys[i + 1]
				if t >= k1.T and t < k2.T then
					target = k1.CF:Lerp(k2.CF, (t - k1.T) / (k2.T - k1.T))
					break
				elseif t >= k2.T then
					target = k2.CF
				end
			end

			local idle = if not playPressed then 1 elseif playAt then math.max(0, 1 - (now - playAt) / 0.8) else 0
			if idle > 0 and name ~= "You" and table.find(CREW, name) then
				local sd = actor.Seed or 0
				target = CFrame.new(target.Position + Vector3.new(math.sin(now * 0.45 + sd) * 0.35, 0, math.sin(now * 0.31 + sd * 2.3) * 0.25) * idle)
					* target.Rotation * CFrame.Angles(0, math.sin(now * 0.37 + sd * 1.7) * 0.22 * idle, 0)
			end
			if not actor.Pos then actor.Pos, actor.Rot = target.Position, target.Rotation end
			actor.Pos, actor.Vel = Spring(actor.Pos, actor.Vel, target.Position, if name == "You" then 4.5 else 5, 1, dt)
			if not (actor.AimUntil and now < actor.AimUntil) then
				actor.Rot = actor.Rot:Lerp(target.Rotation, 1 - math.exp(-dt * 4))
			end
			actor.Duck, actor.DuckVel = Spring(actor.Duck, actor.DuckVel, actor.DuckWant, 9, 0.85, dt)
			local speed = (actor.Vel * Vector3.new(1, 0, 1)).Magnitude
			local stride = math.clamp(speed / 6, 0, 1)
			actor.Phase += speed * dt / 3.1 * math.pi
			local swing = math.sin(actor.Phase) * stride
			local bob = -math.abs(math.cos(actor.Phase)) * 0.14 * stride
			local cf
			if actor.Fall then
				local a = math.clamp((now - actor.Fall.Start) / 0.5, 0, 1)
				cf = actor.Fall.From:Lerp(actor.Fall.To, a * a)
				stride, swing = 0, 0
			elseif name == "You" then
				local flat = Vector3.new(look.X, 0, look.Z)
				local pos = actor.Pos + Vector3.new(0, actor.Duck + bob, 0)
				cf = if flat.Magnitude > 0.01 then CFrame.lookAt(pos, pos + flat) else CFrame.new(pos) * actor.Rot
				cf *= CFrame.new(-0.6, 0, 0)

				ads, adsVel = Spring(ads, adsVel, adsWant, 9, 0.9, dt)
				if ads > 0.01 then
					local rel = actor.Root.CFrame:ToObjectSpace(SightFrame())

					local want = Camera.CFrame * CFrame.new(SIGHT_X, SIGHT_Y + recoil.X * 0.25, SIGHT_Z + recoil.X * 0.6) * CFrame.Angles(SIGHT_PITCH, 0, 0)
					cf = cf:Lerp(want * rel:Inverse(), math.min(ads, 1))
				end

				local eyePos = Camera.CFrame.Position
				local toMuzzle = yourGun.Muzzle.Position - eyePos
				local reach = toMuzzle.Magnitude + gunTuck * 0.2 + 0.35
				local alongGun = reach < 8 and workspace:Spherecast(eyePos, 0.42, toMuzzle.Unit * reach, wallParams)
				local ahead = workspace:Spherecast(eyePos, 0.45, look * 3.2, wallParams)
				local tuck = math.max(if alongGun then reach - alongGun.Distance else 0, if ahead then 3.2 - ahead.Distance else 0)
				gunTuck += (math.clamp(tuck, 0, 1.6) - gunTuck) * math.min(dt * 12, 1)

				if gunTuck > 0.01 then cf *= CFrame.new(0, -gunTuck * 0.95, gunTuck * 0.2) * CFrame.Angles(-gunTuck * 0.35, 0, 0) end
				gunLower += (gunLowerWant - gunLower) * math.min(dt * 10, 1)
				if gunLower > 0.01 then cf *= CFrame.new(0.3 * gunLower, -1.0 * gunLower, 0.2 * gunLower) * CFrame.Angles(-0.7 * gunLower, 0, 0) end
			else
				cf = CFrame.new(actor.Pos + Vector3.new(0, actor.Duck + bob, 0)) * actor.Rot
			end
			actor.Stride = stride
			actor.Model:PivotTo(cf)

			local seed = actor.Seed
			local life = if actor.Fall then 0 elseif name == "You" then 0.4 else 1
			for jointName, j in actor.Joints do
				j.Now, j.Vel = Spring(j.Now, j.Vel, j.Want, if name == "You" then 13 else 10, 0.72, dt)
				local angles = j.Now
				if stride > 0.05 then
					if jointName == "RightHip" then angles += A(swing * 0.75) end
					if jointName == "LeftHip" then angles += A(-swing * 0.75) end
					if jointName == "RightKnee" then angles += A(-math.max(-swing, 0) - 0.15 * stride) end
					if jointName == "LeftKnee" then angles += A(-math.max(swing, 0) - 0.15 * stride) end
					if jointName == "Waist" then angles += A(-0.08 * stride, swing * 0.1, 0) end
				end
				if jointName == "Waist" then
					angles += A(math.noise(t * 0.5, seed, 1) * 0.05, math.noise(t * 0.4, seed, 2) * 0.09, math.noise(t * 0.45, seed, 3) * 0.03) * life
				elseif jointName == "Neck" then
					angles += A(math.noise(t * 0.6, seed, 4) * 0.1, math.noise(t * 0.5, seed, 5) * 0.2, 0) * life
				elseif jointName == "RightShoulder" or jointName == "LeftShoulder" then
					angles += A(math.sin(t * 1.7 + seed) * 0.015 + math.noise(t * 0.8, seed, 6) * 0.03, 0, 0) * life
				end
				if name == "You" and (jointName == "RightShoulder" or jointName == "LeftShoulder") then

					angles += A(math.asin(math.clamp(look.Y, -1, 1)) + recoil.X * 1.2, -recoil.Y, 0)
				end
				j.Joint.Transform = CFrame.Angles(angles.X, angles.Y, angles.Z)
			end
		end


		for i, event in EVENTS do
			if not fired[i] and t >= event[1] then
				fired[i] = true
				task.spawn(event[2])
			end
		end


		doorAngle += (doorWant - doorAngle) * (1 - math.exp(-dt * doorSpeed))
		if doorFallAt and t >= doorFallAt then
			local a = math.min((t - doorFallAt) / 0.42, 1)
			local tip = math.pi / 2 * a * a - math.sin(math.min((t - doorFallAt - 0.42) / 0.25, 1) * math.pi) * 0.05 * (if a >= 1 then 1 else 0)
			local pivot = CFrame.new(V(0.075, -0.68 - 0.7 * a, 0.09))
			door.CFrame = pivot * CFrame.Angles(-tip, 0, 0) * CFrame.new(0, door.Size.Y / 2, door.Size.Z / 2)
		else
			door.CFrame = hinge * CFrame.Angles(0, doorAngle, 0) * CFrame.new(door.Size.X / 2, 0, 0)
		end
		set.TVScreen.Light.Brightness = 0.6 + math.noise(t * 3, 1) * 0.6


		local shot = LOOKS[1]
		for _, l in LOOKS do if t >= l[1] then shot = l end end
		local eye = you.Pos + eyeOffset + Vector3.new(0, you.Duck, 0) + Vector3.new(look.X, 0, look.Z) * 0.45


		local duckWant = 0
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local walking = lastYouPos ~= nil and ((you.Pos - lastYouPos) * Vector3.new(1, 0, 1)).Magnitude / math.max(dt, 1e-3) > 1.5
		lastYouPos = you.Pos
		local ahead = eye + flatLook * 0.6
		for other, a in actors do
			if walking and other ~= "You" and (a.Root.Position - eye).Magnitude < 6 then
				a.Parts = a.Parts or a.Model:GetDescendants()
				for _, part in a.Parts do
					if part:IsA("BasePart") and not part.Name:find("Torso") and part.Name ~= "Head" and part.Name ~= "HumanoidRootPart"
						and not part:FindFirstAncestorWhichIsA("Accessory")
						and (part.Name:find("Arm") or part.Name:find("Hand") or part:FindFirstAncestorWhichIsA("Tool"))
						and (part.Position - eye):Dot(flatLook) > 0 then
						local c, sz = part.CFrame, part.Size
						local half = Vector3.new(
							math.abs(c.RightVector.X) * sz.X + math.abs(c.UpVector.X) * sz.Y + math.abs(c.LookVector.X) * sz.Z,
							math.abs(c.RightVector.Y) * sz.X + math.abs(c.UpVector.Y) * sz.Y + math.abs(c.LookVector.Y) * sz.Z,
							math.abs(c.RightVector.Z) * sz.X + math.abs(c.UpVector.Z) * sz.Y + math.abs(c.LookVector.Z) * sz.Z) / 2
						for _, point in { eye, ahead } do
							local dx = math.max(math.abs(point.X - c.X) - half.X, 0)
							local dz = math.max(math.abs(point.Z - c.Z) - half.Z, 0)
							local bottom, top = c.Y - half.Y, c.Y + half.Y
							if dx * dx + dz * dz < 0.55 and top > eye.Y - 0.5 and bottom < eye.Y + 0.4 then
								duckWant = math.min(duckWant, math.max(bottom - 0.45 - eye.Y, -1.6))
							end
						end
					end
				end
			end
		end
		autoDuck, autoDuckVel = Spring(autoDuck, autoDuckVel, duckWant, 9, 1, dt)
		eye += Vector3.new(0, autoDuck, 0)
		local aimAt = if typeof(shot[2]) == "function" then shot[2]() else shot[2]
		local stiffness = shot[3]
		if aimLock and t < aimLock.Until then aimAt, stiffness = aimLock.Get(), 16 end
		look, lookVel = Spring(look, lookVel, (aimAt - eye).Unit, stiffness, 0.78, dt)
		look = look.Unit
		local right = look:Cross(Vector3.yAxis)
		right = if right.Magnitude > 0.01 then right.Unit else Vector3.xAxis
		roll, rollVel = Spring(roll, rollVel, (shot[4] or 0) - lookVel:Dot(right) * 0.035, 5, 0.9, dt)
		if shot[5] then fovWant = shot[5] end
		fov, fovVel = Spring(fov, fovVel, fovWant + fovKick, 2.6, 1, dt)
		fovKick = math.max(fovKick - dt * 10, 0)
		recoil, recoilVel = Spring(recoil, recoilVel, Vector2.zero, 13, 0.45, dt)
		action = math.max(action - dt * 0.25, 0)
		shake = math.max(shake - dt * 1.6, 0)

		local stride, phase = you.Stride, you.Phase
		local held = 1 + action * 1.6
		local pos = eye + Vector3.new(0, -math.abs(math.cos(phase)) * 0.16 * stride, 0) + right * (math.sin(phase) * 0.07 * stride)

		local u = (t - 1.0) / 0.55
		nod = if u > 0 and u < 1 then math.sin(math.pi * u) ^ 2 else 0
		local cam = CFrame.lookAt(pos, pos + look) * CFrame.Angles(-nod * 0.3, 0, 0)
			* CFrame.Angles((math.noise(t * 0.35, 11) * 0.012 + math.noise(t * 1.2, 12) * 0.004) * held,
				(math.noise(t * 0.3, 13) * 0.016 + math.noise(t * 1.1, 14) * 0.004) * held, 0)
			* CFrame.Angles(recoil.X, recoil.Y, roll + math.sin(phase) * 0.01 * stride + math.noise(t * 0.4, 15) * 0.008 * held)
		if shake > 0 then
			cam *= CFrame.Angles(math.noise(t * 17, 2) * shake * 0.05, math.noise(t * 17, 3) * shake * 0.05, math.noise(t * 17, 5) * shake * 0.025)
		end
		Camera.CameraType = Enum.CameraType.Scriptable
		Camera.FieldOfView = fov

		local final = cam * CFrame.new(0, 0, -0.25)
		local reach = final.Position - pos
		local into = workspace:Raycast(pos, reach + reach.Unit * 0.2, wallParams)
		local lens = if into then pos + reach.Unit * math.max(into.Distance - 0.2, 0) else final.Position
		Camera.CFrame = final.Rotation + lens


		local eye = Camera.CFrame.Position
		for other, a in actors do
			if other ~= "You" then
				a.Parts = a.Parts or a.Model:GetDescendants()
				local near = (a.Root.Position - eye).Magnitude < 6
				for _, part in a.Parts do
					if part:IsA("BasePart") then
						local hide = 0
						if near then
							local half = part.Size / 2
							local rel = part.CFrame:PointToObjectSpace(eye)
							local closest = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
							if (rel - closest).Magnitude < 0.3 then hide = 1 end
						end
						part.LocalTransparencyModifier = hide
					end
				end
			end
		end


		local hit = workspace:Raycast(cam.Position, cam.LookVector * 80, rayParams)
		local aimed = math.clamp((ads - 0.5) * 2, 0, 1)
		local want = if aimed > 0 then -SIGHT_Z + 0.9 else (if hit then hit.Distance else 60)
		focus += (want - focus) * (1 - math.exp(-dt * 5))
		dof.FocusDistance = focus
		dof.InFocusRadius = math.max(focus * 0.45, 5) * (1 - aimed) + 1.5 * aimed
		dof.FarIntensity = 0.15 - 0.09 * aimed
	end


	skip.Visible = false
	ReplicatedStorage.RemoteEvents.Character.IntroSeen:FireServer()
	task.delay(6, function() SoundService.AmbientReverb = savedReverb end)
	ScreenFlow.Fade(true, if skipped then 0.35 else 0.05)
	scene:Destroy()
	for _, bang in yourBangs do task.delay(6, function() bang:Destroy() end) end
	for _, effect in { dof, bloom } do effect:Destroy() end
	for _, s in { music, ambience, running } do TweenService:Create(s, TweenInfo.new(0.6), { Volume = 0 }):Play() end
	nightHold:Disconnect()
	Lighting.ClockTime = savedClock
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = savedAmbient, savedOutdoor, savedBrightness
	ScreenGrade.Only(nil)
	ScreenGrade.Set("Intro", FILM, 0)
	Camera.FieldOfView = savedFov
	for _, bar in ui:GetChildren() do
		if bar:IsA("Frame") then bar.Visible = false end
	end
	caption.AnchorPoint = Vector2.new(0.5, 0.5)
	caption.Position = UDim2.fromScale(0.5, 0.5)
	caption.TextXAlignment = Enum.TextXAlignment.Center
	caption.TextYAlignment = Enum.TextYAlignment.Center
	if not skipped then
		task.wait(0.9)
		siren:Play()
		TweenService:Create(siren, TweenInfo.new(1.4), { Volume = 0.7 }):Play()
		task.wait(1.2)
	end
	caption.FontFace, caption.TextSize, caption.Size = HEAVY, 44, UDim2.fromOffset(700, 90)
	Caption("Brimsdon Police\n<font size=\"18\" color=\"rgb(205,205,205)\">Central Booking</font>", 1.8)
	task.wait(2.6)
	TweenService:Create(siren, TweenInfo.new(0.8), { Volume = 0 }):Play()
	task.wait(0.6)
	for _, s in { siren, music, ambience, running } do s:Destroy() end
	ui:Destroy()
	endIntro = nil
end



local function PlayMenu()
	local centre = Vector3.new(-1096.5, 232.5, -476.8)
	local ui = New("ScreenGui", { Name = "MainMenu", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 95,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui })
	ScreenFlow.HoldHud("Menu", true, ui)



	New("Frame", { BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Parent = ui },
		{ New("UIGradient", { Rotation = -35, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.45, 0.85), NumberSequenceKeypoint.new(1, 1) }) }) })
	local column = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, math.max(56, TvSize.Edge() + 12), 1, -56),
		Size = UDim2.fromOffset(380, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = ui },
		{ New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom }) })
	TvSize.Grow(column)
	local title = Logo.Make({ Height = 64, Align = 0, Parent = column })
	title.LayoutOrder = 1
	local name = require(ReplicatedStorage:WaitForChild("ShownAs")).Name(Player)
	local GREETINGS = {
		"Welcome back " .. name .. ".", "Hi " .. name, "Wow " .. name .. ", you're back.", "Look who's back.", "Hi",
		"Try not to die " .. name .. ".",
	}
	local greeting = GREETINGS[math.random(#GREETINGS)]
	local sub = New("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(380, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = greeting, RichText = true,
		FontFace = MEDIUM, TextSize = 18, TextColor3 = Color3.fromRGB(205, 205, 205), TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, Parent = column })
	UIStyle.Outline(sub)

	local function Comma(n: number): string
		local text = tostring(math.floor(n))
		while true do
			local changed
			text, changed = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
			if changed == 0 then return text end
		end
	end

	local SHOW_TOP = 40
	local function TopPercent(rankAttribute: string, totalAttribute: string): (number?, number?, number?)
		local rank, total = Player:GetAttribute(rankAttribute), Player:GetAttribute(totalAttribute)
		if not (rank and total and rank > 0 and total > 0) then return nil end
		local top = math.max(1, math.ceil(rank / total * 100))
		if top > SHOW_TOP then return nil end
		return top, rank, total
	end
	local function ShowStreak()
		local lines = { greeting }
		local top, rank, total = TopPercent("MoneyRank", "MoneyEarners")
		if top then
			table.insert(lines, ('<font size="15" color="#E8BA48">Richest players: #%s of %s, top %d%%</font>'):format(Comma(rank), Comma(total), top))
		end
		local streak = Player:GetAttribute("LoginStreak")
		if streak then
			local text = ("Login streak: %d %s"):format(streak, if streak == 1 then "day" else "days")
			local streakTop = TopPercent("StreakRank", "StreakPlayers")
			if streakTop then text ..= (", top %d%%"):format(streakTop) end
			table.insert(lines, '<font size="15" color="#CFCFCF">' .. text .. "</font>")
		end
		sub.Text = table.concat(lines, "\n")
	end
	ShowStreak()

	for _, name in { "LoginStreak", "MoneyRank", "MoneyEarners", "StreakRank", "StreakPlayers" } do
		Player:GetAttributeChangedSignal(name):Connect(ShowStreak)
	end
	New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 14), LayoutOrder = 3, Parent = column })

	local play = New("TextButton", { Name = "Play", Text = "Play", FontFace = BOLD, TextSize = 22, AutoButtonColor = true,
		Size = UDim2.fromOffset(260, 52), LayoutOrder = 4, Parent = column })
	UIStyle.Dress(play, THEME.Button)
	play:SetAttribute("PadFirst", true)
	local row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(260, 44), LayoutOrder = 5, Parent = column },
		{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local function Secondary(text: string, order: number): TextButton
		local button = New("TextButton", { Name = text, Text = text, FontFace = BOLD, TextSize = 17, TextColor3 = WHITE, AutoButtonColor = true,
			Size = UDim2.fromOffset(126, 44), LayoutOrder = order, Parent = row })
		UIStyle.Dress(button, THEME.Panel)
		button.TextColor3 = WHITE
		UIStyle.Outline(button)
		return button
	end
	local settingsButton, creditsButton = Secondary("Settings", 1), Secondary("Credits", 2)

	local function OpenSettings()
		local settingsGui = PlayerGui:FindFirstChild("SettingsMenu")
		local open = Player:FindFirstChild("PlayerScripts") and Player.PlayerScripts:FindFirstChild("SettingsMenu")
		open = open and open:FindFirstChild("Open")
		if settingsGui and open then
			settingsGui.DisplayOrder = 120
			ScreenFlow.HoldHud("MenuSettings", true, settingsGui)
			settingsGui.Enabled = true
			open:Fire()
		end
	end
	settingsButton.Activated:Connect(OpenSettings)

	local openSettingsEvent = New("BindableEvent", { Name = "OpenSettings", Parent = ui })
	openSettingsEvent.Event:Connect(OpenSettings)

	local creditsShade = New("TextButton", { Name = "CreditsPanel", Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20,
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Parent = ui })
	local creditsBox = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 0),
		AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 21, Active = true, Parent = creditsShade },
		{ New("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }),
		  New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		  New("UISizeConstraint", { MaxSize = Vector2.new(400, 1000) }) })
	UIStyle.Dress(creditsBox, THEME.Panel)
	creditsBox.BackgroundTransparency = math.min(creditsBox.BackgroundTransparency, 0.15)
	local order = 0
	local linesIn: GuiObject = creditsBox
	local function Line(text: string, font: Font, size: number, color: Color3, gap: number?)
		order += 1
		if gap then
			New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(1, gap), LayoutOrder = order, ZIndex = 21, Parent = linesIn })
			order += 1
		end
		local label = New("TextLabel", { BackgroundTransparency = 1, Text = text, FontFace = font, TextSize = size, TextColor3 = color, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 21, Parent = linesIn })
		UIStyle.Outline(label)
	end
	Line("Credits", HEAVY, 28, WHITE)

	order += 1
	local names = New("ScrollingFrame", { Name = "Names", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4, LayoutOrder = order, ZIndex = 21, Parent = creditsBox },
		{ New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	linesIn = names
	TvSize.Grow(creditsBox)
	local function FitCredits()
		local room = creditsShade.AbsoluteSize.Y * (if TvSize.On() then 0.9 else 1) / TvSize.Window() - 190
		names.Size = UDim2.new(1, 0, 0, math.max(60, math.min(names.UIListLayout.AbsoluteContentSize.Y / TvSize.Inside(names), room)))
	end
	names.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(FitCredits)
	creditsShade:GetPropertyChangedSignal("AbsoluteSize"):Connect(FitCredits)
	for _, section in require(ReplicatedStorage:WaitForChild("Credits")) do
		Line(section[1], BOLD, 15, Color3.fromRGB(150, 150, 156), 10)
		for _, text in section[2] do Line(text, MEDIUM, 17, WHITE) end
	end
	FitCredits()
	order += 1
	New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 12), LayoutOrder = order, ZIndex = 21, Parent = creditsBox })
	order += 1
	local closeCredits = New("TextButton", { Name = "Close", Text = "Close", FontFace = BOLD, TextSize = 17, Size = UDim2.new(1, 0, 0, 44),
		LayoutOrder = order, ZIndex = 21, Parent = creditsBox })
	UIStyle.Dress(closeCredits, THEME.Button)
	creditsButton.Activated:Connect(function() creditsShade.Visible = true end)
	closeCredits.Activated:Connect(function() creditsShade.Visible = false end)
	creditsShade.Activated:Connect(function() creditsShade.Visible = false end)

	if Player:GetAttribute("VIP") then
		local SpawnPicker = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("SpawnPicker"))
		if UIStyle.Touch() then
			local open = New("TextButton", { Name = "Spawn", Text = "Spawn", FontFace = BOLD, TextSize = 17, Size = UDim2.fromOffset(260, 44), LayoutOrder = 6, Parent = column })
			UIStyle.Dress(open, THEME.Panel)
			open.TextColor3 = WHITE
			UIStyle.Outline(open)
			local sheet = SpawnPicker.Sheet(ui)
			open.Activated:Connect(sheet.Open)
		else
			SpawnPicker.Side(ui)
		end
	end
	if UIStyle.Touch() then
		local function Place() column.Position = UDim2.new(0, math.max(36, 12 - ui.AbsolutePosition.X), 1, -24) end
		ui:GetPropertyChangedSignal("AbsolutePosition"):Connect(Place)
		Place()
		title.Size = UDim2.fromOffset(math.floor(48 * Logo.ASPECT), 48)
	end





	local SHOT_DIRECTION = Vector3.new(math.cos(math.rad(330)), 0, math.sin(math.rad(330)))
	local side = SHOT_DIRECTION:Cross(Vector3.yAxis)
	local eyeBase = centre + SHOT_DIRECTION * 96 + Vector3.new(0, 16, 0)
	local target = centre + Vector3.new(0, 4, 0)
	local function Shot(t: number): CFrame
		return CFrame.lookAt(eyeBase + side * math.sin(t * 0.08) * 10, target + side * math.sin(t * 0.08 + 0.6) * 4)
	end
	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.CFrame = Shot(0)
	pcall(Player.RequestStreamAroundAsync, Player, centre + SHOT_DIRECTION * 60, 6)
	local loadStart = os.clock()
	repeat task.wait(0.1) until ContentProvider.RequestQueueSize < 8 or os.clock() - loadStart > 6
	local pressed = false
	WaitForSting()
	local clock = 0
	local orbiting = true
	task.spawn(function()
		while orbiting do
			clock += RunService.RenderStepped:Wait()
			if not orbiting then break end
			Camera.CameraType = Enum.CameraType.Scriptable
			Camera.CFrame = Shot(clock)
		end
	end)
	Uncover()

	local PadMenu = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadMenu"))
	PadMenu(creditsShade, "Visible", function() creditsShade.Visible = false end)
	ui:SetAttribute("OutlineOnKey", true)
	ui.Enabled = false
	PadMenu(ui, "Enabled")
	ui.Enabled = true

	local done = Instance.new("BindableEvent")
	local playConn = play.Activated:Connect(function() done:Fire(true) end)

	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then play.Text = "Play [Enter]" end
	local KeyMenu = require(ReplicatedStorage.Client.KeyMenu)
	local enterConn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.Return or KeyMenu.Open[#KeyMenu.Open] ~= ui then return end
		local picked = GuiService.SelectedObject
		if not picked then UISound.Play("Click") end
		if not picked or picked == play then done:Fire(true) end
	end)

	if RunService:IsStudio() and workspace:GetAttribute("StudioAutoPlay") then
		task.delay(1.5, function() if playConn.Connected then done:Fire(true) end end)
	end
	local menuConn = Player:GetAttributeChangedSignal("InMenu"):Connect(function()
		if not Player:GetAttribute("InMenu") then done:Fire(false) end
	end)
	local playing = done.Event:Wait()
	playConn:Disconnect()
	enterConn:Disconnect()
	menuConn:Disconnect()
	done:Destroy()
	if not playing then
		orbiting = false
		local settingsGui = PlayerGui:FindFirstChild("SettingsMenu")
		if settingsGui then settingsGui.DisplayOrder = 30 end
		ScreenFlow.HoldHud("MenuSettings", false, settingsGui)
		ui:Destroy()
		ScreenFlow.HoldHud("Menu", false)
		return false
	end
	pressed = true
	KeyMenu.Stop()
	orbiting = false
	Enter()
	return pressed
end



local run = 0
local introRunning = false

local function RunFlow(flow)
	run += 1
	local mine = run
	if flow == "Intro" then
		LoadingDone()
		if not Player:GetAttribute("IntroSeen") then
			introRunning = true
			local ok, err = pcall(PlayIntro)
			introRunning = false
			if not ok then
				warn("Intro failed:", err)
				ScreenGrade.Only(nil)
				ScreenGrade.Set("Intro", {}, 0)
			end
		end
		ScreenFlow.HoldHud("Intro", false)
		if run ~= mine then return end
		WaitForSting()
		Player:SetAttribute("IntroDone", true)
		Uncover()

		while Player:GetAttribute("InCreator") and run == mine do task.wait(0.2) end
		task.wait(0.8)
		if run ~= mine then return end
		ScreenFlow.HoldHud("JoinFlow", false)
	else
		LoadingDone()
		if flow == "Arrive" then WaitForSting() end
		local ok, err = pcall(if flow == "Arrive" then Enter else PlayMenu)
		if not ok then
			warn("Menu failed:", err)
			ReplicatedStorage.RemoteEvents.Character.MenuPlay:FireServer()
			Camera.CameraType = Enum.CameraType.Custom
			ScreenFlow.HoldHud("Menu", false)
		end
		if run ~= mine then return end
		Player:SetAttribute("IntroDone", true)
		Uncover()
		ScreenFlow.HoldHud("JoinFlow", false)
	end
end


ReplicatedStorage.RemoteEvents.Character:WaitForChild("ReplayFlow").OnClientEvent:Connect(function(newFlow)
	Player:SetAttribute("IntroDone", false)
	Cover()
	ScreenFlow.HoldHud("JoinFlow", true)
	run += 1
	local mine = run
	if endIntro then endIntro() end
	task.wait(0.5)
	while introRunning and run == mine do task.wait(0.1) end
	if run == mine then RunFlow(newFlow) end
end)


if workspace:GetAttribute("Learn") then
	Player:GetAttributeChangedSignal("Moving"):Connect(function()
		if not Player:GetAttribute("Moving") then return Uncover() end
		Cover(0.3)
		if not Player:GetAttribute("Moving") then return Uncover() end
		if cover then game:GetService("TeleportService"):SetTeleportGui(cover:Clone()) end
	end)
end

RunFlow(flow)
