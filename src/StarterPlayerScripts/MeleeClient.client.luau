



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local WarningText = require(ReplicatedStorage:WaitForChild("WarningText"))

local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))
local MeleePoses = require(ReplicatedStorage:WaitForChild("MeleePoses"))
local GunFX = require(ReplicatedStorage:WaitForChild("GunFX"))
local HitReactions = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HitReactions"))
local OnStick = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("OnStick"))
local Remotes = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Melee")
local Sounds = ReplicatedStorage:WaitForChild("MeleeSounds")
local LocalPlayer = Players.LocalPlayer

local IMPACT_PITCH = { Fist = 1, Wood = 1, Metal = 1, Blade = 1, Sledge = 0.8 }


local TAKES = {
	Fist = { [113853698376165] = 0.9, [113670234271181] = 1.3, [71854224710325] = 1, [113828106042161] = 1.2 },
	Wood = { [101826668505495] = 1, [124469494822166] = 0.8, [76385508400544] = 0.9 },
	Metal = { [104844730458462] = 0.75, [250697400] = 0.7, [295874021] = 0.75 },
	Blade = { [106008170401282] = 1.6, [139213819878771] = 1.5, [85078448367779] = 1.6, [7006581839] = 1, [72635265890146] = 0.9 },
	Sledge = { [90164219007232] = 0.9, [82235785832022] = 0.85, [106257713837844] = 0.8 },
	Whoosh = { [98173851396400] = 1, [131313522955355] = 1.3, [140192907374090] = 1.2, [72253292379684] = 1.5 },
}
for bank, takes in TAKES do
	local folder = Sounds:WaitForChild(bank)
	folder:ClearAllChildren()
	for id, volume in takes do
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. string.format("%d", id)
		sound.Volume = volume
		sound.Parent = folder
	end
end
task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({ Sounds }) end)

local BLOCK_SOUNDS = { Wood = 9120917250, Metal = 9116689868, Blade = 9119747138, Sledge = 9116689868 }

local pressedAt, charging = nil, false
local pressInput, pressFrom
local DRAG = 14
local readyAt, index = 0, 0
local EARLY_CLICK = 0.25
local waiting = false
local swingLength = 1
local blocking = false
local BlockRE = Remotes:WaitForChild("Block", 10)
local BlockedRE = Remotes:WaitForChild("Blocked", 10)

local function Held()
	local character = LocalPlayer.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local _, config = MeleeConfig.Of(tool)
	if not config then return nil end
	return character, tool, config
end

local function Busy(character)
	return character:GetAttribute("Downed") or character:GetAttribute("Carrying") or MeleeConfig.Grabbed(character)
end


local function Targets(character, reach, arc: number?)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return {} end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local found, list = {}, {}
	for _, part in workspace:GetPartBoundsInRadius(root.Position, reach.Range + 1, params) do
		local model = part:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and not found[model] then
			found[model] = true
			local targetRoot = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
			if targetRoot then
				local offset = targetRoot.Position - root.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local angle = if flat.Magnitude > 0.5 then math.deg(math.acos(math.clamp(root.CFrame.LookVector:Dot(flat.Unit), -1, 1))) else 0
				if angle <= (arc or reach.Arc) / 2 and offset.Magnitude <= reach.Range + 1 then
					table.insert(list, { Model = model, Root = targetRoot, Distance = offset.Magnitude })
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.Distance < b.Distance end)
	return list
end


local function Spot(position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.Position = position
	part.Parent = workspace
	Debris:AddItem(part, 3)
	return part
end
local function Play(sound: Sound, spot: BasePart, pitch: number, volume: number, low: number)
	sound.PlaybackSpeed = pitch * math.random(94, 106) / 100
	sound.Volume *= volume
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 6, 90
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = low, 0, -2
	eq.Parent = sound
	sound.Parent = spot
	sound:Play()
end
local function Take(bank: string): Sound
	local choices = Sounds[bank]:GetChildren()
	return choices[math.random(#choices)]:Clone()
end


local function Impact(position: Vector3, bank: string, heavy: boolean)
	if not Sounds:FindFirstChild(bank) then return end
	local spot = Spot(position)


	local low = if heavy then 3 else 0
	Play(Take(bank), spot, (IMPACT_PITCH[bank] or 1) * (if heavy then 0.93 else 1), if heavy then 1 else 0.7, low)
	if bank ~= "Fist" then Play(Take("Fist"), spot, 0.72, if heavy then 0.45 else 0.25, low) end
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(190, 180, 170))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, if heavy then 1.6 else 1) })
	dust.Lifetime = NumberRange.new(0.25, 0.4)
	dust.Speed = NumberRange.new(2, 4)
	dust.SpreadAngle = Vector2.new(60, 60)
	dust.Drag = 6
	dust.Enabled = false
	dust.Parent = spot
	dust:Emit(if heavy then 8 else 4)
end


local function BlockedBlow(position: Vector3, with: string, heavy: boolean, by: CFrame)
	local id = BLOCK_SOUNDS[with]
	if id then
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. id
		sound.Volume = 1
		Play(sound, Spot(position), if heavy then 0.85 else 1, if heavy then 0.9 else 0.7, 0)
	else
		Play(Take("Fist"), Spot(position), 0.85, if heavy then 0.4 else 0.25, 0)
	end
	if with == "Metal" or with == "Blade" then GunFX.Struck(position, -by.LookVector, Enum.Material.Metal, Color3.new(0.6, 0.6, 0.6), 0) end
end


local function Blow(config, heavy: boolean, index: number, move: string?)
	local style = config.Style or "Club"
	return if move == "Bash" then { Way = if config.Jab then Vector3.new(0, 0, -1) else Vector3.new(-0.8, 0, -0.6) } else MeleePoses.Attack(style, heavy, index, move), MeleePoses.Feel(style, move)
end
local HEAVY_KICK, HEAVY_STOP = 1.9, 1.5

local function React(target: Model, by: CFrame, attack, feel, heavy: boolean, blocked: boolean?)
	local degrees = feel.Hurt * (if heavy then 1.5 else 1) * (if blocked then 0.35 else 1)
	HitReactions.Add(target, by, attack.Way, degrees, feel.Stop * (if heavy then HEAVY_STOP else 1), attack.Fold and not blocked)
end



local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true
local WALL_NEAR = 60
local SHORT = 1.2

local function Machine(part: BasePart): Model?
	local around: Instance? = part.Parent
	while around and around ~= workspace do
		if around:GetAttribute("SmashIt") then return around :: Model end
		around = around.Parent
	end
	local model = part:FindFirstAncestorOfClass("Model")
	local status = model and model:GetAttribute("Status")
	return if status == "Ready" or status == "Empty" then model else nil
end
local function HitWall(character: Model, config, attack, heavy: boolean): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > WALL_NEAR then return nil end
	wallParams.FilterDescendantsInstances = { character, workspace:FindFirstChild("Temp") }
	local hit = workspace:Raycast(root.Position + Vector3.new(0, 0.5, 0), root.CFrame.LookVector * ((attack.Range or config.Range) - SHORT), wallParams)
	if not hit then return nil end
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then return nil end
	if character ~= LocalPlayer.Character and not attack.Range and Machine(hit.Instance) then return nil end
	GunFX.Struck(hit.Position, hit.Normal, hit.Material, hit.Instance.Color, if heavy then 1 else 0.4)
	local bank = attack.Sound or config.Sound
	if bank ~= "Blade" then Play(Take(bank), Spot(hit.Position), IMPACT_PITCH[bank] * 1.12, if heavy then 0.6 else 0.4, 0) end
	return hit.Instance
end

function MeleePoses.OnLanding(character: Model, tool: Tool, heavy: boolean, move: string?)
	local _, config = MeleeConfig.Of(tool)
	if move == "Grab" then return end
	HitWall(character, config, MeleeConfig.Attack(config, move or (if heavy then "Heavy" else "Light")), heavy)
end



local WALL_SHARE = 0.6
local KICK_IN, KICK_OUT = 0.03, 0.16

local kickAt, kickWay = -math.huge, Vector3.zero
local kicked = Vector3.zero


RunService:BindToRenderStep("MeleeKick", Enum.RenderPriority.Camera.Value + 2, function()
	local t = os.clock() - kickAt
	local share = if t < KICK_IN then t / KICK_IN else (1 - math.min((t - KICK_IN) / KICK_OUT, 1)) ^ 2
	local now = kickWay * share
	if now == kicked and now == Vector3.zero then return end
	local change = now - kicked
	kicked = now
	workspace.CurrentCamera.CFrame *= CFrame.Angles(change.X, change.Y, now.Z)
end)
local function Kick(way: Vector3, degrees: number)
	local size = math.rad(degrees) * CameraFeel.Share

	local room = math.max(math.asin(workspace.CurrentCamera.CFrame.LookVector.Y) + math.rad(80), 0)
	local side = -way.X
	kickAt = os.clock()
	kickWay = Vector3.new(-math.min(size * (1 - 0.6 * math.abs(way.X)), room), size * 0.7 * side, size * 0.5 * side)
end


local played = {}
local function PlayedAlready(target: Model?, by: Model?): boolean
	local now = os.clock()
	for i = #played, 1, -1 do
		if played[i].Until < now then table.remove(played, i) end
	end
	if not by or by ~= LocalPlayer.Character then return false end
	for i, blow in played do
		if blow.Target == target then
			table.remove(played, i)
			return true
		end
	end
	return false
end



local function Lands(character: Model, target: Model, root: BasePart, targetRoot: BasePart): boolean
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.MaxHealth == math.huge or target:FindFirstChildOfClass("ForceField") then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, target, workspace:FindFirstChild("Temp") }
	params.RespectCanCollide = true
	return workspace:Raycast(root.Position, targetRoot.Position - root.Position, params) == nil
end


local function Guards(target: Model, root: BasePart, targetRoot: BasePart): boolean
	local flat = (root.Position - targetRoot.Position) * Vector3.new(1, 0, 1)
	return target:GetAttribute("MeleeBlocking") == true and flat.Magnitude > 0.1
		and targetRoot.CFrame.LookVector:Dot(flat.Unit) >= math.cos(math.rad(MeleeConfig.BLOCK_ARC / 2))
end
local function GuardSound(target: Model): string
	local _, config = MeleeConfig.Of(target:FindFirstChildOfClass("Tool"))
	return config and config.Sound or "Fist"
end




local TURN_TIME = 0.1
local SEEN = math.cos(math.rad(75))
local function FaceSomebody(character: Model, reach)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Sit or not humanoid.AutoRotate then return end
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse or #Targets(character, reach) > 0 then return end
	wallParams.FilterDescendantsInstances = { character, workspace:FindFirstChild("Temp") }
	local ahead = workspace:Raycast(root.Position + Vector3.new(0, 0.5, 0), root.CFrame.LookVector * reach.Range, wallParams)
	if ahead and Machine(ahead.Instance) then return end
	local view = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	for _, target in Targets(character, reach, 360) do
		local flat = (target.Root.Position - root.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.5 and view.Magnitude > 0.1 and view.Unit:Dot(flat.Unit) >= SEEN and Lands(character, target.Model, root, target.Root) then
			local look = root.CFrame.LookVector
			local turn = math.atan2(look.Z * flat.X - look.X * flat.Z, look.X * flat.X + look.Z * flat.Z)
			local turned, started = 0, os.clock()
			while turned < 1 and root.Parent do
				local now = math.min((os.clock() - started + 1 / 60) / TURN_TIME, 1)
				root.CFrame = CFrame.Angles(0, turn * (now - turned), 0) * root.CFrame.Rotation + root.Position
				root.AssemblyAngularVelocity = Vector3.new(0, math.sign(turn) * 0.5, 0)
				turned = now
				if turned < 1 then RunService.PreSimulation:Wait() end
			end
			return
		end
	end
end

local grabAgain = 0
local Swing: (kind: string) -> ()
function Swing(kind)
	local character, tool, config = Held()
	if not character or Busy(character) then return end
	local now = workspace:GetServerTimeNow()
	if blocking then return end
	if now < readyAt then
		if kind == "Light" and not waiting and readyAt - now <= EARLY_CLICK then
			waiting = true
			task.delay(readyAt - now + 0.01, function()
				waiting = false
				local _, still = Held()
				if still == tool then Swing(kind) end
			end)
		end
		return
	end
	local attack = MeleeConfig.Attack(config, kind)
	if not attack or (kind == "Grab" and now < grabAgain) then return end
	if kind == "Bash" and (character:GetAttribute("ReloadingLocal") or character:GetAttribute("Skydiving")) then return end
	local stamina = character:FindFirstChild("StaminaValue")
	if stamina and stamina.Value < attack.Stamina then return end
	if stamina then stamina.Value -= attack.Stamina end
	if kind == "Light" then index = MeleeConfig.NextIndex(index, now - readyAt) end
	if kind == "Grab" then grabAgain = now + attack.Again end
	local scale = MeleeConfig.TimeScale(character)
	readyAt = now + MeleeConfig.Duration(attack, scale) + MeleeConfig.Cooldown(character:FindFirstChildOfClass("Humanoid"))
	swingLength = math.max(readyAt - now, 0.05)
	local move = if kind == "Light" or kind == "Heavy" then nil else kind
	local swing = { At = now, Heavy = kind == "Heavy", Move = move, Index = index }
	MeleePoses.Local[character] = swing
	if kind == "Bash" then character:SetAttribute("BashUntil", now + MeleeConfig.Duration(attack, scale)) end
	Remotes.Swing:FireServer(move or kind == "Heavy")

	local reach = if attack.Range then attack else config
	task.spawn(FaceSomebody, character, reach)
	task.delay(MeleeConfig.LandsAt(attack, scale), function()
		if character:FindFirstChildOfClass("Tool") ~= tool or Busy(character) then return end
		local root, bank, landed = character:FindFirstChild("HumanoidRootPart"), attack.Sound or config.Sound, false
		local blow, feel = Blow(config, swing.Heavy, swing.Index, move)
		for i, target in Targets(character, reach) do
			if i > reach.MaxTargets then break end
			Remotes.Hit:FireServer(target.Model)
			if kind ~= "Grab" and Lands(character, target.Model, root, target.Root) then
				landed = true
				local flat = (target.Root.Position - root.Position) * Vector3.new(1, 0, 1)
				local position = target.Root.Position + Vector3.new(0, 0.5, 0) - (if flat.Magnitude > 0.1 then flat.Unit * 0.8 else Vector3.zero)
				table.insert(played, { Target = target.Model, Until = os.clock() + 1 })
				local blocked = Guards(target.Model, root, target.Root)
				if blocked then BlockedBlow(position, GuardSound(target.Model), swing.Heavy, root.CFrame) else Impact(position, bank, swing.Heavy) end
				React(target.Model, root.CFrame, blow, feel, swing.Heavy, blocked)
			end
		end
		local share = 1
		if not landed then
			local wall = if kind ~= "Grab" and root then HitWall(character, config, attack, swing.Heavy) else nil
			if not wall then return end
			share = WALL_SHARE
			local machine = not move and Machine(wall)
			if machine then table.insert(played, { Target = machine, Until = os.clock() + 1 }) end
		end
		Kick(blow.Way, feel.Kick * share * (if swing.Heavy then HEAVY_KICK else 1))
		MeleePoses.Stop(character, swing.At, feel.Stop * share * (if swing.Heavy then HEAVY_STOP else 1))
	end)
end

local function SetCharging(on)
	local character = Held()
	if charging == on then return end
	charging = on
	if character then
		local swing = MeleePoses.Local[character]
		if on then
			MeleePoses.Local[character] = { Charging = workspace:GetServerTimeNow(), Index = index }
		elseif swing and swing.Charging and not swing.At then
			MeleePoses.Local[character] = nil
		end
	end
	Remotes.Charge:FireServer(on)
end

local function Press()
	local character, _, config = Held()
	if not character or config.Bash or Busy(character) then return end
	pressedAt = os.clock()
	task.delay(MeleeConfig.HEAVY_HOLD, function()
		if pressedAt and os.clock() - pressedAt >= MeleeConfig.HEAVY_HOLD - 0.01 then SetCharging(true) end
	end)
end

local function Release()
	if not pressedAt then return end
	local held = os.clock() - pressedAt
	pressedAt = nil
	local _, _, config = Held()
	if charging then
		SetCharging(false)
		if config and held >= config.Heavy.Charge then Swing("Heavy") end
	elseif config then
		Swing("Light")
	end
end


local function Attacks(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonR2
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not Attacks(input) or pressedAt then return end
	if input.UserInputType == Enum.UserInputType.Touch and OnStick(Vector2.new(input.Position.X, input.Position.Y)) then return end
	pressInput, pressFrom = input, input.Position
	Press()
end)
UserInputService.InputChanged:Connect(function(input)
	if input ~= pressInput or input.UserInputType ~= Enum.UserInputType.Touch or not pressedAt then return end
	if (input.Position - pressFrom).Magnitude > DRAG then
		pressedAt = nil
		if charging then SetCharging(false) end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if not Attacks(input) then return end

	if input.UserInputType == Enum.UserInputType.Touch and input ~= pressInput then return end
	Release()
end)


local function SetBlock(on: boolean)
	local character = LocalPlayer.Character
	if on then
		local _, _, config = Held()
		if not character or not config or config.Bash or Busy(character) or pressedAt then return end
	end
	if blocking == on then return end
	blocking = on
	if character then MeleePoses.LocalBlock[character] = if on then true else nil end
	if BlockRE then BlockRE:FireServer(on) end
end

local function BlockAction(_, state)
	if state == Enum.UserInputState.Begin then SetBlock(true)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then SetBlock(false) end
	return Enum.ContextActionResult.Pass
end


local PromptWants = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PromptWants"))
local function MoveAction(name, state, input)
	if state ~= Enum.UserInputState.Begin or (input and PromptWants(input.KeyCode)) then return Enum.ContextActionResult.Pass end
	local _, _, config = Held()
	Swing(if name ~= "MeleeKick" then "Grab" elseif config and config.Bash then "Bash" else "Kick")
	return Enum.ContextActionResult.Pass
end
local function BindMoves(on: boolean)
	ContextActionService:UnbindAction("MeleeKick")
	ContextActionService:UnbindAction("MeleeGrab")
	local _, _, config = Held()
	if not on or not config then return end
	ContextActionService:BindAction("MeleeKick", MoveAction, true, PlayerSettings.Key("Kick"), Enum.KeyCode.ButtonR3)
	ContextActionService:SetTitle("MeleeKick", if config.Bash then "Bash" else "Kick")

	ContextActionService:SetPosition("MeleeKick", if config.Bash then UDim2.new(1, -345, 1, -240) else UDim2.new(1, -230, 1, -240))
	if MeleeConfig.Attack(config, "Grab") then
		ContextActionService:BindAction("MeleeGrab", MoveAction, true, PlayerSettings.Key("Grab"), Enum.KeyCode.ButtonX)
		ContextActionService:SetTitle("MeleeGrab", "Grab")
		ContextActionService:SetPosition("MeleeGrab", UDim2.new(1, -230, 1, -180))
	end
end

local function BindBlock(on: boolean)
	BindMoves(on)
	if on then
		ContextActionService:BindAction("MeleeBlock", BlockAction, true, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonL2)
		ContextActionService:SetTitle("MeleeBlock", "Block")
		ContextActionService:SetPosition("MeleeBlock", UDim2.new(1, -170, 1, -240))
	else
		ContextActionService:UnbindAction("MeleeBlock")
		SetBlock(false)
	end
end

if BlockedRE then
	BlockedRE.OnClientEvent:Connect(function(cost: number, broken: boolean)
		local character = LocalPlayer.Character
		local stamina = character and character:FindFirstChild("StaminaValue")
		if stamina then stamina.Value = if broken then 0 else math.max(0, stamina.Value - cost) end
		if broken then
			SetBlock(false)
			WarningText.ShowOverhead("Guard broken")
		end
	end)
end


local SHOVE_TIME = 0.25
Remotes:WaitForChild("Shove").OnClientEvent:Connect(function(velocity: Vector3)
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Sit or humanoid.Health <= 0 or root.Anchored then return end

	local at = Instance.new("Attachment")
	at.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = at
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis, push.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	push.MaxForce = root.AssemblyMass * 1500
	push.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	push.Parent = root
	local left = SHOVE_TIME
	while left > 0 and root.Parent do
		push.PlaneVelocity = Vector2.new(velocity.X, velocity.Z) * (left / SHOVE_TIME)
		left -= RunService.PreSimulation:Wait()
	end
	push:Destroy()
	at:Destroy()
end)


local cooldownGui = Instance.new("ScreenGui")
cooldownGui.Name = "MeleeCooldown"
cooldownGui.IgnoreGuiInset = true
cooldownGui.ResetOnSpawn = false
cooldownGui.DisplayOrder = 6
cooldownGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Size = UDim2.fromOffset(36, 4)
barBack.BackgroundColor3 = Color3.new(0, 0, 0)
barBack.BackgroundTransparency = 0.5
barBack.BorderSizePixel = 0
barBack.Visible = false
require(ReplicatedStorage:WaitForChild("UIStyle")).Follow(barBack)
do
	local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
	TvSize.Grow(barBack, TvSize.Hud)
end
barBack.Parent = cooldownGui
local barFill = Instance.new("Frame")
barFill.BackgroundColor3 = Color3.new(1, 1, 1)
barFill.BorderSizePixel = 0
barFill.Size = UDim2.fromScale(0, 1)
barFill.Parent = barBack
for _, frame in { barBack, barFill } do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
end
RunService.RenderStepped:Connect(function()
	local left = readyAt - workspace:GetServerTimeNow()
	barBack.Visible = left > 0 and Held() ~= nil
	if barBack.Visible then
		local mouse = UserInputService:GetMouseLocation()
		barBack.Position = UDim2.fromOffset(mouse.X, mouse.Y + 22)
		barFill.Size = UDim2.fromScale(1 - left / swingLength, 1)
	end
	if blocking then
		local character = LocalPlayer.Character
		if character and MeleeConfig.Grabbed(character) then SetBlock(false) end
	end
end)


local function OnCharacter(character: Model)
	pressedAt, charging = nil, false
	blocking = false
	character.ChildAdded:Connect(function(child)
		if not child:IsA("Tool") then return end
		if child:GetAttribute("Melee") then BindBlock(true) elseif MeleeConfig.Of(child) then BindMoves(true) end
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and MeleeConfig.Of(child) then
			BindBlock(false)
			character:SetAttribute("BashUntil", nil)
			MeleePoses.LocalBlock[character] = nil
			pressedAt = nil
			if charging then SetCharging(false) end
			MeleePoses.Local[character] = nil
		end
	end)
	local held = character:FindFirstChildOfClass("Tool")
	if held and held:GetAttribute("Melee") then BindBlock(true) elseif MeleeConfig.Of(held) then BindMoves(true) end
end
LocalPlayer.CharacterAdded:Connect(OnCharacter)
if LocalPlayer.Character then OnCharacter(LocalPlayer.Character) end


local function Landed(position: Vector3, bank: string, heavy: boolean, target: Model?, by: Model?, blocked: boolean?)
	local root = by and by:FindFirstChild("HumanoidRootPart")
	local config = by and select(2, MeleeConfig.Of(by:FindFirstChildOfClass("Tool")))
	if blocked and target and root then BlockedBlow(position, GuardSound(target), heavy, root.CFrame) else Impact(position, bank, heavy) end
	if not (target and by and root and config) then return end
	local blow, feel = Blow(config, heavy, by:GetAttribute("MeleeIndex") or 1, by:GetAttribute("MeleeMove"))
	React(target, root.CFrame, blow, feel, heavy, blocked)
	MeleePoses.Stop(by, by:GetAttribute("MeleeSwingAt") or 0, feel.Stop * (if heavy then HEAVY_STOP else 1))

	if target == LocalPlayer.Character then
		local way = workspace.CurrentCamera.CFrame:VectorToObjectSpace(root.CFrame:VectorToWorldSpace(blow.Way))
		Kick(way, feel.Kick * (if heavy then HEAVY_KICK else 1) * (if blocked then 0.6 else 1.2))
	end
end
local Effects = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Effects"))
Effects.Blow = Landed
Remotes.Impact.OnClientEvent:Connect(function(position: Vector3, bank: string, heavy: boolean, target: Model?, by: Model?, blocked: boolean?)
	if not PlayedAlready(target, by) and not Effects.Replaying() then Landed(position, bank, heavy, target, by, blocked) end
end)
