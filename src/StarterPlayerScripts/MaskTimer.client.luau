--!strict



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local Outfits = require(ReplicatedStorage:WaitForChild("Outfits"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local WHITE, AMBER, RED = Color3.new(1, 1, 1), Color3.fromRGB(240, 180, 80), Color3.fromRGB(240, 100, 95)
local LOW = 600
local SAMPLE = 2 * 3600 + 600

local theme: any = UIStyle.Current()
local gui = UIStyle.Make("ScreenGui", { Name = "MaskTimer", ResetOnSpawn = false, DisplayOrder = 3, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	Parent = player:WaitForChild("PlayerGui") })
local box = UIStyle.Make("Frame", { Name = "MaskTime", Size = UDim2.fromOffset(110, 24), Visible = false, Parent = gui })
UIStyle.Dress(box, theme.HudBox or theme.Small)

local icon = UIStyle.Make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Parent = box })
local CLOTH = Color3.fromRGB(28, 28, 32)
local lit: { [any]: string } = {}
local function Patch(x: number, y: number, width: number, height: number, turn: number?): Frame
	return UIStyle.Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), Rotation = turn or 0,
		BackgroundColor3 = CLOTH, BorderSizePixel = 0, Parent = icon }, { UIStyle.Make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
end
local function Outline(points: { { number } }, closed: boolean, order: number)
	local line = UIStyle.Make("Path2D", { Thickness = 1.4, Closed = closed, ZIndex = order, Parent = icon })
	local curve = {}
	for _, at in points do
		table.insert(curve, Path2DControlPoint.new(UDim2.fromOffset(at[1], at[2]), UDim2.fromOffset(at[3], at[4]), UDim2.fromOffset(at[5], at[6])))
	end
	line:SetControlPoints(curve)
	lit[line] = "Color3"
end
Patch(10, 16.3, 15, 4)
Patch(10, 8, 11.6, 13.6)
Patch(10, 13, 9, 7)
Outline({ { 4.6, 12.6, 0, 0, -1.6, 0.6 }, { 1.4, 16.2, 0.4, -1.6, 2, 1.6 }, { 10, 18.9, -3.4, 0, 3.4, 0 }, { 18.6, 16.2, -2, 1.6, -0.4, -1.6 }, { 15.4, 12.6, 1.6, 0.6, 0, 0 } }, false, 1)
Outline({ { 10, 1.1, -3.6, 0, 3.6, 0 }, { 16, 7, 0, -3.4, 0, 2.4 }, { 15, 12.4, 0.3, -1.4, -0.5, 2.2 }, { 10, 16, 2, 0, -2, 0 }, { 5, 12.4, 0.5, 2.2, -0.3, -1.4 }, { 4, 7, 0, 2.4, 0, -3.4 } }, true, 2)
for _, hole in { Patch(7.3, 7.4, 3.6, 2.5, 16), Patch(12.7, 7.4, 3.6, 2.5, -16), Patch(10, 12, 3.4, 1.8) } do lit[hole] = "BackgroundColor3" end
local label = UIStyle.Label("", 14, { FontFace = theme.Bold, Position = UDim2.fromOffset(29, 0), Size = UDim2.new(1, -55, 1, 0), Parent = box })

local off = UIStyle.Make("TextButton", { Name = "TakeOff", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
	Size = if UIStyle.Touch() then UDim2.fromOffset(44, 44) else UDim2.fromOffset(24, 24), Parent = box })
local cross = UIStyle.Label("X", 14, { FontFace = theme.Bold, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = off })
off.MouseEnter:Connect(function() cross.TextColor3 = RED end)
off.MouseLeave:Connect(function() cross.TextColor3 = WHITE end)
off.Activated:Connect(function()
	if HudLayout.Editing() or not player:GetAttribute("MaskUntil") then return end
	local wear = ReplicatedStorage.RemoteEvents:FindFirstChild("Outfits") and ReplicatedStorage.RemoteEvents.Outfits:FindFirstChild("Wear")
	if wear then wear:FireServer("Mask", 0) end
end)


local function Draw(left: number): number
	label.Text = if left > 0 then Outfits.TimeText(left) else "0s"
	local colour = if left < 60 then RED elseif left <= LOW then AMBER else HudLayout.Colour("Mask", WHITE)
	label.TextColor3 = colour
	for part, property in lit do part[property] = colour end
	if left <= 0 then return math.huge end
	return if left <= 60 then left % 1 else left % 60
end

local waiting: thread? = nil
local function Update()
	if waiting then task.cancel(waiting) end
	waiting = nil
	local ends, sample = player:GetAttribute("MaskUntil"), HudLayout.Sample("Mask")
	box.Visible = HudLayout.On("Mask") and (sample or ends ~= nil)
	if not box.Visible then return end
	local again = Draw(if type(ends) == "number" then ends - workspace:GetServerTimeNow() else SAMPLE)
	HudLayout.Fade("Mask", box)
	if ends and again < math.huge then waiting = task.delay(again + 0.05, function() waiting = nil Update() end) end
end
player:GetAttributeChangedSignal("MaskUntil"):Connect(Update)
HudLayout.Watch("Mask", Update)


HudLayout.Watch("Fps", function()
	local taken = if HudLayout.On("Fps") and not HudLayout.Moved("Fps") then math.ceil(80 * HudLayout.Size("Fps")) + 6 else 0
	HudLayout.Put("Mask", box, Vector2.new(1, 0), UDim2.new(1, -12 - taken, 0, 8), 1)
end)

local COVERED = { "MenuOpen", "HudCovered", "InMenu", "InCreator", "TrayOpen" }
local function Show()
	local clear = true
	for _, name in COVERED do
		if player:GetAttribute(name) then clear = false end
	end
	gui.Enabled = clear
end
for _, name in COVERED do player:GetAttributeChangedSignal(name):Connect(Show) end
ScreenFlow.HudBack:Connect(Show)
Show()
