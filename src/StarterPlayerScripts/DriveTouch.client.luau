--!strict






local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BikeHorn = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("BikeHorn"))
local HudLayout = require(ReplicatedStorage.Client:WaitForChild("HudLayout"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local BLACK, WHITE, LIT = Color3.new(), Color3.new(1, 1, 1), Color3.fromRGB(205, 170, 90)
local MUSIC_ICON = "rbxassetid://113635755808249"
local KEY_ICON = "rbxassetid://79644309162993"
local WHEEL_WIDTH = 215
local FACE = 70
local STEP = 90


local function Dress(button: GuiObject)
	button.BackgroundColor3, button.BackgroundTransparency = BLACK, 0.5
	button:AddTag("KeepClear")
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then stroke.Color, stroke.Transparency, stroke.Thickness = WHITE, 0.6, 1.5 end
	local image = button:FindFirstChildOfClass("ImageLabel")
	if image then image.Name = "Icon" end
end

local function Place(button: GuiObject, x: number, y: number)
	button.AnchorPoint, button.Position, button.Size = Vector2.zero, UDim2.fromOffset(x, y), UDim2.fromOffset(FACE, FACE)
end


local function Word(button: GuiObject, word: string)
	local image = button:FindFirstChildOfClass("ImageLabel")
	if image then image.Position = UDim2.fromScale(0.5, 0.38) end
	local label = UIStyle.Label(word, 14, { Name = "Word", FontFace = UIStyle.Current().Bold, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.76), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Center, Parent = button })
	UIStyle.Outline(label)
end




local COVERED = { "HudCovered", "ListOverBar", "BarCovered" }
local function Cover(gui: ScreenGui)
	for _, name in COVERED do
		if player:GetAttribute(name) then gui.Enabled = false return end
	end
	gui.Enabled = true
end

local gunGui: ScreenGui? = nil
local gunChanged: (() -> ())? = nil

local function Tidy(gui: ScreenGui)
	local controls, misc, wheel = gui:WaitForChild("Controls", 5), gui:WaitForChild("Misc", 5), gui:WaitForChild("Wheel", 5)
	if not (controls and misc and wheel and controls:IsA("GuiObject") and misc:IsA("GuiObject")) then return end
	for _, name in { "GasButton", "BrakeButton", "HandBrakeButton", "NitroButton" } do
		local button = controls:FindFirstChild(name)
		if button and button:IsA("GuiObject") then
			Dress(button)
			UIStyle.Follow(button)
			if name == "NitroButton" then button.Visible = false end
		end
	end
	if wheel:IsA("GuiObject") then
		wheel.Size = UDim2.fromOffset(WHEEL_WIDTH, wheel.Size.Y.Offset)
		local label = wheel:FindFirstChild("WheelLabel")
		if label and label:IsA("GuiObject") then label.Size = UDim2.fromOffset(WHEEL_WIDTH, WHEEL_WIDTH) end
		wheel:AddTag("KeepClear")
	end


	misc.AnchorPoint, misc.Position, misc.Size = controls.AnchorPoint, controls.Position, controls.Size
	local exit, camera = misc:FindFirstChild("ExitButton"), misc:FindFirstChild("CycleCameraModeButton")
	if not (exit and exit:IsA("GuiButton") and camera and camera:IsA("GuiButton")) then return end
	Dress(exit)
	Dress(camera)
	Place(exit, STEP, 0)
	local above = 20 - STEP
	local tray: { GuiButton } = {}
	local open, armed = false, false
	local more = camera:Clone()
	local aside: { GuiObject } = {}
	local function Show()
		for _, button in tray do button.Visible = open end
		for _, button in aside do button.Visible = not armed end
		Place(exit, if armed then -STEP else STEP, if armed then above else 0)
		exit.Visible = not (armed and open)
		more.BackgroundColor3 = if open then LIT else BLACK
		for _, dot in more:GetChildren() do
			if dot.Name == "Dot" and dot:IsA("Frame") then dot.BackgroundColor3 = if open then BLACK else WHITE end
		end
	end
	local function Add(name: string, word: string, icon: string, x: number, y: number, press: () -> ())
		local button = camera:Clone()
		button.Name = name
		Place(button, x, y)
		local image = button:FindFirstChildOfClass("ImageLabel")
		if image then image.Image = icon end
		Word(button, word)
		button.Activated:Connect(function()
			open = false
			Show()
			press()
		end)
		button.Parent = misc
		table.insert(tray, button)
	end

	local horn = camera:Clone()
	horn.Name = "HornButton"
	Place(horn, 0, above)
	for _, icon in horn:GetDescendants() do
		if icon:IsA("ImageLabel") then icon:Destroy() end
	end
	local label = UIStyle.Label("Horn", 14, { Name = "Word", FontFace = UIStyle.Current().Bold, Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center, Parent = horn })
	UIStyle.Outline(label)
	horn.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch or input.UserInputState ~= Enum.UserInputState.Begin then return end
		BikeHorn.Press()
		local lifted: RBXScriptConnection
		lifted = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState ~= Enum.UserInputState.End and input.UserInputState ~= Enum.UserInputState.Cancel then return end
			lifted:Disconnect()
			BikeHorn.Release()
		end)
	end)
	horn.Parent = misc
	table.insert(aside, horn)
	UIStyle.Follow(horn)
	task.spawn(function()
		local mine = BikeHorn.Mine()
		for _ = 1, 20 do
			if mine then break end
			task.wait(0.1)
			mine = BikeHorn.Mine()
		end
		if mine and mine:GetAttribute("Bicycle") then label.Text = "Bell" end
	end)

	more.Name = "MoreButton"
	Place(more, -STEP, 20)
	local image = more:FindFirstChildOfClass("ImageLabel")
	if image then image:Destroy() end
	for i = -1, 1 do
		UIStyle.Make("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + i * 0.18, 0.5), Size = UDim2.fromScale(0.11, 0.11),
			BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = more }, { UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	more.Activated:Connect(function()
		open = not open
		Show()
	end)
	more.Parent = misc

	Add("MusicButton", "Music", MUSIC_ICON, -STEP, above, function() HudActions.Run("Music") end)
	Add("KeysButton", "Keys", KEY_ICON, -2 * STEP, 20, function() player:SetAttribute("KeysOpen", not player:GetAttribute("KeysOpen")) end)
	Place(camera, -2 * STEP, above)
	Word(camera, "Camera")
	table.insert(tray, camera)
	local brake, hand = controls:FindFirstChild("BrakeButton") :: GuiObject?, controls:FindFirstChild("HandBrakeButton")
	if hand and hand:IsA("GuiObject") then table.insert(aside, hand) end
	local function GunChanged()
		armed = false
		if brake and gunGui and gunGui.Enabled and not HudLayout.Editing() then
			armed = true
			player:SetAttribute("GunAtPedals", Vector3.new(brake.AbsolutePosition.X, brake.AbsolutePosition.Y, brake.AbsoluteSize.X))
		else
			player:SetAttribute("GunAtPedals", nil)
		end
		Show()
	end
	gunChanged = GunChanged
	if brake then brake:GetPropertyChangedSignal("AbsolutePosition"):Connect(GunChanged) end
	GunChanged()
	for _, button in { exit, more, table.unpack(tray) } :: { GuiObject } do UIStyle.Follow(button) end
end

task.spawn(function()
	local found = playerGui:WaitForChild("GunButtons", math.huge)
	if not found:IsA("ScreenGui") then return end
	gunGui = found
	found:GetPropertyChangedSignal("Enabled"):Connect(function() if gunChanged then gunChanged() end end)
end)

playerGui.ChildAdded:Connect(function(child)
	if child.Name == "TouchGui" and child:IsA("ScreenGui") and child:WaitForChild("Wheel", 2) then
		Cover(child)
		Tidy(child)
	end
end)

for _, name in COVERED do
	player:GetAttributeChangedSignal(name):Connect(function()
		for _, child in playerGui:GetChildren() do
			if child.Name == "TouchGui" and child:IsA("ScreenGui") and child:FindFirstChild("Wheel") then Cover(child) end
		end
	end)
end

playerGui.ChildRemoved:Connect(function(child)
	if child.Name ~= "TouchGui" or not child:FindFirstChild("Wheel") then return end
	gunChanged = nil
	player:SetAttribute("KeysOpen", nil)
	player:SetAttribute("GunAtPedals", nil)
end)
