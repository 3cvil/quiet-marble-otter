

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local GunPrices = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("Weapons"):WaitForChild("Guns"):WaitForChild("Prices"))

local player = Players.LocalPlayer
local FLARE = "rbxassetid://128031649059147"
local GLOW = "rbxassetid://114457816403821"
local WHITE = Color3.fromRGB(255, 250, 238)


local GLINT_NEAR, GLINT_FAR = 25, 60
local GLINT_WIDE, GLINT_FULL = math.cos(math.rad(24)), math.cos(math.rad(4))
local GLINT_SNIPER, GLINT_FITTED = 0.45, 0.3
local GLINT_MAX = 120



local LAMP_WIDE, LAMP_FULL = math.rad(34), math.rad(4)
local LAMP_MISS = 1
local LAMP_FAR = 140
local CHEAP, DEAR = 1000, 290000
local POWER_CHEAP, POWER_DEAR = 0.62, 1
local REACH_CHEAP, REACH_DEAR = 34, 70
local DAZZLE_FULL = 0.3
local DAZZLE_DAY = 0.45
local DAZZLE_WASH = 0.24
local DAZZLE_IN, DAZZLE_OUT = 14, 4

export type Flare = { Gui: BillboardGui, Image: ImageLabel, Share: number }
local glints: { [Model]: Flare } = {}
local lamps: { [Attachment]: Flare } = {}

local screen = Instance.new("ScreenGui")
screen.Name, screen.ScreenInsets, screen.ResetOnSpawn, screen.DisplayOrder, screen.Enabled = "Dazzle", Enum.ScreenInsets.None, false, -5, false
local wash = Instance.new("Frame")
wash.Size, wash.BackgroundColor3, wash.BorderSizePixel, wash.BackgroundTransparency = UDim2.fromScale(1, 1), WHITE, 0, 1
wash.Parent = screen

local spots: { { Image: ImageLabel, Strength: number } } = {}
for index, entry in { { GLOW, 2, 0.65 }, { GLOW, 0.8, 0.85 }, { FLARE, 3.2, 1 } } do
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency, image.Image, image.ImageColor3, image.AnchorPoint = 1, entry[1] :: string, WHITE, Vector2.new(0.5, 0.5)
	image.SizeConstraint, image.Size, image.ZIndex = Enum.SizeConstraint.RelativeYY, UDim2.fromScale(entry[2] :: number, entry[2] :: number), index + 1
	image.Parent = screen
	spots[index] = { Image = image, Strength = entry[3] :: number }
end
screen.Parent = player:WaitForChild("PlayerGui")

local function Ramp(value: number, from: number, to: number): number
	local share = math.clamp((value - from) / (to - from), 0, 1)
	return share * share * (3 - 2 * share)
end

local function NewFlare(parent: Instance, adornee: Instance): Flare
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Adornee, gui.LightInfluence, gui.Brightness = "GunFlare", adornee, 0, 2
	gui.StudsOffset, gui.Enabled = Vector3.new(0, 0, 1.5), false
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency, image.Size, image.Image, image.ImageColor3 = 1, UDim2.fromScale(1, 1), FLARE, WHITE
	image.Parent = gui
	gui.Parent = parent
	return { Gui = gui, Image = image, Share = 0 }
end

local function Show(flare: Flare, share: number, size: number)
	flare.Gui.Enabled = share > 0.02
	if share <= 0.02 then return end
	flare.Gui.Size = UDim2.fromScale(size, size)
	flare.Image.ImageTransparency = 1 - share
end


local function Darkness(): number
	local clock = Lighting.ClockTime
	return 1 - math.clamp(math.min((clock - 5.6) / 1.4, (18.6 - clock) / 1.8), 0, 1)
end




local function FrontGlass(character: Model): (BasePart | Attachment)?
	if not character:GetAttribute("GunADS") then return nil end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool or not tool:HasTag("Gun") then return nil end
	if tool:GetAttribute("BuiltInOptic") == "Scope" then return tool:FindFirstChild("Lens Front", true) :: any end
	if not GunMods.Fitted(tool).Scope then return nil end
	return tool:FindFirstChild("ScopeFront", true) :: any
end


local holders: { Model } = {}
local lookedAt = 0
local function Holders(): { Model }
	if os.clock() - lookedAt < 0.25 then return holders end
	lookedAt = os.clock()
	table.clear(holders)
	for _, tool in CollectionService:GetTagged("Gun") do
		local holder = tool.Parent
		if holder and holder ~= player.Character and holder:FindFirstChildOfClass("Humanoid") and holder:IsDescendantOf(workspace) then table.insert(holders, holder) end
	end
	return holders
end

local function Glint(character: Model, eye: Vector3, dt: number)
	local glass = FrontGlass(character)
	local flare = glints[character]
	if not glass and not flare then return end
	if glass and (not flare or flare.Gui.Adornee ~= glass) then
		if flare then flare.Gui:Destroy() end
		flare = NewFlare(glass, glass)
		glints[character] = flare
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local share, distance = 0, 0
	if glass and root then
		local away = eye - (if glass:IsA("Attachment") then glass.WorldPosition else glass.Position)
		distance = away.Magnitude
		local aim = (root.CFrame * CFrame.Angles(character:GetAttribute("AimPitch") or 0, 0, 0)).LookVector
		local facing = aim:Dot(away.Unit)
		share = Ramp(distance, GLINT_NEAR, GLINT_FAR) * (0.35 * Ramp(facing, GLINT_WIDE, GLINT_FULL) + 0.65 * Ramp(facing, math.cos(math.rad(11)), GLINT_FULL))
	end
	flare.Share += (share - flare.Share) * math.min(dt * 10, 1)
	if not flare.Gui.Parent then
		glints[character] = nil
		return
	end
	Show(flare, flare.Share, math.min(distance * (if glass and glass:IsA("Attachment") then GLINT_FITTED else GLINT_SNIPER), GLINT_MAX) * (0.7 + 0.3 * flare.Share))
	if not glass and flare.Share < 0.02 then
		flare.Gui:Destroy()
		glints[character] = nil
	end
end




local function Quality(tool: Instance?): number
	local price = tool and (GunPrices[string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")] or tool:GetAttribute("Price"))
	return if price then math.clamp(math.log(price / CHEAP) / math.log(DEAR / CHEAP), 0, 1) else 0
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude


local function Pointed(source: Attachment, eye: Vector3): number
	local at, way = source.WorldPosition, source.WorldCFrame.LookVector
	local function Off(point: Vector3): number
		local away = point - at
		return math.max(way:Angle(away) - math.atan(LAMP_MISS / math.max(away.Magnitude, 0.1)), 0)
	end
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	local off = if head then math.min(Off(eye), Off(head.Position)) else Off(eye)
	return Ramp(-off, -LAMP_WIDE, -LAMP_FULL)
end

local dazzle = 0
local function Lamps(camera: Camera, dt: number)
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	local dark = Darkness()
	local worst, worstAt = 0, nil
	for _, emitter in CollectionService:GetTagged("GunEmitter") do
		local part = emitter.Parent
		local source = part and part:FindFirstChild("LightSource") :: Attachment?
		if not source or (player.Character and source:IsDescendantOf(player.Character)) then continue end
		local light = source:FindFirstChildOfClass("SpotLight")
		local at = source.WorldPosition
		local distance = (at - eye).Magnitude
		local on = light ~= nil and light.Enabled and distance < LAMP_FAR
		local flare = lamps[source]
		if not on then
			if flare then flare.Gui.Enabled = false end
			continue
		end
		local tool = source:FindFirstAncestorOfClass("Tool")
		local quality = Quality(tool)
		local power, reach = POWER_CHEAP + (POWER_DEAR - POWER_CHEAP) * quality, REACH_CHEAP + (REACH_DEAR - REACH_CHEAP) * quality
		local pointed = Pointed(source, eye)
		local share = pointed * (0.45 + 0.55 * dark) * (0.6 + 0.4 * quality)
		if not flare then
			flare = NewFlare(source, emitter)
			lamps[source] = flare
			source.Destroying:Once(function() lamps[source] = nil end)
		end
		Show(flare, share * 0.95, math.clamp(distance * 0.12, 2, 9))
		local strength = pointed * (0.45 + 0.55 * dark) * power * (1 - Ramp(distance, reach * DAZZLE_FULL, reach)) * Ramp(look:Dot((at - eye).Unit), 0.35, 0.8)
		if strength > worst then
			local holder = source:FindFirstAncestorOfClass("Model")
			rayParams.FilterDescendantsInstances = { player.Character :: Instance, (tool and tool.Parent or holder) :: Instance, camera }
			if not workspace:Raycast(eye, at - eye, rayParams) then worst, worstAt = strength, at end
		end
	end
	worst *= DAZZLE_DAY + (1 - DAZZLE_DAY) * dark
	if GuiService.ReducedMotionEnabled then worst *= 0.5 end
	dazzle += (worst - dazzle) * math.min(dt * (if worst > dazzle then DAZZLE_IN else DAZZLE_OUT), 1)
	screen.Enabled = dazzle > 0.01
	if not screen.Enabled then return end
	local at = if worstAt then camera:WorldToViewportPoint(worstAt) else nil
	for _, spot in spots do
		if at then spot.Image.Position = UDim2.fromOffset(at.X, at.Y) end
		spot.Image.ImageTransparency = 1 - dazzle * spot.Strength
	end
	wash.BackgroundTransparency = 1 - dazzle * DAZZLE_WASH
end


RunService:BindToRenderStep("GunGlare", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local eye = camera.CFrame.Position
	local held = Holders()
	for _, character in held do Glint(character, eye, dt) end
	for character in glints do
		if not character.Parent then glints[character] = nil elseif not table.find(held, character) then Glint(character, eye, dt) end
	end
	Lamps(camera, dt)
end)
