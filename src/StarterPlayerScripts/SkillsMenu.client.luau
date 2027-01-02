


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local THEME = UIStyle.Current()

local player = Players.LocalPlayer
local FIELD = Color3.fromRGB(40, 40, 45)
local TEXT = Color3.fromRGB(236, 236, 236)
local MUTED = Color3.fromRGB(150, 150, 156)
local PANEL_SIZE = Vector2.new(460, 470)
local WIDE = Vector2.new(620, 340)
local MAX_LEVEL = 10

local SKILLS = {
	{ Name = "Health", Gives = "max health", Train = "Any exercise, running, healthy food" },
	{ Name = "Speed", Gives = "speed on foot", Train = "Running on foot, treadmills" },
	{ Name = "Stamina", Gives = "sprint time", Train = "Leg machines at the gym, running" },
	{ Name = "Control", Label = "Recoil Control", Gives = "less recoil and spread", Train = "Shooting, full auto most" },
	{ Name = "Power", Gives = "melee damage", Train = "Punching bags, landing hits" },
}

local function New(class: string, props: { [string]: any }, children: { Instance }?): any
	local object = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then object[key] = value end
	end
	for _, child in children or {} do child.Parent = object end
	object.Parent = props.Parent
	return object
end
local function Round(radius: number) return New("UICorner", { CornerRadius = UDim.new(0, radius) }) end
local function Text(props: { [string]: any })
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or THEME.Font
	props.TextColor3 = props.TextColor3 or TEXT
	props.TextSize = props.TextSize or 15
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return New("TextLabel", props)
end

local gui = New("ScreenGui", { Name = "SkillsMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") })
local backdrop = New("TextButton", {
	Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
	Text = "", AutoButtonColor = false, Modal = true, Visible = false, Parent = gui,
})
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(backdrop, "Visible")
local panel = New("Frame", {
	Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y),
	Active = true, Parent = backdrop,
})
UIStyle.Dress(panel, THEME.Panel)
local scale = New("UIScale", { Parent = panel })
local short = false
local rows = {}
local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	short = view.Y - 24 < PANEL_SIZE.Y
	local size = if short then WIDE else PANEL_SIZE
	panel.Size = UDim2.fromOffset(size.X, size.Y)
	scale.Scale = math.min(TvSize.Window(), (view.X - 24) / size.X, (view.Y - 24) / size.Y)
	for i, row in rows do
		local right = short and i % 2 == 0
		row.Position = if short then UDim2.new(if right then 0.5 else 0, if right then 12 else 22, 0, 66 + (i - 1) // 2 * 92) else UDim2.fromOffset(22, 78 + (i - 1) * 76)
		row.Size = if short then UDim2.new(0.5, -34, 0, 84) else UDim2.new(1, -44, 0, 68)
	end
end

Text({ Text = "Skills", FontFace = THEME.Bold, TextSize = 24, Position = UDim2.fromOffset(22, 16), Size = UDim2.fromOffset(200, 28), Parent = panel })
Text({ Text = "+1.5% a level", TextColor3 = MUTED, TextSize = 14, Position = UDim2.fromOffset(22, 46), Size = UDim2.fromOffset(400, 18), Parent = panel })

local refreshers = {}
for i, skill in SKILLS do
	local row = New("Frame", { BackgroundTransparency = 1, Parent = panel })
	table.insert(rows, row)
	Text({ Text = skill.Label or skill.Name, FontFace = THEME.Bold, TextSize = 18, Size = UDim2.new(0.5, 0, 0, 22), Parent = row })
	local level = Text({ FontFace = THEME.Bold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 22), Parent = row })
	local bar = New("Frame", { BackgroundColor3 = FIELD, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 10), Parent = row }, { Round(5) })
	local fill = New("Frame", { BackgroundColor3 = TEXT, Size = UDim2.fromScale(0, 1), Parent = bar }, { Round(5) })
	local info = Text({ TextColor3 = MUTED, TextSize = 14, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 38), Parent = row })
	table.insert(refreshers, function()
		local n = player:GetAttribute("Skill" .. skill.Name .. "Level") or 0
		local progress = player:GetAttribute("Skill" .. skill.Name .. "Progress") or 0
		level.Text = if n >= MAX_LEVEL then "Level 10 (max)" else ("Level %d / %d"):format(n, MAX_LEVEL)
		fill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
		info.Text = ("+%g%% %s%s%s"):format(n * 1.5, skill.Gives, if short then "\n" else ".  Train: ", skill.Train)
	end)
end

Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
TvSize.Changed(Fit)

local function Refresh()
	for _, refresh in refreshers do refresh() end
end
player.AttributeChanged:Connect(function(name)
	if backdrop.Visible and name:sub(1, 5) == "Skill" then Refresh() end
end)

local function SetOpen(open: boolean)
	backdrop.Visible = open
	if open then Refresh() end
end
UIStyle.CloseButton(panel, function() SetOpen(false) end, { Position = UDim2.new(1, -10, 0, 8) })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(backdrop, "Visible", function() SetOpen(false) end)
UIStyle.CloseOutside(backdrop, panel, function() SetOpen(false) end)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then task.defer(SetOpen, false) end
end)

require(game:GetService("ReplicatedStorage"):WaitForChild("HudActions")).Register("Skills", 6, function() SetOpen(not backdrop.Visible) end)


local function UpdateShown()
	gui.Enabled = not player:GetAttribute("InCreator")
end
player:GetAttributeChangedSignal("InCreator"):Connect(UpdateShown)
UpdateShown()
