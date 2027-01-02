

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
if Hell.On() then return end
local Fresh = require(ReplicatedStorage:WaitForChild("Fresh"))

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local GamepassIDs = require(ReplicatedStorage:WaitForChild("GamepassIDs"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local DeveloperProductIDs = require(ReplicatedStorage:WaitForChild("DeveloperProductIDs"))
local Products = DeveloperProductIDs.MultiUse
local GunUnlocks = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GunUnlocks"))

local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local GREY = Color3.fromRGB(170, 170, 170)
local GREEN = Color3.fromRGB(120, 200, 110)
local ROBUX = "\u{E002}"
local WIDTH, HEIGHT, MARGIN = 600, 440, 12
local ROW, GAP = 54, 8


local PASSES = {
	{ "VIP", "Pick where you spawn", "VIP" },
	{ "2x Job Money", "Double job pay", "DoubleJobMoney" },
	{ "Car Anywhere", "Call your car to you", "SpawnVehicleAnywhere" },
	{ "Safe Storage", "Safe holds 1,200 rounds", "ExtraStorage" },
	{ "Fast Looting", "Search bodies in 4 s", "FasterLooting" },
	{ "All Emotes", "Every emote unlocked", "AllEmotes" },
}


local guns, listed = {}, {}
for _, ids in { GamepassIDs, DeveloperProductIDs.Guns } do
	for key in ids do
		local item = ShopCatalog.ById(key)
		if item and not listed[key] and GunUnlocks.ForSale(key) then
			listed[key] = true
			table.insert(guns, { Title = (string.gsub(item.Name, " %- Drum Magazine", " Drum")), Item = item, Key = key })
		end
	end
end
table.sort(guns, function(a, b)
	if a.Item.Price ~= b.Item.Price then return a.Item.Price < b.Item.Price end
	return a.Title < b.Title
end)

local cash = {}
for name, id in Products do
	local amount = tonumber(string.match(name, "^CurrencyPurchase(%d+)$"))
	if amount then table.insert(cash, { Amount = amount, Id = id }) end
end
table.sort(cash, function(a, b) return a.Amount < b.Amount end)


local gui = UIStyle.Make("ScreenGui", { Name = "ShopMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled")
local backdrop = UIStyle.Make("TextButton", {
	Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45,
	Text = "", AutoButtonColor = false, Modal = true, Selectable = false, Parent = gui,
})
local panel = UIStyle.Window("Shop", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIDTH, HEIGHT), Active = true, Parent = backdrop })
local tabBar = UIStyle.Make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 0, 40), Parent = panel }, {
	UIStyle.Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local body = UIStyle.Make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 100), Size = UDim2.new(1, -32, 1, -114), Parent = panel })


local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	panel.Size = UDim2.fromOffset(math.min(WIDTH, view.X - 2 * MARGIN), math.min(HEIGHT, view.Y - 2 * MARGIN))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
Fit()


local loaders = {}
local owned = {}

local function Row(page: ScrollingFrame, order: number, title: string, note: string?): TextButton
	local row = UIStyle.Row("Frame", { LayoutOrder = order, Parent = page })
	UIStyle.Label(title, 16, { Position = UDim2.fromOffset(12, if note then 8 else 0), Size = UDim2.new(1, -112, if note then 0 else 1, if note then 20 else 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
	if note then
		UIStyle.Label(note, 13, { TextColor3 = GREY, Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -112, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
	end
	return UIStyle.TextButton("Buy", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(84, 44), Parent = row })
end

local function LoadPrice(button: TextButton, id: number, kind: Enum.InfoType)
	local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, kind)
	if not button.Active then return end

	button.Text = if ok and info.PriceInRobux then ROBUX .. info.PriceInRobux else "Buy"
end


local function Done(button: TextButton, word: string)
	button.Active, button.AutoButtonColor, button.Selectable = false, false, false
	button.BackgroundTransparency = 1
	button.Text, button.TextColor3 = word, GREEN
end

local function PassRow(page, order, title, note, id)
	local button = Row(page, order, title, note)
	owned[id] = function() Done(button, "Owned") end
	if Fresh.On() then
		local usual, colour = button.BackgroundTransparency, button.TextColor3
		Fresh.PassesChanged(function()
			if Fresh.OwnsPass(player, id) then return owned[id]() end
			button.Active, button.AutoButtonColor, button.Selectable = true, true, true
			button.BackgroundTransparency, button.Text, button.TextColor3 = usual, "Buy", colour
		end)
	end
	button.Activated:Connect(function()
		if button.Active then Fresh.BuyPass(player, id) end
	end)
	table.insert(loaders[page], function()
		local ok, has = pcall(Fresh.OwnsPass, player, id)
		if ok and has then owned[id]() else LoadPrice(button, id, Enum.InfoType.GamePass) end
	end)
end

local function GunRow(page, order, title, note, key)
	local button = Row(page, order, title, note)
	local product, usual, colour = GunUnlocks.Product(key), button.BackgroundTransparency, button.TextColor3
	local item = ShopCatalog.ById(key)
	local function Price() LoadPrice(button, product or GamepassIDs[key], if product then Enum.InfoType.Product else Enum.InfoType.GamePass) end
	local function Look()
		if GunUnlocks.Paid(key) then return Done(button, "Paid") end
		if GunUnlocks.Owns(key) then return Done(button, "Owned") end
		if ShopCatalog.Unlocked(player, item) then return Done(button, "Unlocked") end
		if not button.Active then
			button.Active, button.AutoButtonColor, button.Selectable = true, true, true
			button.BackgroundTransparency, button.Text, button.TextColor3 = usual, "Buy", colour
			Price()
		end
	end
	button.Activated:Connect(function()
		if button.Active then GunUnlocks.Buy(key) end
	end)
	table.insert(loaders[page], function()
		GunUnlocks.Changed(Look)
		player:GetAttributeChangedSignal("XP"):Connect(function()
			if button.Active == ShopCatalog.Unlocked(player, item) then Look() end
		end)
		Look()
		if button.Active then Price() end
	end)
end

local function ProductRow(page, order, title, id)
	local button = Row(page, order, title)
	button.Activated:Connect(function() Fresh.BuyProduct(player, id) end)
	table.insert(loaders[page], function() LoadPrice(button, id, Enum.InfoType.Product) end)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, id, bought)
	if who == player and bought and owned[id] then owned[id]() end
end)


local pages = {}
local shown: string? = nil

local function Show(name: string)
	shown = name
	for key, tab in pages do
		local on = key == name
		tab.Holder.Visible = on
		UIStyle.Dress(tab.Button, if on then THEME.Button else THEME.Small)
		tab.Button.TextColor3 = if on then THEME.Button.TextColor else Color3.new(1, 1, 1)
	end
	local page = pages[name].Page
	for _, load in loaders[page] do task.spawn(load) end
	loaders[page] = {}
end


local function Page(name: string, note: string?): ScrollingFrame
	local button = UIStyle.TextButton(name, { LayoutOrder = #tabBar:GetChildren(), Size = UDim2.new(0.25, -GAP * 0.75, 1, 0), Parent = tabBar }, true)
	local holder = UIStyle.Make("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = body })
	local top = if note then 26 else 0
	if note then UIStyle.Label(note, 14, { TextColor3 = GREY, Size = UDim2.new(1, 0, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = holder }) end
	local grid = UIStyle.Make("UIGridLayout", { CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder })
	local page = UIStyle.Make("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5, Parent = holder,
	}, { grid })
	local function Columns()
		grid.CellSize = if panel.AbsoluteSize.X >= 520 then UDim2.new(0.5, -GAP, 0, ROW) else UDim2.new(1, -GAP, 0, ROW)
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(Columns)
	Columns()
	pages[name] = { Page = page, Holder = holder, Button = button }
	loaders[page] = {}
	button.Activated:Connect(function() Show(name) end)
	return page
end

local passPage = Page("Passes")
for i, pass in PASSES do
	local id = GamepassIDs[pass[3]]
	if id then PassRow(passPage, i, pass[1], pass[2], id) end
end
local gunPage = Page("Guns", "Unlocks the gun at any level. You still buy it with cash.")
for i, gun in guns do GunRow(gunPage, i, gun.Title, ShopCatalog.Format(gun.Item.Price), gun.Key) end
local cashPage = Page("Cash")
for i, pack in cash do
	local amount = string.reverse((string.gsub(string.reverse(tostring(pack.Amount)), "(%d%d%d)", "%1,")))
	ProductRow(cashPage, i, "$" .. string.gsub(amount, "^,", ""), pack.Id)
end
local lockerPage = Page("Lockers")
for i, slots in { 6, 12, 18 } do ProductRow(lockerPage, i, ("+%d slots"):format(slots), Products["Plus" .. slots .. "StorageSlots"]) end


local function SetOpen(open: boolean)
	gui.Enabled = open
	if open then Show(shown or "Passes") end
end
UIStyle.CloseButton(panel, function() SetOpen(false) end)
UIStyle.CloseOutside(backdrop, panel, function() SetOpen(false) end)
UserInputService.InputBegan:Connect(function(input)
	if gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonB then SetOpen(false) end
end)
player:GetAttributeChangedSignal("InCreator"):Connect(function()
	if player:GetAttribute("InCreator") then SetOpen(false) end
end)

local function Toggle() SetOpen(not gui.Enabled) end
HudActions.Register("Shop", 3, Toggle)

