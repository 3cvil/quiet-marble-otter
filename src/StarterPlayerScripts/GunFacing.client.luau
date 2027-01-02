





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local FreeLook = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("FreeLook"))
local AimRay = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("AimRay"))

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local TURN_RATE = 18
local AIM_RANGE = 1000
local TAP_FACE = 1

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local turning = false
local tapAt: Vector3?, tapOn: Vector2?, tapUntil = nil, nil, 0

local function PointUnder(ray: Ray, character: Model): Vector3
	params.FilterDescendantsInstances = { character, Camera }
	local hit = AimRay.Cast(ray, AIM_RANGE, params, character:GetPivot().Position)
	return if hit then hit.Position else ray.Origin + ray.Direction * AIM_RANGE
end


local function WatchTaps(character: Model)
	tapAt = nil
	character:GetAttributeChangedSignal("LocalShot"):Connect(function()
		local tap = GunCrosshair.ScreenPosition
		if not tap or UserInputService.PreferredInput ~= Enum.PreferredInput.Touch or GunCrosshair.TouchCentred() then return end
		tapOn, tapUntil = tap, os.clock() + TAP_FACE
		tapAt = PointUnder(Camera:ScreenPointToRay(tap.X, tap.Y), character)
	end)
end

local function AimYaw(character: Model, root: BasePart, mouseAims: boolean): Vector3?
	local look
	if FreeLook.Held then
		look = FreeLook.Held.LookVector
	elseif mouseAims and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		local mouse = UserInputService:GetMouseLocation()
		look = PointUnder(Camera:ViewportPointToRay(mouse.X, mouse.Y), character) - root.Position

		if Vector3.new(look.X, 0, look.Z).Magnitude < 2 then return nil end
	elseif mouseAims and tapAt and os.clock() < tapUntil and tapOn == GunCrosshair.ScreenPosition and not GunCrosshair.TouchCentred() then

		look = tapAt - root.Position
	else
		look = Camera.CFrame.LookVector
	end
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else nil
end

local function Release(humanoid: Humanoid?)
	if turning and humanoid then humanoid.AutoRotate = true end
	turning = false
end

RunService:BindToRenderStep("GunFacing", Enum.RenderPriority.Character.Value, function(dt)
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local tool = character and character:FindFirstChildOfClass("Tool")
	local active = humanoid ~= nil and root ~= nil and tool ~= nil
		and (tool:HasTag("Gun") or tool:GetAttribute("Throwable") ~= nil or tool:GetAttribute("Toy") ~= nil)
		and humanoid.Health > 0 and not humanoid.Sit and not humanoid.PlatformStand
		and not character:GetAttribute("Downed") and not character:GetAttribute("CarriedBy")
		and (character:GetAttribute("Stunned") or 0) <= workspace:GetServerTimeNow() and not character:GetAttribute("Sprinting")
		and not character:GetAttribute("GunLoweredLocal")
	if not active then
		Release(humanoid)
		return
	end
	local direction = AimYaw(character :: Model, root :: BasePart, (tool :: Tool):GetAttribute("Throwable") == nil)
	turning = true
	humanoid.AutoRotate = false
	if not direction then return end
	local current = root.CFrame.LookVector
	local alpha = 1 - math.exp(-TURN_RATE * dt)
	local blended = Vector3.new(current.X, 0, current.Z):Lerp(direction, alpha)
	if blended.Magnitude < 1e-3 then blended = direction end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + blended)
end)

LocalPlayer.CharacterAdded:Connect(function(character)
	turning = false
	WatchTaps(character)
end)
if LocalPlayer.Character then WatchTaps(LocalPlayer.Character) end
