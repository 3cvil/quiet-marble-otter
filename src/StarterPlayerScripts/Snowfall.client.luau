

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SkyOver = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("SkyOver"))
local UIStyle = require(game:GetService("ReplicatedStorage"):WaitForChild("UIStyle"))

local Camera = workspace.CurrentCamera
local MAX_RATE = 700
local BOX = Vector3.new(100, 1, 100)
local HEIGHT = 22

local box = Instance.new("Part")
box.Name = "SnowBox"
box.Size = BOX
box.Transparency = 1
box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.CastShadow = true, false, false, false, false
box.Parent = workspace

local flakes = Instance.new("ParticleEmitter")

flakes.Texture = "rbxasset://textures/particles/explosion01_implosion_main.dds"
flakes.Color = ColorSequence.new(Color3.fromRGB(250, 252, 255))
flakes.LightEmission = 0.3
flakes.LightInfluence = 0.35
flakes.Brightness = 1.6
flakes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55, 0.12), NumberSequenceKeypoint.new(1, 0.45, 0.1) })
flakes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.15),
	NumberSequenceKeypoint.new(0.85, 0.15), NumberSequenceKeypoint.new(1, 1) })
flakes.EmissionDirection = Enum.NormalId.Bottom
flakes.Shape = Enum.ParticleEmitterShape.Box


flakes.Speed = NumberRange.new(0.5, 1.5)
flakes.SpreadAngle = Vector2.new(12, 12)
flakes.Acceleration = Vector3.new(1.5, -11, 0.8)
flakes.Drag = 1.2
flakes.Lifetime = NumberRange.new(5, 7)
flakes.Rotation = NumberRange.new(0, 360)
flakes.RotSpeed = NumberRange.new(-40, 40)
flakes.Rate = 0
flakes.Parent = box

local amount = Instance.new("NumberValue")
local function Update()
	local want = tonumber(workspace:GetAttribute("Snowing")) or 0
	TweenService:Create(amount, TweenInfo.new(20, Enum.EasingStyle.Sine), { Value = want }):Play()
end
workspace:GetAttributeChangedSignal("Snowing"):Connect(Update)
Update()


local quality = 1
local okSettings, userSettings = pcall(function() return UserSettings():GetService("UserGameSettings") end)
local function ReadQuality()
	local level = if okSettings then userSettings.SavedQualityLevel.Value else 0
	quality = if UIStyle.Touch() then 0.35 elseif level >= 1 and level <= 4 then 0.5 else 1
end
ReadQuality()
if okSettings then userSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(ReadQuality) end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local nextRoofCheck, underRoof = 0, false

local function Covered(from: Vector3): boolean
	local at = from
	for _ = 1, 6 do
		local hit = workspace:Raycast(at, Vector3.new(0, 80, 0), params)
		if not hit then return false end
		local part = hit.Instance
		if part == workspace.Terrain or part.Transparency < 0.9 then return true end
		at = hit.Position + Vector3.new(0, 0.05, 0)
	end
	return false
end
RunService.RenderStepped:Connect(function()
	if amount.Value <= 0 or Lighting:GetAttribute("StudioScene") then
		flakes.Rate = 0
		return
	end
	local eye = Camera.CFrame.Position
	box.CFrame = CFrame.new(eye + Vector3.new(0, HEIGHT, 0))
	local now = os.clock()
	if now > nextRoofCheck then
		nextRoofCheck = now + 0.3
		params.FilterDescendantsInstances = { box, Camera, game:GetService("Players").LocalPlayer.Character }
		local character = game:GetService("Players").LocalPlayer.Character
		local head = character and character:FindFirstChild("Head") :: BasePart?
		local mine = Camera.CameraSubject and head and Camera.CameraSubject:IsDescendantOf(character)

		local covered = Covered(eye) or (mine and Covered((head :: BasePart).Position)) or false
		if covered and not underRoof then flakes:Clear() end
		underRoof = covered
	end
	local _, show = SkyOver.Get()
	flakes.Rate = if underRoof then 0 else MAX_RATE * amount.Value * quality * (1 - show)
end)
