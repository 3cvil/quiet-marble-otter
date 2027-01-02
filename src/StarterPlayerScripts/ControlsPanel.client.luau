

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AdminRanks = require(ReplicatedStorage:WaitForChild("AdminRanks"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local LocalPlayer = Players.LocalPlayer

local Client = ReplicatedStorage:WaitForChild("Client")
local ControlsLayout = require(Client:WaitForChild("ControlsLayout"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(Client:WaitForChild("TvSize"))
local THEME = UIStyle.Current()
local WHITE = Color3.new(1, 1, 1)
local KEY, KEY_GAP = 72, 10


local KEYBOARD_EXTRA = {
	{ "LMB", "Swing (hold for heavy)" }, { "RMB", "Block (melee)" }, { "E", "Use / interact" },
	{ "1-9", "Pick item" }, { "/", "Chat" }, { "Tab", "Players (hold)" }, { "Ctrl", "Shift lock" },
}
local GAMEPAD = {
	{ "RT", "Fire / swing (car: go)" }, { "LT", "Aim / block (car: brake)" }, { "X", "Use / reload" }, { "D-Up", "Fire mode (hold: light)" },
	{ "D-Right", "Rack" }, { "D-Left", "Unload" }, { "D-Down", "Lower gun (hold: drop item)" }, { "B", "Crouch (car: handbrake)" },
	{ "L3", "Sprint (car: horn)" }, { "Y", "Give up / put down" }, { "A", "Jump" }, { "R3", "Kick / bash (car: camera)" }, { "X", "Grab (fists)" }, { "LB / RB", "Pick item (hold: inventory)" },
	{ "D-Up", "Actions (no gun out)" }, { "D-Right", "Phone (no gun out)" }, { "D-Left", "Emotes (car: music)" },
	{ "Select", "Interaction Menu" },
}
local TOUCH = {
	{ "Tap", "Fire where you tap" }, { "Hold", "Heavy swing" }, { "Block", "Block (melee)" },
	{ "Kick", "Kick / bash with gun" }, { "Grab", "Grab (fists)" },
	{ "Left side", "Move" }, { "Drag", "Look around" }, { "Buttons", "Crouch, sprint, reload, emotes" },
}

local gui = UIStyle.Make("ScreenGui", { Name = "ControlsPanel", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 32,
	Parent = LocalPlayer:WaitForChild("PlayerGui") })
local backdrop = UIStyle.Make("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45,
	Text = "", AutoButtonColor = false, Modal = true, Visible = false, Parent = gui })
require(Client:WaitForChild("MenuPrompts"))(backdrop, "Visible")
local panel = UIStyle.Window("Controls", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = backdrop })
local close = UIStyle.TextButton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8),
	Size = UDim2.fromOffset(ControlsLayout.CLOSE, ControlsLayout.CLOSE), Parent = panel }, true)
local list = UIStyle.Make("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
	ScrollingDirection = Enum.ScrollingDirection.Y, Position = UDim2.fromOffset(ControlsLayout.EDGE, ControlsLayout.HEAD), Parent = panel })

local function Row(at: Vector2, wide: number, key: string, action: string)
	local row = UIStyle.Make("Frame", { Name = "Row", BackgroundTransparency = 1, Position = UDim2.fromOffset(at.X, at.Y), Size = UDim2.fromOffset(wide, 22), Parent = list })
	UIStyle.Dress(UIStyle.Make("TextLabel", { Name = "Key", Size = UDim2.new(0, KEY, 1, 0), FontFace = THEME.Bold, TextSize = 14, TextColor3 = WHITE, Text = key, Parent = row }), THEME.Small)
	UIStyle.Make("TextLabel", { Name = "Action", BackgroundTransparency = 1, Position = UDim2.fromOffset(KEY + KEY_GAP, 0), Size = UDim2.new(1, -KEY - KEY_GAP, 1, 0),
		FontFace = THEME.Font, TextSize = 15, TextColor3 = Color3.fromRGB(225, 225, 225), TextXAlignment = Enum.TextXAlignment.Left, Text = action, Parent = row })
end

local function Fill()
	list:ClearAllChildren()
	local preferred = UserInputService.PreferredInput
	local rows, wide = {}, 240
	if preferred == Enum.PreferredInput.Gamepad then
		rows, wide = GAMEPAD, 276
	elseif preferred == Enum.PreferredInput.Touch then
		rows, wide = TOUCH, 290
	else
		local staff = (LocalPlayer:GetAttribute("StaffLevel") or 0) >= AdminRanks.STAFF
		for _, key in PlayerSettings.Keys do
			if staff or not key.Staff then table.insert(rows, { PlayerSettings.KeyLabel(key.Id), key.Label }) end
		end
		for _, extra in KEYBOARD_EXTRA do table.insert(rows, extra) end
	end
	local page = ControlsLayout.Of(workspace.CurrentCamera.ViewportSize / TvSize.Window(), #rows, wide)
	panel.Size = UDim2.fromOffset(page.Width, page.Height)
	list.Size = UDim2.new(1, -ControlsLayout.EDGE - 4, 0, page.Body)
	list.CanvasSize = UDim2.fromOffset(0, page.Canvas)
	for i, row in rows do Row(ControlsLayout.At(page, i, wide), wide, row[1], row[2]) end
end
local function Refill() if backdrop.Visible then Fill() end end

local function Show(open: boolean)
	if open then Fill() end
	backdrop.Visible = open
end
local function Close() Show(false) end
local function Toggle()
	local interaction = LocalPlayer.PlayerGui:FindFirstChild("InteractionMenu")
	if not backdrop.Visible and interaction and interaction.Enabled then return end
	Show(not backdrop.Visible)
end

close.Activated:Connect(Close)
UIStyle.CloseOutside(backdrop, panel, Close)
require(Client:WaitForChild("PadClose"))(backdrop, "Visible", Close)
GuiService.MenuOpened:Connect(Close)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then task.defer(Close) end
end)


local toggleEvent = Instance.new("BindableEvent")
toggleEvent.Name = "Toggle"
toggleEvent.Parent = gui
toggleEvent.Event:Connect(Toggle)
require(ReplicatedStorage:WaitForChild("HudActions")).Register("Controls", 14, Toggle)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then return end
	if PlayerSettings.Is("Controls", input) and not LocalPlayer:GetAttribute("BindingKey") then Toggle() end
	if input.KeyCode == Enum.KeyCode.ButtonSelect then
		task.delay(0.4, function() if UserInputService:IsGamepadButtonDown(input.UserInputType, Enum.KeyCode.ButtonSelect) then Toggle() end end)
	end
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Refill)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Refill)
PlayerSettings.Changed:Connect(Refill)
