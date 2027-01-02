





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outfits = require(ReplicatedStorage:WaitForChild("Outfits"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local ShopShut = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ShopShut"))
local THEME = UIStyle.Current()
local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local Remotes = RemoteEvents:WaitForChild("Outfits")
local OpenRE = Remotes:WaitForChild("Open")
local BuyRE = Remotes:WaitForChild("Buy")
local WearRE = Remotes:WaitForChild("Wear")
local MineRE = Remotes:WaitForChild("Mine")
local CloseRE = Remotes:WaitForChild("Close")
local BankRE = RemoteEvents:WaitForChild("UpdateGUI"):WaitForChild("Money"):WaitForChild("UpdateBankDisplay")
local Player = Players.LocalPlayer

local FONT, FONT_BOLD = THEME.Font, THEME.Bold
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 170, 170)
local GREEN, AMBER = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 180, 80)
local MASK_LOW = 600
local SLOT_ORDER = { "Shirt", "Pants", "Shoes", "Hat", "Glasses", "Mask", "Neck", "Ear", "Audio", "Grill", "Watch", "Vest", "Belt", "Bag",
	"Hair", "HairColour", "FacialHair", "Face" }
local LOOKS = { Hair = "Hair", HairColour = "Dye", FacialHair = "Beards", Face = "Faces" }
local ALWAYS_ON = { Shirt = true, Pants = true, Hair = true, HairColour = true, FacialHair = true, Face = true }
local Client = ReplicatedStorage:WaitForChild("Client")
local Options = require(ReplicatedStorage:WaitForChild("CharacterOptions"))
local Wearables = require(ReplicatedStorage:WaitForChild("Wearables"))
local Afford = require(Client:WaitForChild("Afford"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local BodyPreview = require(Client:WaitForChild("BodyPreview"))
local BareHead = require(Client:WaitForChild("BareHead"))
local LazyCards = require(Client:WaitForChild("LazyCards"))
local PadWay = require(Client:WaitForChild("PadWay"))
local SearchBox = require(Client:WaitForChild("SearchBox"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))

local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end

local function ModelPicture(item, parent)
	local view = New("ViewportFrame", { BackgroundTransparency = 1, Ambient = Color3.fromRGB(140, 140, 145), LightDirection = Vector3.new(-1, -1.5, -0.8),
		Position = UDim2.new(0.5, -60, 0, 6), Size = UDim2.fromOffset(120, 110), Parent = parent })
	local model = Wearables.Preview(item)
	model.Parent = view
	local frame, size = model:GetBoundingBox()
	local camera = New("Camera", { FieldOfView = 30, Parent = view })
	local distance = size.Magnitude / (2 * math.tan(math.rad(15))) * 1.05
	local direction = Vector3.new(-0.9, 0.7, -1).Unit
	camera.CFrame = CFrame.lookAt(frame.Position + direction * distance, frame.Position)
	view.CurrentCamera = camera
end
local function Text(text, size, props)
	local label = New("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, FontFace = if size >= 16 then FONT_BOLD else FONT, TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for key, value in props do label[key] = value end
	UIStyle.Outline(label)
	return label
end
local function Panel(props)
	local frame = New("Frame", {})
	UIStyle.Dress(frame, THEME.Panel)
	for key, value in props do frame[key] = value end
	return frame
end
local function Padding(parent, pixels)
	New("UIPadding", { PaddingLeft = UDim.new(0, pixels), PaddingRight = UDim.new(0, pixels), PaddingTop = UDim.new(0, pixels), PaddingBottom = UDim.new(0, pixels), Parent = parent })
end


local gui = New("ScreenGui", { Name = "ClothingStore", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true, DisplayOrder = 5, Parent = Player:WaitForChild("PlayerGui") })
require(Client:WaitForChild("MenuPrompts"))(gui, "Enabled")
local window = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.78), Parent = gui },
	{ New("UISizeConstraint", { MaxSize = Vector2.new(1000, 580) }) })
TvSize.Grow(window)
local header = Panel({ Size = UDim2.new(1, 0, 0, 56), Parent = window })
local title = Text("", 24, { FontFace = FONT_BOLD, TextScaled = true, Position = UDim2.fromOffset(18, 0), Parent = header })
New("UITextSizeConstraint", { MaxTextSize = 24, Parent = title })
local balance = Text("", 18, { TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.4, 0, 0, 0), Size = UDim2.new(0.6, -70, 1, 0), Parent = header })

local body = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 1, -66), Parent = window })
local categoryPanel = Panel({ Parent = body })
local itemPanel = Panel({ Parent = body })
local youPanel = Panel({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Parent = body })
Padding(categoryPanel, 10)
Padding(itemPanel, 10)
local categoryList = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Selectable = false,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
	ScrollBarThickness = 3, VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, Parent = categoryPanel },
	{ New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }) })
local cells = New("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder })
local grid = New("ScrollingFrame", {
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = WHITE,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Size = UDim2.fromScale(1, 1), Parent = itemPanel,
}, {
	cells,
	New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }),
})

local none = Text("Nothing found", 17, { TextColor3 = GREY, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -6, 0, 40), Visible = false, Parent = itemPanel })

local lazy = LazyCards.new(grid)

local preview = BodyPreview.new({ Position = UDim2.fromOffset(8, 8), Parent = youPanel })
local buy = UIStyle.TextButton("", { TextSize = 18, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 44), Parent = youPanel })



type Thing = { Slot: string, Value: any, Name: string, Price: number, Item: any }

local storeKey, storePosition, storeRange = nil, nil, 17
local owned = { Items = {}, Faces = {}, Hair = {}, Masks = {} }
local look = {}
local trying: { [string]: Thing } = {}
local picked: Thing? = nil
local buyFrom = 0
local category = nil
local facing = nil
local refresh: { () -> () } = {}
local drawn = ""
local ShowCategory

local search = SearchBox.New({ Parent = header, Right = UDim2.new(1, -60, 0.5, 0), Width = 200, Fold = "Narrow", Lists = { grid },
	Changed = function() ShowCategory(category) end,
	Laid = function(wide)
		title.Size = UDim2.new(1, -258 - wide, 1, 0)
		balance.Size = UDim2.new(0.6, -70 - wide, 1, 0)
	end,
	Over = function(over) title.Visible, balance.Visible = not over, not over end,
})

local function Owns(slot: string, value: any): boolean
	if look[slot] == value then return true end
	if slot == "Face" then return owned.Faces[value] == true end
	if LOOKS[slot] then return owned.Hair[slot .. ":" .. tostring(value)] == true end
	return owned.Items[value] == true
end


local function Tried()
	local now = table.clone(look)
	for slot, thing in trying do
		local off = Outfits.Clashes(now, slot, thing.Value)
		if off then now[off] = 0 end
		now[slot] = thing.Value
	end
	return now
end


local function TooLow(thing: Thing): boolean
	return thing.Item ~= nil and ShopCatalog.PlayerLevel(Player) < (thing.Item.Level or 0)
end

local function Refresh()
	if picked and trying[picked.Slot] ~= picked then picked = nil end
	for _, slot in SLOT_ORDER do picked = picked or trying[slot] end
	for _, step in refresh do step() end
	local thing = picked
	local locked = thing and TooLow(thing)
	local can = thing ~= nil and not locked
	buy.Text = if locked then "Level " .. thing.Item.Level elseif thing then "Buy " .. ShopCatalog.Cost(thing.Price) else "Pick one"
	buy.Active, buy.AutoButtonColor, buy.Selectable = can, can, can
	Afford.Show(buy, can and Afford.Can(Hell.Price((thing :: Thing).Price)))


	local shown = Tried()
	if facing ~= "Bag" and facing ~= "Belt" and Outfits.InSuit(shown) then shown.Bag = 0 end
	if facing == "Grill" or facing == "Face" or facing == "FacialHair" or facing == "Ear" or facing == "Glasses" then shown.Mask = 0 end
	if facing == "Ear" then shown.Audio = 0 end
	if facing == "Hair" or facing == "HairColour" or (facing == "Ear" and Outfits.HidesHair(shown)) then shown.Hat, shown.Mask = 0, 0 end
	preview.Show(shown, facing)
end

local function Press(thing: Thing)
	local slot, value = thing.Slot, thing.Value
	facing = slot
	local tried = trying[slot]
	trying[slot] = nil
	local off = Outfits.Clashes(Tried(), slot, value)
	if tried and tried.Value == value then
	elseif not Owns(slot, value) then
		if off then trying[off] = nil end
		trying[slot], picked = thing, thing
	elseif look[slot] ~= value then
		if Outfits.MaskStays(look, slot, value) then
		else
			if off then trying[off] = nil end
			WearRE:FireServer(slot, value)
		end
	elseif not tried and not ALWAYS_ON[slot] then
		WearRE:FireServer(slot, 0)
	end
	Refresh()
end
buy.Activated:Connect(function()
	if not picked or TooLow(picked) or os.clock() < buyFrom then return end
	buyFrom = os.clock() + 1
	BuyRE:FireServer(picked.Value)
end)


local function Stock(): { [string]: { Thing } }
	local stock = {}
	local function Put(slot: string, value: any, name: string, item: any)
		stock[slot] = stock[slot] or {}
		table.insert(stock[slot], { Slot = slot, Value = value, Name = name, Price = if item then item.Price else 0, Item = item })
	end
	if storeKey ~= "Mine" then
		for _, item in Outfits.Stores[storeKey].Items do Put(item.Slot, item.Id, item.Name, item) end
		for _, things in stock do table.sort(things, function(a, b) return if a.Price == b.Price then a.Name < b.Name else a.Price < b.Price end) end
		return stock
	end
	local items = {}
	for id in owned.Items do
		local item = Outfits.Get(id)
		if item then table.insert(items, item) end
	end
	table.sort(items, function(a, b) return if a.Price == b.Price then a.Id < b.Id else a.Price > b.Price end)
	for _, item in items do Put(item.Slot, item.Id, item.Name, item) end

	for slot, lists in { Shirt = { Options.Shirts }, Pants = { Options.Pants }, Hair = { Options.Hairs, Options.ShopHairs }, HairColour = { Options.HairColours, Options.ShopHairColours },
		FacialHair = { Options.FacialHair, Options.ShopBeards }, Face = { Options.Faces, Options.ShopFaces } } do
		for _, list in lists do
			for _, choice in list do
				local value = choice.Id or choice.Hex
				if Owns(slot, value) then Put(slot, value, choice.Name) end
			end
		end
	end
	return stock
end

local function Picture(thing: Thing, card)
	local item, value = thing.Item, thing.Value
	if thing.Slot == "HairColour" then
		local back = card.Back
		back.BackgroundColor3 = if value == "Natural" then Color3.fromRGB(90, 70, 55) else Color3.fromHex(value)
		back:SetAttribute("KeepColour", true)
	elseif item and item.Wearable then
		ModelPicture(item, card)
	elseif value ~= 0 then
		local image = if item and item.Face then item.Face
			elseif thing.Slot == "Face" or (thing.Slot == "FacialHair" and not (Options.Get("FacialHair", value, true) :: any).Accessory) then "rbxassetid://" .. value
			else "rbxthumb://type=Asset&id=" .. value .. "&w=150&h=150"
		New("ImageLabel", { BackgroundTransparency = 1, Image = image, Position = UDim2.new(0.5, -60, 0, 6), Size = UDim2.fromOffset(120, 110), ScaleType = Enum.ScaleType.Fit, Parent = card })
	else
		BareHead(look, 72, card.Back)
	end
end

local function Card(order: number, thing: Thing)
	local slot, value = thing.Slot, thing.Value
	local card = New("TextButton", { Text = "", LayoutOrder = order, Parent = grid })
	UIStyle.Dress(card, THEME.HudBox or THEME.Small)
	local ring = New("UIStroke", { Color = WHITE, Thickness = 2, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	New("Frame", { BackgroundColor3 = Color3.fromRGB(92, 92, 98), BorderSizePixel = 0, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 110), Name = "Back", Parent = card },
		{ New("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	lazy.Add(card, function() Picture(thing, card) end)
	New("UITextSizeConstraint", { MinTextSize = 10, MaxTextSize = 16,
		Parent = Text(thing.Name, 16, { FontFace = FONT_BOLD, TextScaled = true, Position = UDim2.fromOffset(10, 118), Size = UDim2.new(1, -16, 0, 20), Parent = card }) })
	local note = Text("", 13, { Position = UDim2.fromOffset(10, 138), Size = UDim2.new(1, -20, 0, 16), Parent = card })
	local does = Text("", 17, { FontFace = FONT_BOLD, Position = UDim2.fromOffset(10, 156), Size = UDim2.new(1, -20, 0, 22), Parent = card })
	local boost = if slot == "Shoes" and thing.Item then Outfits.ShoeBoost(thing.Item.Id) else 0
	local lasts = if slot == "Mask" and thing.Item then Outfits.TimeText(Outfits.MaskLife(thing.Item)) elseif boost > 0 then ("+%.1f%% speed"):format(boost * 100) else ""
	local life = Text(lasts, 13, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREY, Position = UDim2.fromOffset(10, 138), Size = UDim2.new(1, -20, 0, 16), Parent = card })
	PadWay(grid, card, buy)
	card.Activated:Connect(function() Press(thing) end)
	table.insert(refresh, function()
		local mine, on = Owns(slot, value), look[slot] == value
		local tried = trying[slot]
		local stuck = mine and Outfits.MaskStays(look, slot, if on then 0 else value)
		ring.Enabled = if tried then tried.Value == value else on
		life.Visible = not mine
		if slot == "Mask" and mine and thing.Item then
			local ends = on and Player:GetAttribute("MaskUntil")
			local left = if ends then ends - workspace:GetServerTimeNow() else owned.Masks[tostring(value)] or Outfits.MaskLife(thing.Item)
			note.Text = Outfits.TimeText(left) .. " left"
			note.TextColor3 = if left <= MASK_LOW then AMBER else GREY
		elseif stuck then
			note.Text, note.TextColor3 = "Mask on", AMBER
		else
			note.Text = if mine and storeKey ~= "Mine" then "Owned" elseif not mine and TooLow(thing) then "Level " .. thing.Item.Level else ""
			note.TextColor3 = GREY
			if thing.Item and thing.Item.Exclusive then note.Text, note.TextColor3 = "Exclusive", AMBER end
		end
		life.Text = if boost > 0 and note.Text ~= "" then (lasts:gsub(" speed", "")) else lasts
		does.Text = if not mine then ShopCatalog.Cost(thing.Price) elseif not on then "Wear"
			elseif ALWAYS_ON[slot] then "Wearing" elseif stuck then "Locked" else "Take off"
		does.TextColor3 = if not mine then (if TooLow(thing) then GREY else GREEN) elseif stuck or (on and ALWAYS_ON[slot]) then GREY else WHITE
	end)
end

local function KindName(slot: string): string return LOOKS[slot] or Outfits.SlotName(storeKey, slot) end

local function Found(): { Thing }
	local found, stock = {}, Stock()
	for _, slot in SLOT_ORDER do
		for _, thing in stock[slot] or {} do
			if search.Has(thing.Name, KindName(slot), slot) then table.insert(found, thing) end
		end
	end
	return found
end

function ShowCategory(slot)
	local searching = search.On()
	category = slot
	if not searching then facing = slot end
	for _, child in categoryList:GetChildren() do
		if child:IsA("TextButton") then
			UIStyle.Open(child, child.Name == slot and not searching)
		end
	end
	local things = if searching then Found() else Stock()[slot] or {}
	none.Visible = searching and #things == 0
	local names = { storeKey, if searching then "Search" else slot }
	for _, thing in things do table.insert(names, tostring(thing.Value)) end
	local now = table.concat(names, "|")
	if now ~= drawn then
		drawn = now
		table.clear(refresh)
		lazy.Clear()
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		grid.CanvasPosition = Vector2.zero
		for order, thing in things do Card(order, thing) end
	end
	Refresh()
end


local function Short(): boolean return workspace.CurrentCamera.ViewportSize.Y < 560 end

local function Cells()
	local least, gap = if Short() then 130 else 150, if Short() then 8 else 10
	local room = grid.AbsoluteSize.X / TvSize.Inside(grid) - 8
	local across = math.max(1, (room + gap) // (least + gap))
	cells.CellSize, cells.CellPadding = UDim2.fromOffset(math.max(least, (room + gap) // across - gap), 184), UDim2.fromOffset(gap, 10)
end
grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(Cells)
local function Arrange(kinds: number)
	local short = Short()
	window.Size = if short then UDim2.fromScale(0.92, 0.9) else UDim2.fromScale(0.86, 0.8)
	local left = if kinds <= 1 then 0 elseif short then 112 else 160
	local you = if short then 0.28 else 0.32
	categoryPanel.Visible = kinds > 1
	categoryPanel.Size = UDim2.new(0, left, 1, 0)
	itemPanel.Position = UDim2.fromOffset(if left > 0 then left + 8 else 0, 0)
	itemPanel.Size = UDim2.new(1 - you, -(if left > 0 then left + 16 else 8), 1, 0)
	youPanel.Size = UDim2.fromScale(you, 1)
	Cells()
	buy.Visible = storeKey ~= "Mine"
	preview.View.Size = UDim2.new(1, -16, 1, if buy.Visible then -68 else -16)
end

local function BuildCategories()
	for _, child in categoryList:GetChildren() do
		if child:IsA("TextButton") then child:Destroy() end
	end
	local stock = Stock()
	local first, count = nil, 0
	for order, slot in SLOT_ORDER do
		if not stock[slot] then continue end
		first = first or slot
		count += 1
		local button = New("TextButton", { Name = slot, Text = "", AutoButtonColor = false, LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 40), Parent = categoryList })
		UIStyle.Dress(button, THEME.Row)
		local inset = if Short() then 8 else 12
		Text(KindName(slot), if Short() then 14 else 18, { FontFace = FONT_BOLD, Position = UDim2.fromOffset(inset, 0), Size = UDim2.new(1, -inset, 1, 0), Parent = button })
		button.Activated:Connect(function()
			search.Clear()
			ShowCategory(slot)
		end)
	end
	Arrange(count)
	return if stock[category or ""] then category else first
end

local function Drop()
	table.clear(trying)
	picked = nil
	preview.Clear()
end
local function Close()
	if not gui.Enabled then return end
	gui.Enabled = false
	Drop()
	CloseRE:FireServer()
end
UIStyle.CloseButton(header, Close, { TextSize = 20, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
require(Client:WaitForChild("PadClose"))(gui, "Enabled", Close)

BankRE.OnClientEvent:Connect(function(amount)
	if type(amount) == "number" and storeKey ~= "Mine" then balance.Text = "Bank " .. ShopCatalog.Format(amount) end
end)

local function Set(list: { any }): { [any]: boolean }
	local set = {}
	for _, value in list do set[value] = true end
	return set
end
OpenRE.OnClientEvent:Connect(function(key, name, mine, lookNow, opened, position, range)
	if key ~= "Mine" and not Outfits.Stores[key] then return end
	if not lookNow.Skin or not (opened or (gui.Enabled and key == storeKey)) then return end
	owned = { Items = Set(mine.Items), Faces = Set(mine.Faces), Hair = Set(mine.Hair), Masks = mine.Masks }
	look = lookNow
	storePosition, storeRange = position, range or storeRange
	title.Text = name
	local bank = Player:GetAttribute("BankBalance")
	balance.Text = if bank and key ~= "Mine" then "Bank " .. ShopCatalog.Format(bank) else ""
	local new = key ~= storeKey or not gui.Enabled
	if new then
		Drop()
		search.Clear()
	end
	for slot, thing in trying do
		if Owns(slot, thing.Value) then trying[slot], buyFrom = nil, os.clock() + 0.5 end
	end
	storeKey = key
	gui:SetAttribute("Wanted", true)
	gui.Enabled = true
	ShowCategory(if new or key == "Mine" then BuildCategories() else category)
end)

HudActions.Register("Outfit", 6.5, function()
	if gui.Enabled then
		if storeKey == "Mine" then Close() end
	else
		MineRE:FireServer()
	end
end)


Player.CharacterAdded:Connect(function()
	gui.Enabled = false
	gui:SetAttribute("Wanted", false)
	Drop()
end)
task.spawn(function()
	local since = 0
	while true do
		since += task.wait(0.25)
		if since >= 1 then
			since = 0
			if gui.Enabled and (category == "Mask" or search.On()) and look.Mask ~= 0 then
				for _, step in refresh do step() end
			end
		end
		local character = Player.Character
		if gui.Enabled and character and character:GetAttribute("Downed") then Close() end
		if gui.Enabled and storePosition then
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local gone = root and (root.Position - storePosition).Magnitude > storeRange
			local shut = ShopShut(storePosition)
			if shut then Notify.Show("Closed") elseif gone then Notify.Show("Too far away") end
			if shut or gone or not root then Close() end
		end
	end
end)
