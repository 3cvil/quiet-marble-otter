--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DayNight = require(ReplicatedStorage:WaitForChild("DayNight"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local HudSpec = require(ReplicatedStorage:WaitForChild("HudSpec"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local BLACK, WHITE, LIT = Color3.new(), Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)
local FACE, GAP = 52, 8

local gui = UIStyle.Make("ScreenGui", { Name = "HudShortcuts", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, Parent = player:WaitForChild("PlayerGui") })



local buttons: { [string]: TextButton } = {}

local function Make(id: string, name: string, action: string): TextButton
	local button = UIStyle.Make("TextButton", { Name = id, Size = UDim2.fromOffset(FACE, FACE), BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0,
		AutoButtonColor = false, Text = name, TextColor3 = WHITE, FontFace = UIStyle.Current().Bold, TextScaled = true, TextWrapped = true, Parent = gui }, {
		UIStyle.Make("UITextSizeConstraint", { MinTextSize = 11, MaxTextSize = 15 }),
		UIStyle.Make("UIPadding", { PaddingTop = UDim.new(0.19, 0), PaddingBottom = UDim.new(0.19, 0) }),
		UIStyle.Make("UIStroke", { Color = WHITE, Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	UIStyle.Outline(button)
	button.InputBegan:Connect(function() button.BackgroundColor3 = LIT end)
	button.InputEnded:Connect(function() button.BackgroundColor3 = HudLayout.Colour(id, BLACK) end)
	button.Activated:Connect(function()
		if not HudLayout.Editing() then HudActions.Run(action) end
	end)
	UIStyle.Follow(button)
	buttons[id] = button
	return button
end


local function Layout()
	local shown, biggest = {}, 1
	for _, id in HudSpec.Order do
		local action = HudSpec.Widgets[id].Action
		if not action then continue end
		if HudLayout.On(id) and (HudActions.Has(action) or HudLayout.Editing() ~= nil) then
			table.insert(shown, id)
			if not HudLayout.Moved(id) then biggest = math.max(biggest, HudLayout.Size(id)) end
		elseif buttons[id] then
			buttons[id].Visible = false
		end
	end
	local apart = FACE * biggest + GAP
	for i, id in shown do
		local spec = HudSpec.Widgets[id]
		local button = buttons[id] or Make(id, spec.Name, spec.Action :: string)
		button.Visible = true
		HudLayout.Button(id, button)
		HudLayout.Put(id, button, Vector2.new(0.5, 0.5), UDim2.new(0.5, math.round((i - (#shown + 1) / 2) * apart), 0.3, 0), 1)
	end
end

local queued = false
local function Later()
	if queued then return end
	queued = true
	task.defer(function()
		queued = false
		Layout()
	end)
end
for _, id in HudSpec.Order do
	if HudSpec.Widgets[id].Action then HudLayout.Watch(id, Later) end
end
HudActions.Changed:Connect(Later)




local clock = UIStyle.Label("", 18, { Name = "Clock", Size = UDim2.fromOffset(60, 22), TextXAlignment = Enum.TextXAlignment.Right, Visible = false, Parent = gui })
HudLayout.Put("Clock", clock, Vector2.new(1, 0), UDim2.new(1, -12, 0, 92), 1)
local ticking = false
HudLayout.Watch("Clock", function()
	clock.Visible = HudLayout.On("Clock")
	clock.TextColor3 = HudLayout.Colour("Clock", WHITE)
	HudLayout.Fade("Clock", clock)
	if ticking or not clock.Visible then return end
	ticking = true
	while clock.Visible do
		local minutes = math.floor(DayNight.Clock() * 60)
		clock.Text = string.format("%02d:%02d", minutes // 60, minutes % 60)
		task.wait(1)
	end
	ticking = false
end)



local COVERED = { "MenuOpen", "HudCovered", "InMenu", "InCreator" }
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
