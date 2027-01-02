--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local AimRay = require(script.Parent:WaitForChild("AimRay"))

local AimSpot = {}
local FAR = 200


function AimSpot.From(character: Model): (number?, number?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local head = character:FindFirstChild("Head") :: BasePart?
	local camera = workspace.CurrentCamera
	if not root or not head or not camera then return nil, nil end
	local pixel = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and not GunCrosshair.DownSights()
		then GunCrosshair.MousePoint() + GunCrosshair.Offset() else GunCrosshair.Middle()
	local ray = camera:ViewportPointToRay(pixel.X, pixel.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, camera }
	local hit = AimRay.Cast(ray, FAR, params, root.Position)
	local to = (if hit then hit.Position else ray.Origin + ray.Direction * FAR) - head.Position
	local way = root.CFrame:VectorToObjectSpace(to)
	local flat = math.sqrt(way.X * way.X + way.Z * way.Z)
	if flat < 1 then return nil, nil end
	return math.atan2(-way.X, -way.Z), math.atan2(way.Y, flat)
end

return AimSpot
