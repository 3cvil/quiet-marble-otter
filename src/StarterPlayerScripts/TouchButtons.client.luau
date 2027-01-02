







local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local MenuLook = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuLook"))
local HudSpec = require(ReplicatedStorage:WaitForChild("HudSpec"))
local TouchTray = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TouchTray"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local LIT = Color3.fromRGB(205, 170, 90)



local ORDER = { "Sprint", "Crouch", "More", "Kick", "Grab", "Block", "Emotes", "Car", "Goggles" }
local TITLES = { Sprint = "Sprint", Crouch = "Crouch", Emotes = "Emotes", Car = "Car", Kick = "Kick", Bash = "Kick", Grab = "Grab", Block = "Block" }


local SLOTS = {
	Vector2.new(-1.15, 0.1),
	Vector2.new(-0.15, -1.2),
	Vector2.new(-1.15, -1.0),
	Vector2.new(-2.15, -1.0),
	Vector2.new(-0.15, -2.25),
	Vector2.new(-1.15, -2.1),
	Vector2.new(-2.15, -2.1),
}


local GUN_SLOTS = {
	Vector2.new(-1.15, 0.1),
	Vector2.new(-2.15, -0.84),
	Vector2.new(-2.15, -1.8),
	Vector2.new(-3.1, -0.84),
	Vector2.new(-3.1, -1.8),
}

local function JumpButton(): GuiObject?
	for _, gui in playerGui:GetChildren() do
		local frame = gui.Name == "TouchGui" and gui:FindFirstChild("TouchControlFrame")
		local button = frame and frame:FindFirstChild("JumpButton", true)
		if button and button:IsA("GuiObject") and button.Visible then return button end
	end
	return nil
end

local function IdOf(button: GuiObject): (string?, string?)
	for _, d in button:GetDescendants() do
		local id = if d:IsA("TextLabel") and d.Name ~= "Word" then TITLES[d.Text] else nil
		if id then return id, (d :: TextLabel).Text end
	end
	return nil, nil
end


local sampleGui = UIStyle.Make("ScreenGui", { Name = "ArcSamples", ResetOnSpawn = false, Parent = playerGui })
local samples: { [string]: GuiButton } = {}
local function Sample(id: string): GuiButton
	samples[id] = samples[id] or UIStyle.Make("TextButton", { Name = id, Active = false, AutoButtonColor = false, Text = "",
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = sampleGui }, {
		UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		UIStyle.Make("UIStroke", { Color = WHITE, Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		UIStyle.Make("TextLabel", { Name = "Title", BackgroundTransparency = 1, Text = HudSpec.Widgets[id].Name, TextColor3 = WHITE }),
	})
	UIStyle.Follow(samples[id])
	return samples[id]
end


local function Dress(button: GuiButton, id: string?)
	if not button:IsA("ImageButton") then return end
	button.ImageTransparency = 1
	if button:FindFirstChild("HudStroke") then return end
	button.BackgroundTransparency, button.BorderSizePixel = 0.5, 0
	button.BackgroundColor3 = BLACK
	button.InputBegan:Connect(function() button.BackgroundColor3 = Color3.fromRGB(150, 150, 150) end)
	button.InputEnded:Connect(function() button.BackgroundColor3 = if id then HudLayout.Colour(id, BLACK) else BLACK end)
	UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = button })
	UIStyle.Make("UIStroke", { Name = "HudStroke", Color = WHITE, Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
	UIStyle.Follow(button)
end


local function PaintGoggles(button: any)
	local lit = MenuLook.Raw(button.Title, "TextColor3") == BLACK
	button.BackgroundColor3 = if lit then LIT else HudLayout.Colour("Goggles", BLACK)
	if button:FindFirstChild("Icon") then button.Icon.ImageColor3 = if lit then BLACK else WHITE end
end

local worn: { [GuiButton]: string } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
local function Wear(button: GuiButton, id: string)
	local look = HudLayout.Key(id)
	if worn[button] == look then return end
	if id == "Goggles" and not worn[button] then
		(button :: any).Title:GetPropertyChangedSignal("TextColor3"):Connect(function() PaintGoggles(button) end)
	end
	worn[button] = look
	HudLayout.Button(id, button)
	if id == "Goggles" then PaintGoggles(button) end
end

local function Title(button: GuiObject)
	for _, d in button:GetDescendants() do
		if d:IsA("TextLabel") and d.Text ~= "" then
			d.FontFace = UIStyle.Current().Bold
			d.TextTransparency = 0
			d.TextStrokeTransparency = 1
			if not d:FindFirstChild("TextOutline") then UIStyle.Outline(d) end
			d.TextScaled = true
			d.TextWrapped = true
			d.Size = UDim2.fromScale(0.86, 0.62)
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Position = UDim2.fromScale(0.5, 0.5)
			local limit = d:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
			limit.MinTextSize, limit.MaxTextSize = 11, 15
			limit.Parent = d
		end
	end
end


local function Face(button: GuiButton, id: string)
	Dress(button, id)
	local _, words = IdOf(button)
	for _, d in button:GetDescendants() do
		if d:IsA("TextLabel") and d.Name ~= "Word" then d.Visible = false end
	end
	if id ~= "More" then TouchTray.Face(id, button, if id == "Goggles" then nil else words) end
	Wear(button, id)
end

type Item = { Button: GuiButton, Id: string?, Rank: number }
local function Buttons(): { Item }
	local list: { Item }, found: { [string]: GuiButton } = {}, {}
	local cas = playerGui:FindFirstChild("ContextActionGui")
	local frame = cas and cas:FindFirstChild("ContextButtonFrame")
	for i, child in if frame then frame:GetChildren() else {} do

		if child:IsA("GuiButton") and (child.Visible or child:GetAttribute("NoRoom") or child:GetAttribute("HudOff") or child:GetAttribute("InTray")) then
			local id = IdOf(child)
			if id and not found[id] then found[id] = child
			else table.insert(list, { Button = child, Rank = 100 + i }) end
		end
	end
	local goggles = playerGui:FindFirstChild("GogglesButton")
	if goggles and goggles.Enabled then found.Goggles = goggles.Button end
	found.More = TouchTray.More

	local editing = HudLayout.Editing()
	for rank, id in ORDER do
		local button = found[id]
		if button and samples[id] then
			samples[id]:Destroy()
			samples[id] = nil
		elseif not button and editing then
			button = Sample(id)
		end
		if editing == "Gun" and (id == "Grab" or id == "Block") then rank += 10 end
		if id == "Emotes" or id == "Car" or id == "Goggles" or (id == "Kick" and TouchTray.GunOut()) then
			if button then Face(button, id) end
			TouchTray.Set(id, button, HudLayout.On(id))
			continue
		end
		if id == "Kick" then TouchTray.Set(id, nil, false) end
		if button then table.insert(list, { Button = button, Id = id, Rank = rank }) end
	end
	table.sort(list, function(a, b) return a.Rank < b.Rank end)
	return list
end

local function Layout()
	if not HudLayout.Editing() then
		for _, sample in samples do sample:Destroy() end
		table.clear(samples)
	end
	if not UIStyle.Touch() then return end
	local jump = JumpButton()
	local centre, size = HudLayout.Home("Jump")
	if not (centre and size) then
		if not jump then TouchTray.Layout() return end
		centre, size = jump.AbsolutePosition + jump.AbsoluteSize / 2, jump.AbsoluteSize.X
	end
	local face = math.max(44, math.floor(size * 0.8))
	local slots = if TouchTray.GunOut() then GUN_SLOTS else SLOTS
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	local offFeet = humanoid ~= nil and (humanoid.SeatPart ~= nil or humanoid.PlatformStand or character:GetAttribute("Downed") ~= nil) and not HudLayout.Editing()
	local bag = player:GetAttribute("InventoryOpen") == true
	for i, item in Buttons() do
		local button, id = item.Button, item.Id
		local off = id ~= nil and (not HudLayout.On(id) or (offFeet and (id == "Sprint" or id == "Crouch")) or (bag and id ~= "Sprint" and id ~= "More"))
		local noRoom = not slots[i] and not (id and HudLayout.Moved(id))
		if off or noRoom then
			button.Visible = false
			button:SetAttribute(if off then "HudOff" else "NoRoom", true)
			continue
		end
		if button:GetAttribute("NoRoom") or button:GetAttribute("HudOff") or button:GetAttribute("InTray") then
			for _, name in { "NoRoom", "HudOff", "InTray" } do button:SetAttribute(name, nil) end
			button.Visible = true
		end
		local parent = button.Parent :: GuiObject
		local at = centre + (slots[i] or slots[#slots]) * size - parent.AbsolutePosition
		local position = UDim2.fromOffset(math.floor(at.X), math.floor(at.Y))
		button.Size = UDim2.fromOffset(face, face)
		if id then
			Face(button, id)
			HudLayout.Put(id, button, Vector2.new(0.5, 0.5), position, 1)
		else
			Dress(button, id)
			Title(button)
			button.AnchorPoint, button.Position = Vector2.new(0.5, 0.5), position
		end
	end
	TouchTray.Layout()
end


task.spawn(function()
	local frame = playerGui:WaitForChild("ContextActionGui", math.huge):WaitForChild("ContextButtonFrame", math.huge)
	local waiting = false
	local function Bare(button: Instance)
		if not button:IsA("ImageButton") then return end
		button.ImageTransparency = 1
		for _, label in button:GetDescendants() do
			if label:IsA("TextLabel") then label.TextTransparency = 1 end
		end
		if waiting then return end
		waiting = true
		task.defer(function()
			waiting = false
			pcall(Layout)
		end)
	end
	for _, button in frame:GetChildren() do Bare(button) end
	frame.ChildAdded:Connect(Bare)
end)

for _, id in ORDER do HudLayout.Watch(id, Layout) end
HudLayout.EditChanged:Connect(Layout)
player:GetAttributeChangedSignal("InventoryOpen"):Connect(Layout)
task.spawn(function()
	playerGui:WaitForChild("GunButtons", math.huge):GetPropertyChangedSignal("Enabled"):Connect(Layout)
end)

while true do
	pcall(Layout)
	task.wait(0.5)
end
