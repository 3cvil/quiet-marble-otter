





local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()
local BOX = THEME.HudBox or THEME.Small
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)
local ROUND = 2

local player = Players.LocalPlayer
local SIZE = 44
local GAP = 12
local OPTIONS = { ["Invite friends"] = "i", Servers = "e" }

local TopbarIcons = {}
local actions: { [string]: { Key: string, Run: () -> (), Badge: TextLabel } } = {}

local gui = Instance.new("ScreenGui")
gui.Name = "TopbarIcons"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local row = Instance.new("Frame")
row.Name = "Row"
row.BackgroundTransparency = 1
row.AutomaticSize = Enum.AutomaticSize.X
row.Size = UDim2.fromOffset(0, SIZE)
row.Parent = gui
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, GAP)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Parent = row


local function Place()
	local inset = GuiService.TopbarInset
	local height = inset.Height
	local place = if height < SIZE then UDim2.fromOffset(104, 4) else UDim2.fromOffset(inset.Min.X + GAP, inset.Min.Y + math.max((height - SIZE * (if TvSize.On() then HudLayout.Size("Icons") else 1)) / 2, 0))
	HudLayout.Put("Icons", row, Vector2.zero, place, 1)
end

GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
	if not player:GetAttribute("PromptsCovered") then Place() end
end)
player:GetAttributeChangedSignal("PromptsCovered"):Connect(function()
	if not player:GetAttribute("PromptsCovered") then Place() end
end)
Place()


local function ShowRow()
	row.Visible = player:GetAttribute("MenuOpen") ~= true and player:GetAttribute("HudCovered") ~= true and player:GetAttribute("ScopeUp") ~= true
end
player:GetAttributeChangedSignal("ScopeUp"):Connect(ShowRow)
player:GetAttributeChangedSignal("MenuOpen"):Connect(ShowRow)
player:GetAttributeChangedSignal("HudCovered"):Connect(ShowRow)
ShowRow()


local function ShowKeys()
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and not UIStyle.Touch()
	for _, action in actions do
		local pad = action.Key == "Menu" and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		action.Badge.Text = if pad then "Select" else PlayerSettings.KeyLabel(action.Key)
		action.Badge.Visible = keyboard or pad
		action.Badge.Parent.Art.Position = UDim2.fromOffset(0, if action.Badge.Visible then -5 else 0)
	end
end
PlayerSettings.Changed:Connect(ShowKeys)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ShowKeys)
UserInputService.InputBegan:Connect(function(input, processed)

	if processed or UserInputService:GetFocusedTextBox() or player:GetAttribute("BindingKey") then return end
	for _, action in actions do
		if action.Key == "Menu" and player:GetAttribute("Training") then continue end
		if PlayerSettings.Is(action.Key, input) then action.Run() return end
	end
end)


local function Dress(button: any)
	local own, option = HudLayout.Get("Icons"), OPTIONS[button.Name]
	button.Visible = not option or own[option] == 1
	local style = table.clone(BOX)
	style.Color = HudLayout.Colour("Icons", style.Color)
	local round = own.k == ROUND
	if round then style.Corner = 999 end
	button.Key.Position = UDim2.new(0.5, 0, 1, if round then -4 else -1)
	button.Key.Size = if round then UDim2.fromOffset(24, 12) else UDim2.new(1, -4, 0, 12)
	if button.Tip.Visible then style.Transparency = THEME.Row.Selected end
	UIStyle.Dress(button, style)
	HudLayout.Fade("Icons", button)
end
HudLayout.Watch("Icons", function()
	for _, button in row:GetChildren() do
		if button:IsA("ImageButton") then Dress(button) end
	end
end)

function TopbarIcons.Add(name: string, icon: string | (Frame) -> (), order: number, onClick: () -> (), keyId: string)
	local old = row:FindFirstChild(name)
	if old then old:Destroy() end
	local button = Instance.new("ImageButton")
	button.Name = name
	button.LayoutOrder = order
	button.Size = UDim2.fromOffset(SIZE, SIZE)
	button.AutoButtonColor = false
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.Parent = button
	if type(icon) == "string" then
		local image = Instance.new("ImageLabel")
		image.Name = "Icon"
		image.BackgroundTransparency = 1
		image.Image = icon
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.fromOffset(24, 24)
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = art
	else
		icon(art)
	end
	local tip = Instance.new("TextLabel")
	tip.Name = "Tip"
	tip.Visible = false
	tip.AnchorPoint = Vector2.new(0.5, 0)
	tip.Position = UDim2.new(0.5, 0, 1, 6)
	tip.AutomaticSize = Enum.AutomaticSize.X
	tip.Size = UDim2.fromOffset(0, 24)
	tip.FontFace = THEME.Bold
	tip.TextSize = 14
	tip.TextColor3 = WHITE
	tip.Text = name
	UIStyle.Dress(tip, BOX)
	UIStyle.Outline(tip)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = tip
	tip.Parent = button
	button.MouseEnter:Connect(function()
		tip.Visible = true
		Dress(button)
	end)
	button.MouseLeave:Connect(function()
		tip.Visible = false
		Dress(button)
	end)
	local badge = Instance.new("TextLabel")
	badge.Name = "Key"
	badge.AnchorPoint = Vector2.new(0.5, 1)
	badge.BackgroundTransparency = 1
	badge.FontFace = THEME.Bold
	badge.TextScaled = true
	badge.TextColor3 = GREY
	badge.ZIndex = 2
	local most = Instance.new("UITextSizeConstraint")
	most.MinTextSize, most.MaxTextSize = 8, 12
	most.Parent = badge
	UIStyle.Outline(badge)
	badge.Parent = button
	actions[name] = { Key = keyId, Run = onClick, Badge = badge }
	ShowKeys()
	Dress(button)
	button.Activated:Connect(onClick)
	button.Parent = row
	return button
end

function TopbarIcons.Remove(name: string)
	actions[name] = nil
	local button = row:FindFirstChild(name)
	if button then button:Destroy() end
end


function TopbarIcons.DrawMenu(button: Frame)
	for i = 0, 8 do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(0.5, (i % 3 - 1) * 8, 0.5, (i // 3 - 1) * 8)
		dot.Size = UDim2.fromOffset(5, 5)
		dot.BackgroundColor3 = WHITE
		dot.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 2)
		corner.Parent = dot
		dot.Parent = button
	end
end


function TopbarIcons.DrawServers(button: Frame)
	for i = 0, 2 do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0)
		bar.Position = UDim2.new(0.5, 0, 0, 11 + i * 8)
		bar.Size = UDim2.fromOffset(24, 6)
		bar.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Color = WHITE
		stroke.Thickness = 1.6
		stroke.Parent = bar
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 2)
		corner.Parent = bar
		local light = Instance.new("Frame")
		light.AnchorPoint = Vector2.new(0, 0.5)
		light.Position = UDim2.new(0, 4, 0.5, 0)
		light.Size = UDim2.fromOffset(3, 3)
		light.BackgroundColor3 = WHITE
		light.BorderSizePixel = 0
		light.Parent = bar
		bar.Parent = button
	end
end

return TopbarIcons
