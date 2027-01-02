--!strict



local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local TAG = "GrowPot"
local REACH = 14
local NEAR = 1.7
local GREEN, AMBER, WHITE = Color3.fromRGB(120, 220, 120), Color3.fromRGB(255, 190, 80), Color3.new(1, 1, 1)

local player = Players.LocalPlayer
local gui = UIStyle.Make("BillboardGui", { Name = "PlantTip", ResetOnSpawn = false, AlwaysOnTop = true, Enabled = false, LightInfluence = 0, MaxDistance = 40,
	Size = UDim2.fromOffset(184, 68), SizeOffset = Vector2.new(0, -1.1), Parent = player:WaitForChild("PlayerGui") }) :: BillboardGui
local theme: any = UIStyle.Current()
local back = UIStyle.Make("Frame", { Name = "Box", Size = UDim2.fromScale(1, 1), Parent = gui })
UIStyle.Dress(back, theme.HudBox or theme.Small)
local function Line(y: number, size: number): TextLabel
	return UIStyle.Label("", size, { FontFace = theme.Bold, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, size + 4), TextXAlignment = Enum.TextXAlignment.Center,
		Parent = back }, { UIStyle.Make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5 }) })
end
local quality, ready, water = Line(3, 17), Line(24, 16), Line(44, 14)

local function Clock(seconds: number): string
	seconds = math.max(math.ceil(seconds), 0)
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

local function Show(soil: BasePart)
	local grown, takes = soil:GetAttribute("Grown") :: number, soil:GetAttribute("Takes") :: number
	local crates, wet = soil:GetAttribute("Crates") :: number, soil:GetAttribute("Water") :: number?
	local more = if soil:GetAttribute("Extra") then " or " .. crates + 1 else ""
	quality.Text = ("%s  %d%s %s"):format(if crates > 1 then "Great" else "Good", crates, more, if crates > 1 or more ~= "" then "crates" else "crate")
	quality.TextColor3 = if crates > 1 then GREEN else WHITE
	local left = (1 - grown) * takes
	if grown >= 1 then
		ready.Text, ready.TextColor3, water.Text = "Ready", GREEN, ""
	elseif wet == 0 then
		ready.Text, ready.TextColor3, water.Text = "Needs water", AMBER, ("%d%% grown"):format(grown * 100)
	else
		ready.Text, ready.TextColor3 = "Ready in " .. Clock(left), WHITE
		water.Text = if wet and wet < left then "Water in " .. Clock(wet) else ""
	end
	local trim = grown < 1 and soil:GetAttribute("Trim") == true
	if trim then water.Text = "Trim" end
	water.TextColor3 = if trim then AMBER else WHITE
	gui.Size = UDim2.fromOffset(184, if water.Text == "" then 48 else 68)
	gui.Adornee, gui.Enabled = soil, true
end

local asking: { [BasePart]: true } = {}
ProximityPromptService.PromptShown:Connect(function(prompt)
	local soil = prompt.Parent
	if soil and soil:IsA("BasePart") and soil:HasTag(TAG) then asking[soil] = true end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	local soil = prompt.Parent
	if soil and soil:IsA("BasePart") then asking[soil] = nil end
end)


local function Pointed(from: Vector3): BasePart?
	local camera = workspace.CurrentCamera
	local at = UserInputService:GetMouseLocation()
	local ray = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then camera:ViewportPointToRay(at.X, at.Y) else nil
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local best: BasePart?, least = nil, math.huge
	local faced: BasePart?, close = nil, math.huge
	for _, soil in CollectionService:GetTagged(TAG) do
		if not soil:IsA("BasePart") or not soil:GetAttribute("Grown") or not soil:IsDescendantOf(workspace) then continue end
		local top = soil.Position + Vector3.new(0, 0.8, 0)
		if (top - from).Magnitude > REACH then continue end
		if ray then
			local along = (top - ray.Origin):Dot(ray.Direction)
			local off = if along > 0 then (ray.Origin + ray.Direction * along - top).Magnitude else math.huge
			if off <= NEAR and off < least then best, least = soil, off end
		end
		local away = (top - from) * Vector3.new(1, 0, 1)
		if away.Magnitude > 6 or not root or away.Magnitude > 1 and away.Unit:Dot(root.CFrame.LookVector) < 0.5 then continue end
		local far = away.Magnitude + if asking[soil] then 0 else REACH
		if far < close then faced, close = soil, far end
	end
	return best or faced
end

while true do
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local inside = root ~= nil and (player:GetAttribute("InHouseOf") ~= nil or player:GetAttribute("HouseUntil") ~= nil)
	local soil = if root and inside and not player:GetAttribute("WindowOpen") then Pointed(root.Position) else nil
	if soil then Show(soil) else gui.Enabled = false end
	task.wait(if inside then 0.1 else 0.5)
end
