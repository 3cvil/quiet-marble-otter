




local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local DayNight = require(ReplicatedStorage:WaitForChild("DayNight"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local MenuRows = require(ReplicatedStorage:WaitForChild("MenuRows"))
local Look = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PhoneLook"))
local Places = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Places"))
local Nearest = Places.Nearest
local UISound = require(ReplicatedStorage.Client:WaitForChild("UISound"))
local PhoneApps = ReplicatedStorage.Client:WaitForChild("PhoneApps")
local scripts = script.Parent
local SetWaypoint = scripts:WaitForChild("MapClient"):WaitForChild("SetWaypoint", math.huge)

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui")

local function SetRoute(to: Vector2) SetWaypoint:Fire(to) end


local ROBOTO = "rbxasset://fonts/families/Roboto.json"
local theme = { Font = Font.new(ROBOTO), Bold = Font.new(ROBOTO, Enum.FontWeight.Bold) }
local LIGHT = Font.new(ROBOTO, Enum.FontWeight.Light)
local WHITE, GREY, DIM = Color3.fromRGB(236, 238, 243), Color3.fromRGB(176, 181, 192), Color3.fromRGB(118, 123, 134)
local GREEN, RED = Color3.fromRGB(129, 214, 152), Color3.fromRGB(242, 139, 130)
local ACCENT, INK = Color3.fromRGB(168, 199, 250), Color3.fromRGB(14, 30, 58)
local FIELD, PAGE = Color3.fromRGB(44, 47, 55), Color3.fromRGB(19, 20, 24)
local STATUS_H, NAV_H = 34, 38
local W, H = 290, 560

local function New(class: string, props: { [string]: any }, children: { Instance }?)
	local object = Instance.new(class)
	if object:IsA("ScrollingFrame") then object.Selectable = false end
	for k, v in props do
		if k ~= "Parent" then object[k] = v end
	end
	for _, child in children or {} do child.Parent = object end
	if props.Parent then object.Parent = props.Parent end
	return object
end
local function Corner(r: number) return New("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function Text(text: string, size: number, props: { [string]: any })
	local label = New("TextLabel", { BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = WHITE,
		FontFace = if size >= 18 then theme.Bold else theme.Font, TextXAlignment = Enum.TextXAlignment.Left })
	for k, v in props do label[k] = v end
	return label
end



local gui = New("ScreenGui", { Name = "Phone", ResetOnSpawn = false, DisplayOrder = 8, Enabled = false, Parent = PlayerGui })
local SHOWN, HIDDEN = UDim2.new(1, -24, 1, -24), UDim2.new(1, -24, 1, H + 40)
local BEZEL = 6
local body = New("Frame", { Active = true, AnchorPoint = Vector2.new(1, 1), Position = HIDDEN, Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = Color3.new(0, 0, 0), Parent = gui }, {
	Corner(32), New("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5 }, { New("UIGradient", { Rotation = 65, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(168, 173, 184)), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(72, 76, 84)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(52, 55, 62)), ColorSequenceKeypoint.new(1, Color3.fromRGB(138, 143, 154)) }) }) }),
})

for _, button in { { 0.2, 34 }, { 0.3, 64 } } do
	New("Frame", { Position = UDim2.new(1, 2, button[1], 0), Size = UDim2.fromOffset(2, button[2]), BackgroundColor3 = Color3.fromRGB(78, 81, 88),
		BorderSizePixel = 0, Parent = body })
end
TvSize.Grow(body)
local screen = New("Frame", { Position = UDim2.fromOffset(BEZEL, BEZEL), Size = UDim2.new(1, -2 * BEZEL, 1, -2 * BEZEL), ClipsDescendants = true,
	BackgroundColor3 = PAGE, Parent = body }, { Corner(26) })
local appBack = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PAGE, Visible = false, Parent = screen }, { Corner(26) })
local inks: { { any } } = {}
local function Inked(object: any, property: string?): any
	table.insert(inks, { object, property or "BackgroundColor3" })
	return object
end

local status = New("Frame", { Name = "Status", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, STATUS_H), ZIndex = 5, Parent = screen })
local clockLabel = Text("", 14, { Position = UDim2.fromOffset(18, 8), Size = UDim2.fromOffset(100, 18), FontFace = theme.Bold, ZIndex = 5, Parent = status })
Inked(clockLabel, "TextColor3")
New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = Color3.new(0, 0, 0),
	ZIndex = 5, Parent = status }, { Corner(7) })
for i = 1, 4 do
	Inked(New("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(1, -62 + (i - 1) * 5, 0, 23), Size = UDim2.fromOffset(3, 3 + i * 2),
		BackgroundColor3 = WHITE, BackgroundTransparency = if i == 4 then 0.65 else 0, BorderSizePixel = 0, ZIndex = 5, Parent = status }, { Corner(1) }))
end
local battery = Inked(New("Frame", { Position = UDim2.new(1, -37, 0, 12), Size = UDim2.fromOffset(19, 11), BackgroundColor3 = WHITE, BackgroundTransparency = 0.65,
	ZIndex = 5, Parent = status }, { Corner(3) }))
Inked(New("Frame", { Size = UDim2.fromScale(0.7, 1), BackgroundColor3 = WHITE, ZIndex = 6, Parent = battery }, { Corner(3) }))
Inked(New("Frame", { Position = UDim2.new(1, 1, 0.5, -2), Size = UDim2.fromOffset(2, 4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.4, BorderSizePixel = 0,
	ZIndex = 5, Parent = battery }))

local function NavKey(name: string, x: number): TextButton
	return New("TextButton", { Name = name, Text = "", BackgroundColor3 = WHITE, BackgroundTransparency = 1, AutoButtonColor = true,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x, 0, 1, -2), Size = UDim2.fromOffset(72, NAV_H - 4), ZIndex = 11, Parent = screen }, { Corner(17) })
end
local backKey, homeBar, endKey = NavKey("Back", 0.2), NavKey("Home", 0.5), NavKey("Close", 0.8)
local pages = {}
local function Page(name: string)


	local page = New("ScrollingFrame", { Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, STATUS_H),
		Size = UDim2.new(1, 0, 1, -STATUS_H - NAV_H), CanvasSize = UDim2.fromOffset(0, H - 2 * BEZEL - STATUS_H - NAV_H), ScrollBarThickness = 3,
		ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.6, ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false, Parent = screen })
	pages[name] = page
	return page
end
local open = false
local current = "Home"

local tint = New("UIGradient", { Rotation = 90, Enabled = false, Parent = appBack })
local plain = appBack.BackgroundColor3
local function Tint(top: Color3?, low: Color3?, reach: number?)
	tint.Enabled = top ~= nil
	appBack.BackgroundColor3 = if top then WHITE else plain
	if not top then return end
	local part = reach or 1
	local keys = { ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(1, if part >= 1 then top else low :: Color3) }
	if part < 1 then table.insert(keys, 2, ColorSequenceKeypoint.new(part, low :: Color3)) end
	tint.Color = ColorSequence.new(keys)
end
local skins: { [string]: { Top: Color3, Low: Color3 } } = {}
local BAR_INK = Color3.fromRGB(24, 26, 32)

local function InkBars(cover: Color3?)
	local skin = skins[current]
	local top, low = cover or (if skin then skin.Top else PAGE), cover or (if skin then skin.Low else PAGE)
	local function Over(back: Color3): Color3
		return if back.R * 0.3 + back.G * 0.59 + back.B * 0.11 > 0.55 then BAR_INK else WHITE
	end
	for _, item in inks do item[1][item[2]] = Over(if item[1]:IsDescendantOf(status) then top else low) end
end
local spoonify
local home
local app: any
local function Go(name: string)
	current = name
	local skin = skins[name]
	if skin then
		appBack.BackgroundColor3, tint.Enabled = Color3.new(1, 1, 1), true
		tint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, skin.Top), ColorSequenceKeypoint.new(0.5, skin.Top),
			ColorSequenceKeypoint.new(0.501, skin.Low), ColorSequenceKeypoint.new(1, skin.Low) })
	else
		local colour = Look.Colours[name]
		Tint(colour and colour:Lerp(PAGE, 0.5), PAGE, 0.4)
	end
	InkBars()
	if name == "Spoonify" then spoonify.Show() end
	appBack.Visible = name ~= "Home"
	for key, page in pages do page.Visible = key == name end
	home.Show()
	app.ShowSplash(name)
	if pages[name] and name ~= "Home" then app.Pick(pages[name]) end
	if open then player:SetAttribute("PhonePage", name) end
end

local function AppHeader(page: GuiObject, title: string, from: string?)
	local back = New("TextButton", { Text = "←", FontFace = theme.Font, TextSize = 24, TextColor3 = WHITE, BackgroundColor3 = WHITE, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(6, 8), Size = UDim2.fromOffset(38, 38), Parent = page }, { Corner(19) })
	back.Activated:Connect(function() Go(from or "Home") end)
	Text(title, 24, { Position = UDim2.fromOffset(48, 8), Size = UDim2.new(1, -64, 0, 38), Parent = page })
end




local function HoldPhone(on: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return end
	if not on then
		if character:FindFirstChild("Phone") then humanoid:UnequipTools() end
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local tool = backpack and backpack:FindFirstChild("Phone")
	if tool and not humanoid.SeatPart and not character:FindFirstChildOfClass("Tool") and not character:GetAttribute("OnFire") then humanoid:EquipTool(tool) end
end
local calls
local guide
local away = 0
local function SetOpen(on: boolean)
	if on == open then return end
	open = on
	UISound.Play(if on then "Open" else "Back")
	HoldPhone(on)
	if on then
		away += 1
		gui.Enabled = true
		Go(if calls.Active() then "Call" elseif guide.Wanted() then "Guide" else "Home")


		local view = workspace.CurrentCamera.ViewportSize.Y
		local short = view - GuiService:GetGuiInset().Y - 24 < H
		local gap = if short then 8 else 24
		body.Size = UDim2.fromOffset(W, if short then math.min(H, view - 2 * gap) else H)
		local aside = if TvSize.On() then TvSize.Edge() + 12 else gap
		SHOWN, HIDDEN = UDim2.new(1, -aside, 1, -gap), UDim2.new(1, -aside, 1, (H + 40) * TvSize.Window())
		body.Position = HIDDEN
	end
	local tween = TweenService:Create(body, TweenInfo.new(if on then 0.28 else 0.2, Enum.EasingStyle.Quart,
		if on then Enum.EasingDirection.Out else Enum.EasingDirection.In), { Position = if on then SHOWN else HIDDEN })
	tween:Play()
	if not on then
		tween.Completed:Once(function()
			if open then return end
			gui.Enabled = false
			player:SetAttribute("PhonePage", nil)
		end)
	end
	if not on then home.Edit(false) end
	calls.Refresh()
end
homeBar.Activated:Connect(function()
	if current == "Home" then
		if not home.Back() then SetOpen(false) end
	else
		Go("Home")
	end
end)
endKey.Activated:Connect(function() SetOpen(false) end)


local function Away(run: () -> ())
	local Client = ReplicatedStorage:WaitForChild("Client")
	local menus, keys, map = require(Client:WaitForChild("OpenMenus")), require(Client:WaitForChild("KeyMenu")), require(Client:WaitForChild("MapMarkers"))
	SetOpen(false)
	away += 1
	local mine, before, started = away, table.clone(menus), os.clock()
	run()
	task.spawn(function()
		local menu = nil
		repeat
			task.wait()
			for one in menus do
				if one ~= gui and one ~= "Hud" and not before[one] then menu = one end
			end
		until menu or away ~= mine or os.clock() - started > 3
		if not menu then return end
		local function Goal(): Vector2? local route = map.Route() return route and route[#route] end
		local goal, searching = Goal(), map.Searching
		repeat task.wait() until not menus[menu] or away ~= mine
		task.wait(0.05)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if away ~= mine or open or player:GetAttribute("WindowOpen") or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed")
			or keys.HitAt > started or Goal() ~= goal or map.Searching ~= searching or (player:GetAttribute("EmotedAt") or 0) > started then return end
		SetOpen(true)
	end)
end
local function Shortcut(scriptName: string)
	local target = scripts:FindFirstChild(scriptName)
	local event = target and target:FindFirstChild("Open")
	Away(function() if event then event:Fire() end end)
end





app = require(PhoneApps:WaitForChild("App"))({
	New = New, Text = Text, Corner = Corner, Page = Page, Skins = skins, Glass = screen, Bars = InkBars, Go = Go, Waypoint = SetRoute,
	IsOpen = function() return open end,
	Current = function() return current end,
	Route = function(to: Vector2)
		SetRoute(to)
		SetOpen(false)
	end,
})
local apps: { [string]: any } = {}
for _, name in { "Bank", "Messages", "Jobs", "Crew", "QuikClean", "Homes", "Cars", "Grow", "Runner", "Market", "Clock" } do
	apps[name] = require(PhoneApps:WaitForChild(name))(app)
end
calls = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PhoneCall"))({
	New = New, Text = Text, Corner = Corner, Page = Page, Go = Go, SetOpen = SetOpen, Theme = theme,
	Grey = GREY, Dim = DIM, Field = FIELD, Green = GREEN, Red = RED, IsOpen = app.IsOpen, Current = app.Current,
	Note = apps.Messages.Note, Problem = apps.Messages.Problem, Message = apps.Messages.Open, App = app,
})
app.Calls = calls
local function StepBack()
	local own = apps[if current == "Thread" then "Messages" else current]
	if current == "Home" then
		home.Back()
	elseif current == "Sound" then
		Go("Spoonify")
	elseif own and own.Back and own.Back() or current == "Spoonify" and spoonify.Back() then
		return
	else
		Go("Home")
	end
end
backKey.Activated:Connect(StepBack)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadMenu"))(gui, "Enabled", function()
	if current ~= "Home" then StepBack() elseif not home.Back() then SetOpen(false) end
end)
require(ReplicatedStorage.Client:WaitForChild("KeyMenu")).OnHit(gui, function() SetOpen(false) end)
gui:SetAttribute("OwnOpenSound", true)
require(ReplicatedStorage.Client:WaitForChild("MenuPrompts"))(gui, "Enabled", true)


local kit = { New = New, Text = Text, Corner = Corner, Page = Page, Header = AppHeader, Theme = theme,
	Grey = GREY, Field = FIELD, Accent = ACCENT, Ink = INK, White = WHITE, Tint = Tint,
	OpenSound = function() Go("Sound") end,
	Showing = function() return open and current == "Spoonify" end,
	Greeting = function()
		local hour = game:GetService("Lighting").ClockTime
		local hello = if hour >= 5 and hour < 12 then "Good morning" elseif hour >= 12 and hour < 18 then "Good afternoon" else "Good evening"
		return hello .. " " .. ShownAs.Name(player)
	end,
	PawnShop = function()
		local where = Nearest("Shop", "pawn")
		if not where then return end
		SetRoute(where)
		SetOpen(false)
	end }
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("SoundPage"))(kit)
spoonify = require(ReplicatedStorage.Client:WaitForChild("SpoonifyPage"))(kit)



local function Menu(name: string) return function() Away(function() HudActions.Run(name) end) end end
local APPS = {
	{ Name = "Bank", Run = apps.Bank.Show },
	{ Name = "Messages", Run = apps.Messages.Show },
	{ Name = "Map", Run = function() Shortcut("MapClient") end },
	{ Name = "Jobs", Run = apps.Jobs.Show },
	{ Name = "Guide", Run = function() Go("Guide") end },
	{ Name = "Crew", Run = apps.Crew.Show },
	{ Name = "QuikClean", Run = apps.QuikClean.Show },
	{ Name = "Spoonify", Run = function() Go("Spoonify") end },
	{ Name = "Homes", Run = apps.Homes.Show },
	{ Name = "Cars", Run = apps.Cars.Show },
	{ Name = "Grow", Run = apps.Grow.Show },
	{ Name = "Runner", Run = apps.Runner.Show },
	{ Name = "Market", Run = apps.Market.Show },
	{ Name = "Shop", Run = Menu("Shop") },
	{ Name = "Rewards", Run = Menu("Rewards") },
	{ Name = "Skills", Run = Menu("Skills") },
	{ Name = "Emotes", Run = Menu("Emotes") },
	{ Name = "Report", Run = Menu("Report") },
	{ Name = "Settings", Run = function() Shortcut("SettingsMenu") end },
	{ Name = "Customise", Run = function() home.Edit(true) end },
}
if Hell.On() then
	for i = #APPS, 1, -1 do
		if table.find({ "Shop", "Rewards", "Report" }, APPS[i].Name) then table.remove(APPS, i) end
	end
end
local function RunApp(name: string)
	for _, entry in APPS do if entry.Name == name then entry.Run() end end
end
home = require(ReplicatedStorage.Client:WaitForChild("PhoneHome"))({
	New = New, Text = Text, Corner = Corner, Theme = theme, Light = LIGHT, Screen = screen, Round = 26, StatusH = STATUS_H, NavH = NAV_H, Pages = pages, Apps = APPS, Go = Go,
	IsOpen = function() return open end,
	Current = function() return current end,
	Status = function(on: boolean) status.Visible = on end,
	Run = RunApp,
	Icon = Look.Icon,
})
guide = require(ReplicatedStorage.Client:WaitForChild("GuidePage"))({
	App = app, New = New, Corner = Corner, Screen = screen, Home = home, Run = RunApp,
	Close = function() SetOpen(false) end,
})
for key, icon in { [backKey] = "Left", [homeBar] = "Circle", [endKey] = "Square" } do
	Inked(home.Picture(icon, 17, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 11, Parent = key }), "ImageColor3")
end

task.spawn(function()
	while true do
		clockLabel.Text = DayNight.Format(DayNight.Clock())
		if open and current == "Home" then home.Update() elseif open and current == "Clock" then apps.Clock.Update() end
		task.wait(0.5)
	end
end)



require(scripts:WaitForChild("GameInputs")).Pressed("Phone", function()
	if not open and player:GetAttribute("WindowOpen") then return end
	SetOpen(not open)
end)



local function FreeTheKey(child: Instance)
	if child.Name ~= "Freecam" then return end
	local actions = game:GetService("ContextActionService")
	for _ = 1, 60 do
		if next(actions:GetBoundActionInfo("FreecamToggle")) then
			actions:UnbindAction("FreecamToggle")
			return
		end
		task.wait(0.5)
	end
end
PlayerGui.ChildAdded:Connect(FreeTheKey)
for _, child in PlayerGui:GetChildren() do task.spawn(FreeTheKey, child) end

local function ShowMusic()
	SetOpen(true)
	Go("Spoonify")
	spoonify.ShowPlaying()
end

game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name ~= "RadioPrompt" then return end
	ShowMusic()
end)
HudActions.Register("Phone", 4, function() SetOpen(not open) end)

for i, entry in APPS do
	if not table.find(MenuRows.Apps, entry.Name) then continue end
	HudActions.Register(entry.Name, 20 + i, function()
		SetOpen(true)
		Go("Home")
		entry.Run()
	end)
end
HudActions.Register("Tutorial", 8, function() HudActions.Run("Guide") end)

HudActions.Register("Music", 4.5, function()
	if open and (current == "Spoonify" or current == "Sound") then SetOpen(false) else ShowMusic() end
end)

local function WatchHands(character: Model)
	character.ChildAdded:Connect(function(child) if child:IsA("Tool") and child.Name == "Phone" then SetOpen(true) end end)
	character.ChildRemoved:Connect(function(child) if child:IsA("Tool") and child.Name == "Phone" then SetOpen(false) end end)
end
if player.Character then WatchHands(player.Character) end
player.CharacterAdded:Connect(WatchHands)
player.CharacterRemoving:Connect(function() SetOpen(false) end)
player:GetAttributeChangedSignal("InCreator"):Connect(function()
	if player:GetAttribute("InCreator") then SetOpen(false) end
end)
