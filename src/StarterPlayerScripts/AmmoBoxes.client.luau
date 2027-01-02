

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local GiveRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Weapons"):WaitForChild("Guns"):WaitForChild("AmmoGiveRequest")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local GIVE_RANGE = 10



local function Pointed(): Ray
	local using, tapped = UserInputService.PreferredInput, GunCrosshair.LastTouch
	if using == Enum.PreferredInput.Touch and tapped and not GunCrosshair.TouchCentred() then return Camera:ScreenPointToRay(tapped.X, tapped.Y) end
	local at = if using == Enum.PreferredInput.KeyboardAndMouse then GunCrosshair.MousePoint() else GunCrosshair.Middle()
	return Camera:ViewportPointToRay(at.X, at.Y)
end

local function PlayerAt(ray: Ray): Player?
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 60, params)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while model and not model:FindFirstChildOfClass("Humanoid") and model.Parent ~= workspace do
		model = model.Parent:FindFirstAncestorOfClass("Model")
	end
	local target = model and Players:GetPlayerFromCharacter(model)
	local targetRoot = model and model:FindFirstChild("HumanoidRootPart")
	if not target or not targetRoot then return nil end
	if (targetRoot.Position - root.Position).Magnitude > GIVE_RANGE then return nil end
	return target
end

local function Watch(tool: Instance)
	if not tool:IsA("Tool") or not tool:GetAttribute("AmmoType") or tool:GetAttribute("GiveHooked") then return end
	tool:SetAttribute("GiveHooked", true)
	tool.Activated:Connect(function()
		local target = PlayerAt(Pointed())
		if target then
			GiveRE:FireServer(target)
		else
			GunCrosshair.Hint(if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Tap a player" else "Click a player")
		end
	end)
end

local function WatchContainer(container: Instance)
	for _, child in container:GetChildren() do Watch(child) end
	container.ChildAdded:Connect(Watch)
end
LocalPlayer.CharacterAdded:Connect(WatchContainer)
if LocalPlayer.Character then WatchContainer(LocalPlayer.Character) end

GiveRE.OnClientEvent:Connect(function(kind: string, name: string, rounds: number, item: string)
	local text = if kind == "Gave" then ("Gave %s %d %s"):format(name, rounds, string.lower(item))
		else ("%s gave you %d %s"):format(name, rounds, string.lower(item))
	GunCrosshair.Hint(text)
end)
