

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local MapMarkers = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapMarkers"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local theme = UIStyle.Current()

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WHITE = Color3.new(1, 1, 1)
local OUTLINE = if theme.TextStroke then theme.TextStroke.Transparency else 0

local ARC = 150
local MAX_WIDTH, MIN_WIDTH = 440, 260
local STEP = 15
local NAMES = { [0] = "N", [45] = "NE", [90] = "E", [135] = "SE", [180] = "S", [225] = "SW", [270] = "W", [315] = "NW" }
local TALL = 52
local LOOK_EVERY = 0.15

local gui = Instance.new("ScreenGui")
gui.Name = "Compass"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 3
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = playerGui

local strip = Instance.new("Frame")
strip.Name = "Strip"
strip.AnchorPoint = Vector2.new(0.5, 0)
strip.BackgroundTransparency = 1
strip.Parent = gui

local function Text(size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(40, size + 2)
	label.FontFace = theme.Bold
	label.TextSize = size
	label.TextColor3 = WHITE
	UIStyle.Outline(label)
	label.Parent = strip
	return label
end

local ticks: { [number]: GuiObject } = {}
for angle = 0, 359, STEP do
	local name = NAMES[angle]
	if name then
		local label = Text(if #name == 1 then 18 else 13)
		label.Text = name
		ticks[angle] = label
	else
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Size = UDim2.fromOffset(2, 7)
		line.BackgroundColor3 = WHITE
		line.BorderSizePixel = 0
		line.Parent = strip
		ticks[angle] = line
	end
end


local middle = Instance.new("Frame")
middle.AnchorPoint = Vector2.new(0.5, 0)
middle.Position = UDim2.fromScale(0.5, 0)
middle.Size = UDim2.fromOffset(2, 5)
middle.BackgroundColor3 = WHITE
middle.BorderSizePixel = 0
middle.Parent = strip

local distance, ownDistance = Text(12), Text(12)


local function Reserve()
	TopStack.Reserve("Compass", if gui.Enabled and not HudLayout.Moved("Compass")
		then strip.Position.Y.Offset + TALL * HudLayout.Size("Compass") - GuiService:GetGuiInset().Y else 0)
end
gui:GetPropertyChangedSignal("Enabled"):Connect(Reserve)


local function Place()
	local view = gui.AbsoluteSize
	if view.X <= 0 then return end
	local right = GuiService.TopbarInset.Min.X
	local icons = playerGui:FindFirstChild("TopbarIcons")
	local row = icons and icons:FindFirstChild("Row") :: GuiObject?
	if row and row.Visible and not HudLayout.Moved("Icons") then right = math.max(right, row.AbsolutePosition.X + row.AbsoluteSize.X) end
	local room = 2 * (view.X / 2 - right - 16) / HudLayout.Size("Compass")
	local inBar = room >= MIN_WIDTH
	strip.Size = UDim2.fromOffset(math.min(MAX_WIDTH, if inBar and not HudLayout.Moved("Compass") then room else view.X * 0.45), 40)
	HudLayout.Put("Compass", strip, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, if inBar then 8 else GuiService.TopbarInset.Max.Y + 2), 1)
	Reserve()
end

local function Bearing(x: number, z: number): number return math.deg(math.atan2(-x, z)) end

local function Off(bearing: number, facing: number): number return (bearing - facing + 180) % 360 - 180 end
local function Fade(off: number): number return math.clamp((math.abs(off) / (ARC / 2) - 0.6) / 0.4, 0, 1) end

type Mark = { Object: GuiObject, X: number, Z: number, Way: boolean, Own: boolean, Colour: Color3, Away: number? }
local marks: { Mark } = {}
local drawn = ""

local function Badge(item): GuiObject
	local image = MapMarkers.Image(item.Icon)
	if image then
		local picture = Instance.new("ImageLabel")
		picture.BackgroundTransparency = 1
		picture.AnchorPoint = Vector2.new(0.5, 0.5)
		picture.Size = UDim2.fromOffset(16, 16)
		picture.Image = image
		picture.ZIndex = 2
		picture.Parent = strip
		return picture
	end
	local label = Text(if item.Icon == "" then 13 else 16)
	label.Text = if item.Icon == "" then "◆" else item.Icon
	label.TextColor3 = item.Colour
	label.ZIndex = if item.Way then 3 else 2
	return label
end

local function ReadMarks()
	local list = MapMarkers.List()
	local keys = {}
	for i, item in list do keys[i] = item.Icon .. item.Colour:ToHex() .. tostring(item.Way) end
	local key = table.concat(keys, "|")
	if key ~= drawn then
		drawn = key
		for _, mark in marks do mark.Object:Destroy() end
		table.clear(marks)
		for i, item in list do marks[i] = { Object = Badge(item), X = item.X, Z = item.Z, Way = item.Way == true, Own = item.Own == true, Colour = item.Colour, Away = item.Away } end
	else
		for i, item in list do marks[i].X, marks[i].Z, marks[i].Away = item.X, item.Z, item.Away end
	end
end


local faded: { [GuiObject]: number } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
local function SetFade(object: GuiObject, fade: number)
	fade = math.round(fade * 50) / 50
	if faded[object] == fade then return end
	faded[object] = fade
	local clear = HudLayout.Clear("Compass", fade)
	if object:IsA("TextLabel") then
		object.TextTransparency = clear
		local stroke = object:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Transparency = HudLayout.Clear("Compass", OUTLINE + fade * (1 - OUTLINE)) end
	elseif object:IsA("ImageLabel") then
		object.ImageTransparency = clear
	else
		object.BackgroundTransparency = HudLayout.Clear("Compass", 0.35 + fade * 0.65)
	end
end


local lines = true
HudLayout.Watch("Compass", function(own)
	table.clear(faded)
	local colour = HudLayout.Colour("Compass", WHITE)
	lines = own.k == 1
	for _, object in ticks do
		if object:IsA("TextLabel") then object.TextColor3 = colour else object.BackgroundColor3 = colour end
	end
	middle.BackgroundColor3, middle.BackgroundTransparency = colour, HudLayout.Clear("Compass", 0)
	SetFade(distance, 0)
	SetFade(ownDistance, 0)
	Place()
end)


local function NoRoom(): boolean
	local card = playerGui:FindFirstChild("Tutorial") :: ScreenGui?
	return card ~= nil and card.Enabled and (player:GetAttribute("TutorialStep") or 0) > 0 and TopStack.IsShort()
end

local function Armed(character: Model?): boolean
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and (tool:HasTag("Gun") or tool.Name == "Electrical Box Tracker")
end

local since, drawnAt = math.huge, nil
RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?

	local crowded = HudLayout.Device() == "Phone" and not HudLayout.Moved("Compass") and not HudLayout.Editing()
		and (Armed(character) or player:GetAttribute("PhonePage") ~= nil)
	local on = root ~= nil and not crowded and PlayerSettings.Get("HudCompass") == 1 and MapMarkers.Shown() and not player:GetAttribute("InCreator")
		and not player:GetAttribute("HudCovered") and not player:GetAttribute("ListOverBar") and not player:GetAttribute("MenuList") and not ScreenFlow.Held() and not NoRoom()
	if gui.Enabled ~= on then gui.Enabled = on end
	local here = MapMarkers.Here()
	if not (on and here) then return end
	since += dt
	local fresh = since > LOOK_EVERY
	if fresh then
		since = 0
		Place()
		ReadMarks()
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	if math.abs(look.X) + math.abs(look.Z) < 0.02 then return end
	local facing = Bearing(look.X, look.Z)
	local scale = strip.Size.X.Offset / ARC
	local step = math.round(facing * scale * 2)
	if step == drawnAt and not fresh then return end
	drawnAt = step
	for angle, object in ticks do
		local off = Off(angle, facing)
		local fade = Fade(off)
		object.Visible = fade < 1 and (lines or NAMES[angle] ~= nil)
		if not object.Visible then continue end
		object.Position = UDim2.new(0.5, math.round(off * scale), 0, 13)
		SetFade(object, fade)
	end
	distance.Visible, ownDistance.Visible = false, false
	for _, mark in marks do
		local x, z = mark.X - here.X, mark.Z - here.Z
		local off = Off(Bearing(x, z), facing)

		local at = if mark.Way then math.clamp(off, -ARC / 2, ARC / 2) else off
		local fade = if mark.Way then 0 else Fade(off)
		mark.Object.Visible = fade < 1
		if fade >= 1 then continue end
		mark.Object.Position = UDim2.new(0.5, math.round(at * scale), 0, 31)
		SetFade(mark.Object, fade)
		if mark.Way then
			local label = if mark.Own then ownDistance else distance
			label.Visible = true
			label.Text, label.TextColor3 = ("%dm"):format((mark.Away or math.sqrt(x * x + z * z)) * MapMarkers.METRE), mark.Colour
			label.Position = UDim2.new(0.5, math.round(at * scale), 0, 45)
			if mark.Own and distance.Visible and math.abs(distance.Position.X.Offset - label.Position.X.Offset) < 40 then distance.Visible = false end
		end
	end
end)
