


local AvatarEditorService = game:GetService("AvatarEditorService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
if Hell.On() then return end

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local Folder = ReplicatedStorage:WaitForChild("DailyRewards")
local Rewards = require(Folder:WaitForChild("List"))
local RequestRF = Folder:WaitForChild("Request")
local THEME = UIStyle.Current()
local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local FONT, FONT_BOLD = THEME.Font, THEME.Bold
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 170, 170)
local DIM = Color3.fromRGB(105, 105, 110)
local GOLD = Color3.fromRGB(232, 186, 72)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local WEEK = 7


local PANEL_SIZE = Vector2.new(540, 352)

local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end
local function Text(text, size, props)
	local label = New("TextLabel", { BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, FontFace = FONT, TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left })
	for key, value in props do label[key] = value end
	UIStyle.Outline(label)
	return label
end

local gui = New("ScreenGui", { Name = "DailyRewards", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true, DisplayOrder = 7, Parent = PlayerGui })
local backdrop = New("TextButton", { Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), Parent = gui })
local panel = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true,
	Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y), Parent = gui })
UIStyle.Dress(panel, THEME.Panel)
local scale = New("UIScale", { Parent = panel })
local function Fit()
	local view = if gui.IgnoreGuiInset then workspace.CurrentCamera.ViewportSize else gui.AbsoluteSize
	if view.Y < 50 then return end
	scale.Scale = math.min(TvSize.Window(), (view.X - 24) / PANEL_SIZE.X, (view.Y - 16) / PANEL_SIZE.Y)
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
TvSize.Changed(Fit)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)

Text("Daily rewards", 22, { FontFace = FONT_BOLD, Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(200, 28), Parent = panel })
local weekLabel = Text("", 13, { FontFace = FONT_BOLD, TextColor3 = GREY, Position = UDim2.fromOffset(24, 188), Size = UDim2.fromOffset(200, 18), Parent = panel })



local hero = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 70), Size = UDim2.fromOffset(300, 110), Parent = panel },
	{ New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
local todayDay = Text("", 14, { FontFace = FONT_BOLD, TextColor3 = GREY, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), Parent = hero })
local todayLabel = Text("", 28, { FontFace = FONT_BOLD, TextWrapped = true, LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.Y,
	Size = UDim2.new(1, 0, 0, 0), Parent = hero })
local tomorrow = Text("", 14, { TextColor3 = GREY, LayoutOrder = 3, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y,
	Size = UDim2.new(1, 0, 0, 0), Parent = hero })
local claim = New("TextButton", { Text = "Claim", FontFace = FONT_BOLD, TextSize = 19, TextColor3 = THEME.Button.TextColor, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 99), Size = UDim2.fromOffset(176, 52), TextWrapped = true, Parent = panel })
UIStyle.Dress(claim, THEME.Button)
if THEME.Button.TextColor == WHITE then UIStyle.Outline(claim) end
claim:SetAttribute("PadFirst", true)

local bonusLabel = Text("", 13, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 156), Size = UDim2.fromOffset(176, 18), Parent = panel })
local function ShowBonus()
	local member = Players.LocalPlayer:GetAttribute("GroupMember") == true
	bonusLabel.Text = if member then "+25% community bonus" else "Group members: +25%"
	bonusLabel.TextColor3 = if member then GREEN else GREY
end
ShowBonus()
Players.LocalPlayer:GetAttributeChangedSignal("GroupMember"):Connect(ShowBonus)


local strip = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 210), Size = UDim2.new(1, -48, 0, 46), Parent = panel },
	{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
local cards = {}
for slot = 1, WEEK do
	local cell = New("Frame", { Size = UDim2.new(1 / WEEK, -6 * (WEEK - 1) / WEEK, 1, 0), LayoutOrder = slot, Parent = strip },
		{ New("UIStroke", { Name = "Today", Color = WHITE, Thickness = 1.5, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	UIStyle.Dress(cell, THEME.Row)
	local number = Text("", 15, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, -4), Parent = cell })
	local bar = New("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(0.5, 0, 0, 3),
		BackgroundColor3 = GOLD, BorderSizePixel = 0, Visible = false, Parent = cell }, { New("UICorner", { CornerRadius = UDim.new(0, 2) }) })
	cards[slot] = { Card = cell, Number = number, Bar = bar }
end


local extras = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 270), Size = UDim2.new(1, -48, 0, 44), Parent = panel },
	{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }) })
local function Extra(label)
	local button = UIStyle.TextButton(label, { TextSize = 13, TextWrapped = true, Size = UDim2.new(0.5, -4, 1, 0), Parent = extras }, true)
	UIStyle.Outline(button)
	return button
end
local GROUP_TEXT = "Join group, like, favourite: $5,000, +25% daily, +10% XP and pay"
local groupButton = Extra(GROUP_TEXT)
local favouriteButton = Extra("Like and favourite: free MP5K")

local message = Text("", 14, { TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -48, 0, 20), Parent = panel })

local state = nil
local function Countdown(seconds)
	local h, m = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
	return if h > 0 then ("Next in %dh %dm"):format(h, m) else ("Next in %dm"):format(math.max(m, 1))
end
local function Draw()
	if not state then return end
	local claimedUpTo = if state.CanClaim then state.Day - 1 else state.Day
	local first = (state.Day - 1) // WEEK * WEEK
	weekLabel.Text = ("Week %d of %d"):format(first // WEEK + 1, math.ceil(#Rewards / WEEK))
	for slot, c in cards do
		local day = first + slot
		local reward = Rewards[day]
		c.Card.Visible = reward ~= nil
		if not reward then continue end
		local claimed = day <= claimedUpTo
		c.Number.Text = if claimed then "✓" else tostring(day)
		c.Number.TextColor3 = if claimed then GREEN elseif day == state.Day then WHITE else DIM
		c.Card.Today.Enabled = day == state.Day and state.CanClaim
		c.Bar.Visible = reward.Big == true
	end

	local shown = if state.CanClaim then state.Day else state.Day + 1
	local reward = Rewards[(shown - 1) % #Rewards + 1]
	todayDay.Text = (if state.CanClaim then "Today, day %d" else "Next, day %d"):format((shown - 1) % #Rewards + 1)
	todayLabel.Text = reward and reward.Label or ""
	todayLabel.TextColor3 = if reward and reward.Big then GOLD else WHITE
	local after = Rewards[shown % #Rewards + 1]
	tomorrow.Text = if state.CanClaim and after then "Tomorrow: " .. after.Label else ""
	groupButton.Text = if state.GroupClaimed then "Group reward claimed" else GROUP_TEXT
	favouriteButton.Text = if state.GunWaiting then "Collect your free MP5K" elseif state.FavouriteClaimed then "MP5K collected" else "Like and favourite: free MP5K"
	groupButton.TextTransparency = if state.GroupClaimed then 0.5 else 0
	favouriteButton.TextTransparency = if state.FavouriteClaimed and not state.GunWaiting then 0.5 else 0
	claim.Text = if state.CanClaim then "Claim" else Countdown(state.SecondsLeft)
	claim.AutoButtonColor = state.CanClaim
	claim.TextTransparency = 0
	UIStyle.Dress(claim, if state.CanClaim then THEME.Button else THEME.Small)
	claim.TextColor3 = if state.CanClaim then THEME.Button.TextColor else GREY
end


local function Offset(): number
	local now = DateTime.now()
	local here = now:ToLocalTime()
	local as = DateTime.fromUniversalTime(here.Year, here.Month, here.Day, here.Hour, here.Minute, here.Second, here.Millisecond)
	return math.round((as.UnixTimestampMillis - now.UnixTimestampMillis) / 60000)
end
task.spawn(pcall, RequestRF.InvokeServer, RequestRF, "Clock", Offset())

local function Ask(action)
	local ok, success, text, data = pcall(RequestRF.InvokeServer, RequestRF, action, Offset())
	if not ok then return false, "No answer" end
	if type(data) == "table" then state = data Draw() end
	return success, text
end

local function SetOpen(open)
	gui.Enabled = open
	if open then
		message.Text = ""
		task.spawn(Ask, "Status")
	end
end

require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadMenu"))(gui, "Enabled")
gui:SetAttribute("Window", true)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled", true)

local claiming = false
claim.Activated:Connect(function()
	if claiming or not (state and state.CanClaim) then return end
	claiming = true
	local success, text = Ask("Claim")
	message.Text = text or ""
	message.TextColor3 = if success then GREEN else RED
	claiming = false
end)
local function Show(success, text)
	message.Text = text or ""
	message.TextColor3 = if success then GREEN else RED
end
groupButton.Activated:Connect(function()
	if not state or state.GroupClaimed then return end
	pcall(GroupService.PromptJoinAsync, GroupService, game.CreatorId)
	Show(Ask("Group"))
end)
favouriteButton.Activated:Connect(function()
	if not state then return end
	if state.GunWaiting then Show(Ask("CollectGun")) return end
	if state.FavouriteClaimed then return end
	AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
	local result = AvatarEditorService.PromptSetFavoriteCompleted:Wait()
	if result == Enum.AvatarPromptResult.Success then Show(Ask("Favourite")) end
end)
UIStyle.CloseButton(panel, function() SetOpen(false) end, { Position = UDim2.new(1, -14, 0, 12) })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(gui, "Enabled", function() SetOpen(false) end)
UIStyle.CloseOutside(backdrop, panel, function() SetOpen(false) end)

require(game:GetService("ReplicatedStorage"):WaitForChild("HudActions")).Register("Rewards", 5, function() SetOpen(not gui.Enabled) end)


local inCombat = false
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("InCombatUpdate", 20)
	if remote and remote:IsA("RemoteEvent") then remote.OnClientEvent:Connect(function(on) inCombat = on == true end) end
end)
task.spawn(function()
	local function Busy()
		return PlayerGui:FindFirstChild("Intro") or PlayerGui:FindFirstChild("MainMenu") or PlayerGui:FindFirstChild("JoinCover")
			or PlayerGui:FindFirstChild("LoadingScreen") or PlayerGui:FindFirstChild("KickedOut") or Player:GetAttribute("InCreator") or not Player.Character
	end

	local function Learning(): boolean
		if workspace:GetAttribute("Learn") then return true end
		return Player:GetAttribute("TutorialStep") ~= 0 and Player:GetAttribute("TutorialHidden") ~= true
	end
	local function Fighting(): boolean
		local tool = Player.Character and Player.Character:FindFirstChildOfClass("Tool")
		return inCombat or (tool ~= nil and tool:HasTag("Gun"))
	end

	local function Working(): boolean
		for _, doing in { "SeaRun", "CarDrop", "FoodRun", "CarryingCrate", "Racing", "Skydiving" } do
			if Player:GetAttribute(doing) then return true end
		end
		local humanoid = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.SeatPart ~= nil
	end

	local quiet = 0
	while quiet < 5 do
		task.wait(1)
		quiet = if Busy() or Learning() or Fighting() or Working() or Player:GetAttribute("PromptsCovered") then 0 else quiet + 1
	end
	Ask("Status")
	if game:GetService("RunService"):IsStudio() and not workspace:GetAttribute("TestDailyRewards") and not workspace:GetAttribute("StudioFresh") then return end
	if state and state.CanClaim then SetOpen(true) end
end)
