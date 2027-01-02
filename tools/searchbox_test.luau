


local process, roblox = require("@lune/process"), require("@lune/roblox")
local World = require("./fakegui")
local UDim2, Vector2, Vector3 = roblox.UDim2, roblox.Vector2, roblox.Vector3

local problems, checks = {}, 0
local function Check(ok, what) checks += 1 if not ok and not table.find(problems, what) then table.insert(problems, what) end end

local EVENTS, CLIENT = "ReplicatedStorage/RemoteEvents/", "ReplicatedStorage/Client/"
local function Nothing() end
local Anything
Anything = setmetatable({}, { __index = function() return Anything end, __call = function() return Anything end })

local late = false
local function Fresh(wide, high, touch)
	local world = World({ Width = wide, Height = high, Touch = touch, Deferred = late })
	for _, name in { "MenuPrompts", "PadClose", "UISound", "ScrapPrices", "CarPictures", "CarHealth" } do world.Modules[CLIENT .. name] = Anything end
	world.Modules[CLIENT .. "StarterGun"] = { For = Nothing, Ring = Nothing }
	world.Modules[CLIENT .. "CarPictures"] = { Get = Nothing }
	world.Modules[CLIENT .. "CarCall"] = { Mine = function() return 250 end }
	world.Modules[CLIENT .. "Afford"] = setmetatable({ Can = function() return true end, Funds = function() return 1000 end }, { __index = function() return Nothing end })
	world.Modules["ReplicatedStorage/Hell"] = setmetatable({ Price = function(n) return n end }, { __index = function() return function() return false end end })
	world.Modules["ReplicatedStorage/Fresh"] = Anything
	world.Modules["ReplicatedStorage/DragCursor"] = Anything
	world.Modules["ReplicatedStorage/HudActions"] = Anything
	world.Services.ContextActionService = Anything
	world.Services.ProximityPromptService = setmetatable({}, { __index = function(self, key) self[key] = world.Signal() return self[key] end })
	world.Player._d.Extra.CharacterAdded = world.Signal()
	local body, root = world.New("Folder"), world.New("Part")
	root.Name, root.Parent = "HumanoidRootPart", body
	local humanoid = world.New("Humanoid")
	humanoid._d.Extra.Health, humanoid.Parent = 100, body
	world.Services.UserInputService.MouseBehavior, world.Services.UserInputService.MouseIconEnabled = roblox.Enum.MouseBehavior.Default, true
	root._d.Extra.Position = Vector3.zero
	world.Player._d.Extra.Character = body
	world.Answer = function() return false end
	return world
end
local function Shown(object)
	while object and not object:IsA("ScreenGui") do
		if object:IsA("GuiObject") and not object.Visible then return false end
		object = object.Parent
	end
	return object ~= nil and object.Enabled
end
local function Find(gui, name) return assert(gui:FindFirstChild(name, true), "no " .. name) end
local function Says(gui, text)
	for _, object in gui:GetDescendants() do if object:IsA("TextLabel") and object.Text == text and Shown(object) then return true end end
	return false
end

local function Listed(list)
	local names = {}
	for _, row in list:GetChildren() do
		if not row:IsA("GuiButton") or not row.Visible then continue end
		for _, label in row:GetDescendants() do if label:IsA("TextLabel") then names[label.Text] = true end end
		names[row.Name] = true
	end
	return names
end
local function Count(list)
	local count = 0
	for _, row in list:GetChildren() do if row:IsA("GuiButton") and row.Visible then count += 1 end end
	return count
end
local function Type(world, gui, text)
	local open, box = Find(gui, "OpenSearch"), Find(gui, "Search")
	if Shown(open) then open.Activated:Fire() end
	box:CaptureFocus()
	box.Text = text
	world.Run(0.2)
end
local function Leave(world, gui)
	Find(gui, "Search"):ReleaseFocus()
	world.Run(0.1)
end


local function Clear(world, gui, what)
	world.Run(0.1)
	local seen = 0
	for _, name in { "Search", "OpenSearch" } do
		local mine = Find(gui, name)
		if not Shown(mine) then continue end
		seen += 1
		local x, y, w, h = world.Rect(mine)
		Check(h >= 43.5 and w >= 43.5, `{what}: {name} is {w} x {h}`)
		local px, _, pw = world.Rect(mine.Parent)
		Check(x >= px - 0.5 and x + w <= px + pw + 0.5, `{what}: {name} sticks out of its row`)
		for _, other in gui:GetDescendants() do
			if other == mine or other:IsDescendantOf(mine) or mine:IsDescendantOf(other) or not Shown(other) then continue end
			if not (other:IsA("TextButton") or other:IsA("TextBox") or (other:IsA("TextLabel") and other.Text ~= "")) then continue end
			local ox, oy, ow, oh = world.Rect(other)
			if ow >= world.Rect(mine.Parent) and other:IsA("TextButton") and other.Text == "" and ow > 600 then continue end
			if other:IsA("TextLabel") then
				local size = other.TextSize
				local limit = other:FindFirstChildOfClass("UITextSizeConstraint")
				if other.TextScaled then size = math.min(oh, if limit then limit.MaxTextSize else 100) end
				local words = math.min(ow, #other.Text * size * 0.5)
				if other.TextXAlignment.Name == "Right" then ox += ow - words elseif other.TextXAlignment.Name == "Center" then ox += (ow - words) / 2 end
				ow = words
			end
			local across, down = math.min(x + w, ox + ow) - math.max(x, ox), math.min(y + h, oy + oh) - math.max(y, oy)
			Check(across <= 1 or down <= 1, `{what}: {name} is over {other.Name} "{other.Text}" by {math.round(across)} x {math.round(down)}`)
		end
	end
	Check(seen == 1, `{what}: {seen} search boxes and buttons at once`)
	local first = world.Require("Client/KeyMenu").First(gui)
	Check(first and not first:GetAttribute("PadLast"), `{what}: the keyboard starts on {first and first.Name}`)
end
local function Fold(world, gui, what)
	Clear(world, gui, what)
	local open = Find(gui, "OpenSearch")
	if Shown(open) then
		open.Activated:Fire()
		Clear(world, gui, what .. " opened")
		Check(Find(gui, "Search"):IsFocused(), what .. ": opening it doesn't start typing")
		Leave(world, gui)
		Check(Shown(open), what .. ": left empty, it stays open")
	end
end


local function Keyboard(world, gui, what, list, high)
	local before, input, open = list.Size, world.Services.UserInputService, Find(gui, "OpenSearch")
	if Shown(open) then open.Activated:Fire() end
	Find(gui, "Search"):CaptureFocus()
	Find(gui, "Search").Text = "a"
	world.Run(0.1)
	local searching = list.Size
	input.OnScreenKeyboardVisible = true
	for _, share in { 0.8, 0.55 } do
		input.OnScreenKeyboardPosition = Vector2.new(0, high * share)
		input:GetPropertyChangedSignal("OnScreenKeyboardPosition"):Fire()
	end
	world.Run(0.1)
	local _, top, _, tall = world.Rect(list)
	Check(top + tall + 58 <= high * 0.55 + 1 and tall >= 44, `{what}: with the keyboard up the list goes from {top} to {top + tall}`)
	Leave(world, gui)
	input.OnScreenKeyboardVisible = false
	Check(list.Size == searching, what .. ": the list stays short")
	Find(gui, "ClearSearch").Activated:Fire()
	world.Run(0.1)
	Check(list.Size == before, what .. ": the list isn't as it was before the search")
end

local LOOK = { Skin = "8D5524", Hair = 0, HairColour = "Natural", FacialHair = 0, Face = 0, Shirt = 0, Pants = 0, Hat = 0, Mask = 0, Neck = 0, Grill = 0, Bag = 0,
	Shoes = 0, Watch = 0, Ear = 0, Audio = 0, Glasses = 0, Vest = 0, Belt = 0, Head = "Standard", Height = 1, Build = 1 }

local WINDOWS = {}

local function Catalogue(world)
	local pages = { Pistols = { "Glock 17", "Colt Python" }, SMGs = { "MP5" }, Shotguns = { "Remington 870" }, Rifles = { "AR-15", "AK-47" }, Melee = { "Machete" }, Medical = { "Bandage" },
		["Heavy Guns"] = { "Minigun" }, Explosives = { "Molotov" }, Gear = { "Heavy Armour" }, Ammo = {} }
	local function Item(name, category)
		local tool = world.New("Tool")
		tool.Name = name
		return { Name = name, Base = name, Category = category, Kind = "Melee", Variant = "Standard", Price = 500, Level = 0, Tool = tool }
	end
	local lists = {}
	for category, names in pages do
		lists[category] = {}
		for i, name in names do lists[category][i] = { Base = name, Variants = { Item(name, category) } } end
	end
	table.insert(lists.Rifles[1].Variants, Item("Silenced AR-15", "Rifles"))
	return setmetatable({
		Stores = { Mo = { Categories = { "Pistols", "SMGs", "Melee", "Medical", "Ammo" }, BuysBack = true, Legal = true }, Hollis = { Categories = { "Rifles", "Shotguns", "Medical", "Ammo" }, BuysBack = true, Legal = true },
			Jeoffrey = { Categories = { "Heavy Guns", "Explosives", "Gear", "Ammo" } } },
		Ammo = { { Id = "Pistol", Kind = "Pistol", Name = "Pistol rounds", Rounds = 30, Price = 60, Stores = { Mo = true, Hollis = true, Jeoffrey = true } },
			{ Id = "RifleAP", Kind = "Rifle/AP", Name = "Armour-piercing rifle rounds", Rounds = 30, Price = 540, Stores = { Mo = true, Hollis = true } } },
		AMMO_BULK = { { Boxes = 5, Off = 0.05 } }, MAX_AMMO_BUY = 1000, Categories = { "Pistols" },
		List = function(category) return lists[category] end, PriceFor = function(_, item) return item.Price end, AmmoCost = function() return 60 end,
		Format = function(n) return "$" .. n end, Cost = function(n) return "$" .. n end, PlayerLevel = function() return 5 end, AmmoLevel = function() return 0 end, AmmoOff = function() return 0 end,
	}, { __index = function() return Nothing end })
end
function WINDOWS.Guns(wide, high, touch)
	local world = Fresh(wide, high, touch)
	for _, name in { "GunSounds", "GunModVisuals", "BarrelWear" } do world.Modules["ReplicatedStorage/" .. name] = Anything end
	world.Modules["ReplicatedStorage/ShopCatalog"], world.Objects["ReplicatedStorage/ShopPreviews"] = Catalogue(world), world.New("Folder")
	world.Services.MarketplaceService = setmetatable({ PromptGamePassPurchaseFinished = world.Signal(), PromptProductPurchaseFinished = world.Signal() }, { __index = function() return Nothing end })
	world.Start("GunStoreClient")
	local gui, Catalog = world.Gui:FindFirstChild("GunStore"), world.Require("ShopCatalog")
	for key, store in Catalog.Stores do
		local what = `{key} {wide}x{high}`
		world.Remote(EVENTS .. "OpenGUI/GunStore"):Fire(true, "Hollis Hunting & Rifle", Vector3.zero, 17, key)
		world.Run(0.2)
		Check(gui.Enabled, what .. " doesn't open")
		Fold(world, gui, what)
		local lists = {}
		for _, object in gui:GetDescendants() do if object:IsA("ScrollingFrame") then table.insert(lists, object) end end
		local list = lists[2]
		if touch then Keyboard(world, gui, what, list, high) end

		for _, object in gui:GetDescendants() do
			if object:IsA("TextLabel") and object.Text == "Upgrade" and object.Parent:IsA("TextButton") and Shown(object) then object.Parent.Activated:Fire() break end
		end
		world.Run(0.1)
		Check(Says(gui, "Pick a gun"), what .. ": the Upgrade page doesn't open")
		Type(world, gui, "zzz")
		Check(Says(gui, "Nothing found") and not Says(gui, "Pick a gun"), what .. ": asks for a gun beside Nothing found")

		for _, category in store.Categories do
			local entry = Catalog.List(category)[1]
			if not entry then continue end
			Type(world, gui, entry.Base:lower())
			Check(Listed(list)[entry.Base], `{what}: "{entry.Base}" doesn't find it`)
		end
		for _, product in Catalog.Ammo do
			if not product.Stores[key] then continue end
			Type(world, gui, "ammo " .. product.Name)
			local found = false
			for text in Listed(list) do found = found or string.sub(text, 1, #product.Name) == product.Name end
			Check(found, `{what}: no {product.Name}`)
			break
		end
		Type(world, gui, "zzz")
		Check(Count(list) == 0 and Says(gui, "Nothing found"), what .. ": something for zzz")

		local category = store.Categories[2] or store.Categories[1]
		for _, object in gui:GetDescendants() do
			if object:IsA("TextLabel") and object.Text == category and object.Parent:IsA("TextButton") and Shown(object) then object.Parent.Activated:Fire() break end
		end
		world.Run(0.2)
		Check(Find(gui, "Search").Text == "" and Count(list) == #Catalog.List(category), `{what}: {category} after a search shows {Count(list)}`)
		Type(world, gui, "a")
		gui.Enabled = false
		world.Run(0.1)
		Check(Find(gui, "Search").Text == "" and world.Focus == nil, what .. ": closing keeps the words")
	end
	return world
end
function WINDOWS.Clothes(wide, high, touch)
	local world = Fresh(wide, high, touch)
	world.Modules[CLIENT .. "BodyPreview"] = { new = function(props)
		local view = world.New("ViewportFrame")
		for key, value in props do view[key] = value end
		return { View = view, Show = Nothing, Clear = Nothing }
	end }
	world.Modules["ReplicatedStorage/Wearables"] = { Preview = function()
		local model = world.New("Model")
		model._d.Extra.GetBoundingBox = function() return roblox.CFrame.new(), Vector3.one end
		return model
	end }
	world.Modules["ReplicatedStorage/ShopCatalog"] = { Format = function(n) return "$" .. n end, Cost = function(n) return "$" .. n end, PlayerLevel = function() return 5 end }
	world.Start("ClothingStoreClient")
	local gui, Outfits = world.Gui:FindFirstChild("ClothingStore"), world.Require("Outfits")
	for key, store in Outfits.Stores do
		local what = `{store.Name} {wide}x{high}`
		world.Remote(EVENTS .. "Outfits/Open"):Fire(key, store.Name, { Items = {}, Faces = {}, Hair = {}, Masks = {} }, LOOK, true, nil, nil)
		world.Run(0.2)
		Fold(world, gui, what)
		local grid
		for _, object in gui:GetDescendants() do if object:IsA("ScrollingFrame") and object:FindFirstChildOfClass("UIGridLayout") then grid = object end end
		if touch then Keyboard(world, gui, what, grid, high) end
		local last = {}
		for _, item in store.Items do last[item.Slot] = item end
		for slot, item in last do
			Type(world, gui, item.Name)
			Check(Listed(grid)[item.Name], `{what}: "{item.Name}" ({slot}) isn't found`)
		end
		Type(world, gui, "zzz")
		Check(Count(grid) == 0 and Says(gui, "Nothing found"), what .. ": something for zzz")

		for slot in last do
			local row = gui:FindFirstChild(slot, true)
			if not row or not Shown(row) then continue end
			local wanted = 0
			for _, item in store.Items do if item.Slot == slot then wanted += 1 end end
			row.Activated:Fire()
			world.Run(0.2)
			Check(Find(gui, "Search").Text == "" and Count(grid) == wanted and not Says(gui, "Nothing found"), `{what}: {slot} after a search shows {Count(grid)}`)
			break
		end
		Type(world, gui, "a")
		gui.Enabled = false
		world.Run(0.1)
		Check(Find(gui, "Search").Text == "", what .. ": closing keeps the words")
	end
	return world
end
function WINDOWS.Dealer(wide, high, touch)
	local world = Fresh(wide, high, touch)
	world.Modules["ReplicatedStorage/ShopCatalog"] = { Format = function(n) return "$" .. n end }
	world.Start("CarDealerMenu")
	local gui
	for _, one in world.Gui:GetChildren() do if one:FindFirstChild("Search", true) then gui = one end end
	local cars = { { Name = "Tempo '95", Price = 900, About = "Saloon, 4 seats" }, { Name = "Grey Hauler", Price = 4000, About = "Pickup, 2 seats", Mine = true }, { Name = "Vesper 250", Price = 700, About = "Motorbike, 2 seats" } }
	local function Open() world.Remote(EVENTS .. "OpenGUIRE"):Fire("CarDealer", true, cars, "Vehicle dealership") world.Run(0.2) end
	Open()
	local what = `dealer {wide}x{high}`
	assert(gui.Enabled, "the dealer doesn't open")
	Clear(world, gui, what)
	local list
	for _, object in gui:GetDescendants() do if object:IsA("ScrollingFrame") then list = object end end
	for typed, wanted in { ["tempo 95"] = "Tempo '95", ["hauler gray"] = "Grey Hauler", owned = "Grey Hauler", motorbikes = "Vesper 250", ["  VESPER250 "] = "Vesper 250" } do
		Type(world, gui, typed)
		Check(Count(list) == 1 and Listed(list)[wanted], `{what}: "{typed}" doesn't find only {wanted}`)
	end
	Type(world, gui, "?!")
	Check(Count(list) == 3, what .. ": punctuation hides them")
	Type(world, gui, "zzz")
	Check(Says(gui, "Nothing found"), what .. ": nothing said for zzz")
	Open()
	Check(Count(list) == 0 and Says(gui, "Nothing found"), what .. ": a new list forgets the words")
	gui.Enabled = false
	Open()
	Check(Count(list) == 3 and not Says(gui, "Nothing found"), what .. ": opened again it's still searching")
	Keyboard(world, gui, what, list, high)
	return world
end
function WINDOWS.Flea(wide, high, touch)
	local world = Fresh(wide, high, touch)
	world.Modules["ReplicatedStorage/ShopCatalog"] = { Format = function(n) return "$" .. n end }
	local sneakers = 2
	world.Answer = function()
		return { Rows = { { Name = "ATM", Sells = false, Sell = 100, Held = 1, Left = 0, Way = 1 }, { Name = "Lettuce Crate", Sells = true, Buy = 50, Sell = 40, Held = 0, Left = 3, Way = 1 },
			{ Name = "Fake Sneakers", Sells = true, Buy = 50, Sell = 40, Held = sneakers, Left = 3, Way = 1 } } }
	end
	world.Start("FleaMenu")
	local gui, what = world.Gui:FindFirstChild("FleaMenu"), `flea market {wide}x{high}`
	local prompt = world.New("ProximityPrompt")
	prompt.Name = "FleaPrompt"
	prompt:SetAttribute("Tab", "Buy")
	world.Environment.task.spawn(function() world.Services.ProximityPromptService.PromptTriggered:Fire(prompt, world.Player) end)
	world.Run(0.5)
	assert(gui.Enabled, "the flea market doesn't open")
	Clear(world, gui, what)
	local function Row(name) return Shown(Find(gui, name)) end
	Check(not Row("ATM") and Row("Lettuce Crate"), what .. ": the wrong tab")
	Type(world, gui, "atm")
	Check(Row("ATM") and not Row("Lettuce Crate"), what .. ": doesn't find what's on the other tab")
	Find(gui, "ATM").Activated:Fire()
	world.Run(0.2)

	Type(world, gui, "sneakers")
	Find(gui, "Fake Sneakers").Activated:Fire()
	world.Run(0.2)
	Check(Says(gui, "2 held"), what .. ": the sneakers aren't for selling")
	sneakers = 0
	world.Run(4)
	local left = 0
	for _, object in gui:GetDescendants() do if object:IsA("TextLabel") and object.Text == "Fake Sneakers" and Shown(object) then left += 1 end end
	Check(Row("Fake Sneakers") and left == 1, `{what}: sold out of, and the sneakers are still picked`)
	Find(gui, "ClearSearch").Activated:Fire()
	world.Run(0.1)
	if touch then
		for _, object in gui:GetDescendants() do if object:IsA("ScrollingFrame") then Keyboard(world, gui, what, object, high) end end
	end
	Type(world, gui, "crates")
	Check(Row("Lettuce Crate") and not Row("ATM"), what .. ": doesn't look on both tabs")
	Type(world, gui, "zzz")
	Check(Says(gui, "Nothing found"), what .. ": nothing said for zzz")
	gui.Enabled = false
	world.Run(0.1)
	Check(Find(gui, "Search").Text == "", what .. ": closing keeps the words")
	return world
end
function WINDOWS.Safe(wide, high, touch)
	local world = Fresh(wide, high, touch)
	world.Modules["ReplicatedStorage/DeveloperProductIDs"] = { MultiUse = Anything }
	local bag = world.New("Backpack")
	bag.Parent = world.Player
	for _, name in { "Glock 17", "Bandage" } do
		local tool = world.New("Tool")
		tool.Name, tool.Parent = name, bag
	end
	world.Start("SafeMenu")
	local gui
	for _, one in world.Gui:GetChildren() do if one:FindFirstChild("Search", true) then gui = one end end
	local remote, what = world.Remote(EVENTS .. "GUIUpdates/UpdateStorageGUI"), `safe {wide}x{high}`
	remote:Fire("UpdateGUI", 20, { "AK-47", "Bandage" }, { Ammo = { { Kind = "9mm", Name = "9mm FMJ", Rounds = 40 } }, Total = 40, Cap = 500 })
	remote:Fire("EnableGUI", true)
	world.Run(0.2)
	assert(gui.Enabled, "the safe doesn't open")
	Clear(world, gui, what)
	local lists = {}
	for _, object in gui:GetDescendants() do if object:IsA("ScrollingFrame") then table.insert(lists, object) end end
	assert(#lists == 2, "the safe has " .. #lists .. " lists")
	Check(Count(lists[1]) == 2 and Count(lists[2]) == 3, what .. ": not everything shows")
	Type(world, gui, "bandages")
	Check(Count(lists[1]) == 1 and Count(lists[2]) == 1, what .. ": bandages")

	table.clear(world.Sent)
	for _, object in gui:GetDescendants() do if object:IsA("TextButton") and object.Text == "Put it all in" then object.Activated:Fire() end end
	world.Run(1)
	local sent = world.Sent[1]
	Check(#world.Sent == 1 and sent[2] == "ToStorage" and #sent[3] == 1 and sent[3][1] == "Bandage", what .. ": puts away more than what shows")

	Type(world, gui, "")
	table.clear(world.Sent)
	for _, name in { "AK-47", "Bandage" } do Find(lists[2], name).Activated:Fire() end
	world.Run(1)
	local first, second = world.Sent[1], world.Sent[2]
	Check(#world.Sent == 2 and first[2] == "ToInventory" and first[3][1] == "AK-47" and second[3][1] == "Bandage", what .. ": takes out by slot number")
	Type(world, gui, "bandages")
	if touch then for _, list in lists do Keyboard(world, gui, what, list, high) end end
	Type(world, gui, "ak47")
	Check(Count(lists[1]) == 0 and Count(lists[2]) == 1 and Says(gui, "Nothing found"), what .. ": ak47")
	return world
end
function WINDOWS.Mine(wide, high, touch)
	local world = Fresh(wide, high, touch)
	world.Modules["ReplicatedStorage/ShopCatalog"] = { Format = function(n) return "$" .. n end, Cost = function(n) return "$" .. n end }
	world.Modules["ReplicatedStorage/PlayerSettings"].Key = function() return roblox.Enum.KeyCode.G end
	world.Start("CarAnywhereClient")
	local gui
	for _, one in world.Gui:GetChildren() do if one:FindFirstChild("Search", true) then gui = one end end
	local what, names = `your vehicles {wide}x{high}`, { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight" }
	local remote = world.Remote(EVENTS .. "CarAnywhere")
	remote:Fire("List", names)
	world.Run(0.5)
	Fold(world, gui, what)
	local list
	for _, object in gui:GetDescendants() do if object:IsA("ScrollingFrame") then list = object end end
	if touch then Keyboard(world, gui, what, list, high) end
	Type(world, gui, "seven")
	Check(Count(list) == 1 and Listed(list).Seven and not list:FindFirstChild("Grip", true), what .. ": seven")
	Type(world, gui, "zzz")
	Check(Says(gui, "Nothing found"), what .. ": nothing said for zzz")
	gui.Enabled = false
	world.Run(0.5)
	world.Services.UserInputService.PreferredInput = roblox.Enum.PreferredInput.Gamepad
	remote:Fire("List", names)
	world.Run(1)
	local picked = world.Services.GuiService.SelectedObject
	Check(picked and picked.Name ~= "OpenSearch" and picked.Text ~= "X", `{what}: a controller starts on {picked and picked.Name}`)
	remote:Fire("List", { "One", "Two" })
	world.Run(0.5)
	Check(not Shown(Find(gui, "OpenSearch")) and not Shown(Find(gui, "Search")), what .. ": a search button for two")
	return world
end

for _, size in { { 1280, 720, false, false }, { 900, 600, false, true }, { 667, 375, true, true }, { 844, 390, true, false } } do
	late = size[4]
	for name, run in WINDOWS do
		if process.args[1] and process.args[1] ~= name then continue end
		local ok, world = pcall(run, table.unpack(size))
		if not ok then Check(false, `{name} {size[1]}x{size[2]}: {string.sub(tostring(world), 1, 400)}`) continue end
		for _, warning in world.Warnings do Check(false, `{name}: {warning}`) end
	end
end

if #problems > 0 then
	print(table.concat(problems, "\n"))
	process.exit(1)
end
print(`searchbox_test: all good ({checks} checks)`)
