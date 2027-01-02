

local fs = require("./gamefiles")
local luau = require("@lune/luau")
local task = require("@lune/task")
local roblox = require("@lune/roblox")
local Vector2, UDim2, Enum = roblox.Vector2, roblox.UDim2, roblox.Enum

type Fake = { [string]: any }
local function Signal(): Fake
	local list = {}
	return { Connect = function(_, fn) table.insert(list, fn) end, Fire = function(_, ...) for _, fn in list do fn(...) end end }
end

local function Thing(class: string, props: Fake?): Fake
	local values: Fake, signals, children, attributes = { ClassName = class, Visible = true }, {} :: Fake, {} :: { Fake }, {} :: Fake
	local thing: Fake
	local methods: Fake = {
		GetPropertyChangedSignal = function(_, name) signals[name] = signals[name] or Signal() return signals[name] end,
		GetAttribute = function(_, name) return attributes[name] end,
		SetAttribute = function(_, name, value) attributes[name] = value end,
		WaitForChild = function(_, name) for _, child in children do if child.Name == name then return child end end error(`no {name}`) end,
		FindFirstChild = function(_, name) for _, child in children do if child.Name == name then return child end end return nil end,
		GetChildren = function() return children end,
		ClearAllChildren = function() table.clear(children) end,
		Adopt = function(_, child) table.insert(children, child) end,
	}
	for _, name in { "Activated", "Event", "InputBegan", "MenuOpened", "Changed" } do values[name] = Signal() end
	thing = setmetatable({}, { __index = function(_, name) return if methods[name] ~= nil then methods[name] else values[name] end, __newindex = function(_, name, value)
		if values[name] == value then return end
		values[name] = value
		if name == "Parent" then value:Adopt(thing) end
		if signals[name] then signals[name]:Fire() end
	end }) :: any
	for name, value in props or {} do thing[name] = value end
	return thing
end

local function Run(view: Vector2, input: any)
	local gui, player = Thing("PlayerGui"), Thing("Player")
	player.PlayerGui = gui
	player.WaitForChild = nil
	local localPlayer = setmetatable({ PlayerGui = gui, WaitForChild = function() return gui end, GetAttribute = function() return nil end }, {}) :: any
	local uis, guiService, camera = Thing("UserInputService"), Thing("GuiService"), Thing("Camera", { ViewportSize = view })
	uis.PreferredInput = input
	uis.GetFocusedTextBox = function() return nil end
	local panelOf, prompts, back, registered = nil, 0, nil, nil
	local function Make(class, props) return Thing(class, props) end
	local style = { Make = Make, Dress = function() end, Current = function() return { Small = {} } end,
		TextButton = function(text, props) props.Text = text return Thing("TextButton", props) end,
		Window = function(title, props) props.Title = title panelOf = Thing("Frame", props) return panelOf end,
		CloseOutside = function(backdrop, _, close) backdrop.Activated:Connect(close) end }
	local keys = {}
	for i = 1, 33 do keys[i] = { Id = `Key{i}`, Label = `Does {i}`, Staff = i == 33 } end
	local modules: Fake = { UIStyle = style, AdminRanks = { STAFF = 1 }, PlayerSettings = { Keys = keys, KeyLabel = function(id) return id end, Changed = Signal(),
			Is = function(id, input) return id == "Controls" and input.KeyCode == Enum.KeyCode.K end },
		HudActions = { Register = function(_, _, run) registered = run end },
		MenuPrompts = function(_, property) assert(property == "Visible") prompts += 1 end,
		PadClose = function(_, _, close) back = close end,
		TvSize = { Window = function() return 1 end },
		ControlsLayout = luau.load(fs.readFile("src/ReplicatedStorage/Client/ControlsLayout.luau"), { environment = { Vector2 = Vector2, math = math } })() }
	local folder: Fake = {}
	folder.WaitForChild = function(_, name) return if name == "Client" then folder else assert(modules[name], name) end
	local services: Fake = { Players = { LocalPlayer = localPlayer }, ReplicatedStorage = folder, UserInputService = uis, GuiService = guiService }
	luau.load(fs.readFile("src/StarterPlayerScripts/ControlsPanel.client.luau"), { debugName = "ControlsPanel", environment = {
		game = { GetService = function(_, name) return assert(services[name], name) end }, workspace = { CurrentCamera = camera }, require = function(module) return module end, task = task,
		Vector2 = Vector2, UDim2 = UDim2, Color3 = roblox.Color3, Enum = Enum, Instance = { new = function(class) local thing = Thing(class) thing.Fire = function(_) thing.Event:Fire() end return thing end },
	} })()
	return { Gui = gui:FindFirstChild("ControlsPanel"), Panel = panelOf :: any, Back = back :: any, Toggle = registered :: any, Uis = uis, GuiService = guiService, Prompts = prompts, Camera = camera, PlayerGui = gui }
end

for _, case in { { 1280, 720, Enum.PreferredInput.KeyboardAndMouse, 39 }, { 1920, 1080, Enum.PreferredInput.KeyboardAndMouse, 39 }, { 1280, 720, Enum.PreferredInput.Gamepad, 18 },
	{ 667, 375, Enum.PreferredInput.Touch, 8 }, { 844, 390, Enum.PreferredInput.Touch, 8 }, { 667, 375, Enum.PreferredInput.KeyboardAndMouse, 39 } } do
	local view, count = Vector2.new(case[1], case[2]), case[4]
	local page = Run(view, case[3])
	local what = `{view}, {case[3]}`
	local backdrop, panel = page.Gui:FindFirstChild("Backdrop"), page.Panel
	assert(page.Prompts == 1 and backdrop.Visible == false, what .. ": it starts open")
	local close, list
	for _, child in panel:GetChildren() do
		if child.Text == "X" then close = child elseif child.Name == "List" then list = child end
	end
	assert(close and close.Visible and close.Size.X.Offset >= 44 and close.Size.Y.Offset >= 44, what .. ": no X a thumb can press")
	local function K() page.Uis.InputBegan:Fire({ KeyCode = Enum.KeyCode.K }, false) end
	for name, shut in { X = function() close.Activated:Fire() end, outside = function() backdrop.Activated:Fire() end, back = page.Back, K = K, button = page.Toggle,
		escape = function() page.GuiService.MenuOpened:Fire() end, window = function() panel.Visible = false task.wait() panel.Visible = true end } do
		K()
		assert(backdrop.Visible, `{what}: K didn't open it`)
		assert(#list:GetChildren() == count, `{what}: {#list:GetChildren()} controls`)
		assert(panel.AnchorPoint == Vector2.new(0.5, 0.5) and panel.Position == UDim2.fromScale(0.5, 0.5), what .. ": not in the middle")
		assert(panel.Size.X.Offset <= view.X - 24 and panel.Size.Y.Offset <= view.Y - 24, what .. ": off the screen")
		shut()
		assert(not backdrop.Visible, `{what}: {name} didn't close it`)
	end
end


local page = Run(Vector2.new(1280, 720), Enum.PreferredInput.KeyboardAndMouse)
local backdrop = page.Gui:FindFirstChild("Backdrop")
local actions = Thing("ScreenGui", { Name = "InteractionMenu", Enabled = true, Parent = page.PlayerGui })
page.Toggle()
assert(not backdrop.Visible, "opened over the Actions menu")
actions.Enabled = false
page.Toggle()
actions.Enabled = true
page.Toggle()
assert(not backdrop.Visible, "stuck open under the Actions menu")

local World = require("./fakegui")
for _, deferred in { false, true } do
	local world = World({ Deferred = deferred })
	local function Nothing() end
	world.Services.ContextActionService = { BindActionAtPriority = Nothing, UnbindAction = Nothing }
	world.Services.ContentProvider.RequestQueueSize = 0
	world.Services.GuiService.MenuOpened = world.Signal()
	world.Services.UserInputService.GetMouseLocation = function() return roblox.Vector2.zero end
	world.Services.UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	world.Services.Players.PlayerAdded, world.Services.Players.PlayerRemoving = world.Signal(), world.Signal()
	for _, path in { "ReplicatedStorage/ShopCatalog", "ReplicatedStorage/ShownAs", "ReplicatedStorage/GamepassIDs" } do world.Modules[path] = {} end
	world.Objects["StarterPlayerScripts/CrewClient"] = world.New("Folder")
	local MenuPrompts, actions = world.Require("Client/MenuPrompts"), world.Require("HudActions")
	for _, path in { "UIStyle", "Client/PadClose", "Client/HudLayout", "Client/HudFold", "Client/TopStack", "Client/UISound" } do world.Require(path) end
	local other = world.New("ScreenGui")
	other.Name, other.Enabled, other.Parent = "Other", false, world.Gui
	local inside = world.New("Frame")
	inside.Parent = other
	MenuPrompts(other, "Enabled")
	for _, menu in { { "SkillsMenu", "Skills", "SkillsMenu" }, { "CrewClient", "Crew", "CrewMenu" } } do
		world.Start(menu[1])
		local backdrop = world.Gui:FindFirstChild(menu[3]):FindFirstChild("Backdrop")
		local what = `{menu[2]}{if deferred then ", deferred" else ""}`
		actions.Run(menu[2])
		world.Run(0.2)
		assert(backdrop.Visible, what .. ": doesn't open")
		other.Enabled = true
		world.Run(0.2)
		assert(not backdrop.Visible, what .. ": its backdrop lies over the window opened after it")
		assert(other.Enabled and inside.Visible, what .. ": the window opened after it doesn't show")
		other.Enabled = false
		world.Run(0.2)
		actions.Run(menu[2])
		world.Run(0.2)
		assert(backdrop.Visible and backdrop:FindFirstChildOfClass("Frame").Visible, what .. ": doesn't open again")
		actions.Run(menu[2])
		world.Run(0.2)
		assert(not backdrop.Visible, what .. ": doesn't shut")
	end
end

print("controlspanel ok")
