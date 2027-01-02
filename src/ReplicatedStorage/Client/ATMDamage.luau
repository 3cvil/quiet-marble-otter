--!strict


local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Sparks = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Sparks"))

local ATMDamage = {}

local ZAPS = { 9116275998, 9116276051, 90685318108666 }
local GLASS = 9114031948
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local WEB, HOLE = 7012554521, 101858425951088
local SEEN = 90

local CRACKED, FLICKERS, HOLED, LOOSE, OFF, SMOKES, OPEN = 12, 30, 45, 40, 70, 60, 100
local LOOSE_PARTS = { "Shelf", "Keypad", "Key" }
local CLANG = 9118269934
local PULL = 110

type Wreck = { Glass: SurfaceGui, Dark: Frame, Web: ImageLabel, Hole: ImageLabel, Smoke: ParticleEmitter, Rest: { [BasePart]: CFrame }, Fallen: boolean, Damage: number, Next: number }
local wrecks: { [Model]: Wreck } = {}
local struck = -10

local function Picture(id: number, size: UDim2, at: UDim2, turn: number, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency, label.Image, label.Visible = 1, "rbxassetid://" .. id, false
	label.AnchorPoint, label.Size, label.Position, label.Rotation, label.Parent = Vector2.new(0.5, 0.5), size, at, turn, parent
	return label
end

local function Make(atm: Model, screen: BasePart, panel: BasePart): Wreck
	local own = screen:FindFirstChildOfClass("SurfaceGui")
	local glass = Instance.new("SurfaceGui")
	glass.Name, glass.Face, glass.ZOffset, glass.LightInfluence = "Cracks", if own then own.Face else Enum.NormalId.Front, 1, 0.4
	glass.SizingMode, glass.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 90
	glass.ClipsDescendants = true
	local dark = Instance.new("Frame")
	dark.Name, dark.BackgroundColor3, dark.BorderSizePixel, dark.Size, dark.BackgroundTransparency, dark.Parent = "Dark", Color3.fromRGB(4, 6, 10), 0, UDim2.fromScale(1, 1), 1, glass
	local web = Picture(WEB, UDim2.fromScale(1.15, 1.6), UDim2.fromScale(0.62, 0.42), math.random(0, 3) * 90, glass)
	web.ImageColor3 = Color3.fromRGB(235, 245, 255)
	local hole = Picture(HOLE, UDim2.fromScale(0.85, 1.2), UDim2.fromScale(0.26, 0.66), math.random(0, 3) * 90, glass)
	glass.Parent = screen
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name, smoke.Texture, smoke.Rate = "Smoke", SMOKE, 0
	smoke.Color, smoke.LightInfluence = ColorSequence.new(Color3.fromRGB(70, 70, 74)), 0.8
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 2) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.35), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime, smoke.Speed, smoke.SpreadAngle = NumberRange.new(1.2, 2.2), NumberRange.new(1, 2), Vector2.new(20, 20)
	smoke.Acceleration, smoke.RotSpeed, smoke.Rotation = Vector3.new(0, 1.2, 0), NumberRange.new(-25, 25), NumberRange.new(0, 360)
	smoke.Parent = panel
	local rest: { [BasePart]: CFrame } = {}
	for _, part in atm:GetChildren() do
		if part:IsA("BasePart") and table.find(LOOSE_PARTS, part.Name) then rest[part] = part.CFrame end
	end
	local wreck: Wreck = { Glass = glass, Dark = dark, Web = web, Hole = hole, Smoke = smoke, Rest = rest, Fallen = false, Damage = 0, Next = 0 }
	wrecks[atm] = wreck
	return wreck
end


local function Carry(wreck: Wreck, from: CFrame, to: CFrame)
	for part, was in wreck.Rest do
		if part.Parent then part.CFrame = to * from:ToObjectSpace(was) end
	end
end


local function Hang(atm: Model, wreck: Wreck, degrees: number)
	local shelf = atm:FindFirstChild("Shelf") :: BasePart?
	local rest = shelf and wreck.Rest[shelf]
	if not shelf or not rest then return end
	local hinge = rest * CFrame.new(-shelf.Size.X / 2, 0, shelf.Size.Z / 2)
	local turned = hinge * CFrame.Angles(math.rad(degrees * 0.35), 0, math.rad(-degrees))
	Carry(wreck, hinge, turned)
end


local function Landing(atm: Model, body: BasePart, thick: number): CFrame?
	local ignore: { Instance } = { atm }
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(ignore, player.Character) end
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances, params.RespectCanCollide = ignore, true
	local first, spin = if math.random() < 0.5 then -1 else 1, 56 + math.random() * 16
	local from = (body.CFrame * CFrame.new(0, 0, -2)).Position
	for _, out in { 2.8, 2.2, 3.7, 4.6 } do
		for _, side in { first, -first } do
			local middle = body.CFrame * CFrame.new(side * 2.75, 0, -out) * CFrame.Angles(0, math.rad(side * spin), 0)
			if Workspace:Raycast(from, middle.Position - from, params) then continue end
			local at: { Vector3 } = {}
			for _, corner in { { -1.25, 0 }, { 1.25, 0 }, { 0, -0.7 }, { 0, 0.7 } } do
				local hit = Workspace:Raycast((middle * CFrame.new(corner[1], 0, corner[2])).Position, Vector3.new(0, -7, 0), params)
				if hit then table.insert(at, hit.Position) end
			end
			if #at < 4 then continue end
			if math.max(at[1].Y, at[2].Y, at[3].Y, at[4].Y) - math.min(at[1].Y, at[2].Y, at[3].Y, at[4].Y) > 0.35 then continue end
			local along = (at[2] - at[1]).Unit
			local up = along:Cross(-middle.LookVector).Unit
			if up.Y < 0 then up = -up end
			return CFrame.fromMatrix((at[1] + at[2]) / 2 + up * (thick / 2), along, up)
		end
	end
	return nil
end


local function Drop(atm: Model, wreck: Wreck, now: boolean)
	if wreck.Fallen then return end
	local shelf, body = atm:FindFirstChild("Shelf") :: BasePart?, atm:FindFirstChild("Body") :: BasePart?
	local rest = shelf and wreck.Rest[shelf]
	if not shelf or not body or not rest then return end
	wreck.Fallen = true
	local start = shelf.CFrame
	for part in wreck.Rest do
		part.CanCollide = false
	end
	local land = Landing(atm, body, shelf.Size.Y)
	if not land then
		for part in wreck.Rest do
			part.LocalTransparencyModifier = 1
		end
		return
	end
	if now then return Carry(wreck, rest, land) end
	local fall = math.sqrt(2 * math.max(start.Y - land.Y, 0.1) / PULL)
	local tip, bounce, began, landed = if math.random() < 0.5 then -1 else 1, 0.17, os.clock(), false
	local step: RBXScriptConnection
	step = RunService.PreRender:Connect(function()
		local t = os.clock() - began
		if not shelf.Parent or t >= fall + bounce then
			step:Disconnect()
			if shelf.Parent then Carry(wreck, rest, land) end
			return
		end
		if t < fall then
			local q = t / fall
			local flat = start.Position:Lerp(land.Position, q)
			local at = Vector3.new(flat.X, start.Y - PULL * t * t / 2, flat.Z)
			return Carry(wreck, rest, CFrame.new(at) * start:Lerp(land, q).Rotation * CFrame.Angles(math.sin(q * math.pi) * 0.7 * tip, 0, math.sin(q * math.pi) * 0.4))
		end
		if not landed then
			landed = true
			local clang = Instance.new("Sound")
			clang.SoundId, clang.Volume, clang.PlaybackSpeed, clang.PlayOnRemove = "rbxassetid://" .. CLANG, 0.7, 0.95 + math.random() * 0.15, true
			clang.RollOffMinDistance, clang.RollOffMaxDistance, clang.Parent = 6, 80, shelf
			clang:Destroy()
		end
		local lift = math.sin((t - fall) / bounce * math.pi)
		Carry(wreck, rest, CFrame.new(0, lift * 0.16, 0) * land * CFrame.Angles(0, 0, lift * 0.09 * tip))
	end)
end

local function Near(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude < SEEN
end

local function Crackle(at: CFrame, count: number, loud: number)
	local spot = Instance.new("Part")
	spot.Name, spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.Transparency = "ATMSparks", true, false, false, false, 1
	spot.Size, spot.CFrame = Vector3.new(0.2, 0.2, 0.2), at
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = Color3.fromRGB(170, 210, 255), 11, 5 * loud, false, spot
	local zap = Instance.new("Sound")
	zap.SoundId, zap.Volume, zap.PlaybackSpeed = "rbxassetid://" .. ZAPS[math.random(#ZAPS)], 0.55 * loud, math.random(90, 125) / 100
	zap.RollOffMinDistance, zap.RollOffMaxDistance, zap.Parent = 6, 90, spot
	spot.Parent = Workspace:FindFirstChild("Temp") or Workspace
	Debris:AddItem(spot, 2.5)
	Sparks.Short(at, count, 0.28 + 0.3 * loud, 0.7)
	zap:Play()
	task.delay(0.06, function() light.Brightness = 1.5 * loud end)
	task.delay(0.1, function() light.Brightness = 4 * loud end)
	task.delay(0.16, function() light.Enabled = false end)
end


function ATMDamage.Struck(at: CFrame, damage: number)
	if not Near(at.Position) then return end
	struck = os.clock()
	Crackle(at, if damage >= OPEN then 60 else 16 + damage // 4, if damage >= OPEN then 1 else 0.7)
end


function ATMDamage.Show(atm: Model, panel: BasePart, damage: number)
	local wreck: Wreck? = wrecks[atm]
	if wreck and wreck.Glass.Parent and wreck.Damage == damage then return end
	local screen = atm:FindFirstChild("Screen") :: BasePart?
	if damage <= 0 or not screen or not Near(panel.Position) then return end
	local new = if wreck and wreck.Glass.Parent then wreck else Make(atm, screen, panel)
	local was = new.Damage
	new.Damage = damage
	new.Web.Visible, new.Hole.Visible = damage >= CRACKED, damage >= HOLED
	new.Smoke.Rate = if damage >= OPEN then 14 elseif damage >= SMOKES then 9 else 0
	if damage >= OFF then Drop(atm, new, was == 0 and os.clock() - struck > 0.5) elseif damage >= LOOSE then Hang(atm, new, 4) end
	if was > 0 and ((was < CRACKED and damage >= CRACKED) or (was < HOLED and damage >= HOLED)) then
		local crack = Instance.new("Sound")
		crack.SoundId, crack.Volume, crack.PlaybackSpeed, crack.PlayOnRemove = "rbxassetid://" .. GLASS, 0.8, 1.15, true
		crack.RollOffMinDistance, crack.RollOffMaxDistance, crack.Parent = 6, 80, screen
		crack:Destroy()
	end
end


function ATMDamage.Step()
	local now = os.clock()
	for atm, wreck in wrecks do
		if not atm:IsDescendantOf(Workspace) then wrecks[atm] = nil continue end
		if now < wreck.Next then continue end
		if wreck.Damage < FLICKERS then continue end
		local on = wreck.Dark.BackgroundTransparency > 0.5
		wreck.Dark.BackgroundTransparency = if on then 0.08 else 1
		local worse = math.clamp((wreck.Damage - FLICKERS) / (100 - FLICKERS), 0, 1)
		wreck.Next = now + if on then 0.05 + math.random() * (0.15 + worse * 0.9) else 0.05 + math.random() * (2.2 - worse * 1.9)
		local panel = atm:FindFirstChild("Hollow") :: BasePart?
		if panel and math.random() < 0.3 and Near(panel.Position) then
			Crackle(panel.CFrame * CFrame.new((math.random() - 0.5) * 2.4, 0.5, -0.1), 14, 0.35)
			wreck.Next = now + 1 + math.random() * 3
		end
	end
end

return ATMDamage
