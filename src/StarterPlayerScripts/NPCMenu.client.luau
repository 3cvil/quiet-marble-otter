




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local NPCChats = require(ReplicatedStorage:WaitForChild("NPCChats"))
local ScrapPrices = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScrapPrices"))
local NPCSpeech = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("NPCSpeech"))
local Money = require(ReplicatedStorage:WaitForChild("ShopCatalog")).Format
local Remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local OpenRE = Remotes:WaitForChild("GUIUpdates"):WaitForChild("OpenNPCGUI")
local SaleRE = Remotes:WaitForChild("NPCSale")

local WIDE, HIGH, LINE = 268, 222, 20
local BUBBLE = 176
local MONEY_WIDE, MONEY_HIGH = 230, 122

local gui = UIStyle.Make("ScreenGui", { Name = "NPCMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9, Enabled = false,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
gui:SetAttribute("Window", false)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled")
local panel, heading = UIStyle.Window("", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.58, 0.45), Size = UDim2.fromOffset(WIDE, HIGH), Parent = gui })
heading.Size = UDim2.new(1, -70, 0, 28)
TvSize.Grow(panel)
local function Button(y: number, quiet: boolean?): TextButton
	return UIStyle.TextButton("", { Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 36), Parent = panel }, quiet)
end
local sellAll, sellOne, tip = Button(46), Button(88, true), Button(130, true)
sellAll.Name = "SellAll"
local close = UIStyle.TextButton("Done", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(110, 34), Parent = panel }, true)

local board = UIStyle.Make("ScrollingFrame", {
	BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 174), Size = UDim2.new(1, -26, 1, -230), CanvasSize = UDim2.new(), Visible = false,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5, Parent = panel,
}, { UIStyle.Make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })

local chat: any, saying = nil, ""
local lastSaid: { [any]: number } = {}
local prices: { [string]: number }? = nil
local lines: { [string]: TextLabel } = {}

local function Worth(): (number, number)
	local hand, all = 0, 0
	local character, backpack = Players.LocalPlayer.Character, Players.LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, holder in { character or false, backpack or false } :: { any } do
		if not holder then continue end
		for _, tool in holder:GetChildren() do
			local price = tool:IsA("Tool") and not tool:GetAttribute("AdminGiven") and prices and prices[tool.Name]
			if not price then continue end
			all += price
			if holder == character then hand = price end
		end
	end
	return hand, all
end
local function Draw()
	if not chat then return end
	local hand, all = 0, 0
	if prices then hand, all = Worth() end
	sellOne.Text = chat.SellItem.Button .. (if hand > 0 then "  ~" .. Money(hand) else "")
	sellAll.Text = chat.SellInventory.Button .. (if all > 0 then "  ~" .. Money(all) else "")
	for name, price in prices or {} do
		local line = lines[name]
		if not line then
			local row = UIStyle.Make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, LINE), LayoutOrder = price, Parent = board })
			UIStyle.Label(name, 14, { Size = UDim2.new(1, -60, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			line = UIStyle.Label("", 14, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 60, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
			lines[name] = line
		end
		line.Text = "~" .. Money(price)
	end
end

local function Near(name: string): Model?
	local character = Players.LocalPlayer.Character
	if not character then return nil end
	local at = character:GetPivot().Position
	local best, nearest: Model?, number = nil, 40
	for _, npc in workspace.NPCs:GetChildren() do
		if npc.Name ~= name or not npc:IsA("Model") then continue end
		local away = (npc:GetPivot().Position - at).Magnitude
		if away < nearest then best, nearest = npc, away end
	end
	return best
end

local function Say(list: { string })
	local npc = Near(saying)
	if not npc then return end
	local at = math.random(#list)
	if at == lastSaid[list] then at = at % #list + 1 end
	lastSaid[list] = at
	NPCSpeech.Say(npc, list[at], true)
end


local ROUND = { "More", "Crouch", "Fire", "Aim" }
local function Place()
	local WIDE, HIGH = WIDE * TvSize.Window(), HIGH * TvSize.Window()
	local MONEY_WIDE, MONEY_HIGH = MONEY_WIDE * TvSize.Hud() + TvSize.Edge(), 58 + TvSize.Down(MONEY_HIGH - 58)
	local view = workspace.CurrentCamera.ViewportSize
	local across, high = view.X, if prices then math.clamp(view.Y - 24, HIGH + 60, HIGH + 160 * TvSize.Window()) else HIGH
	local left = math.max(math.min(math.max(across * 0.58, across / 2 + BUBBLE), across - WIDE - 12 - TvSize.Edge()), 0)
	local floor = view.Y
	if HudLayout.Device() == "Tablet" then
		for _, id in ROUND do
			local corner, size, live = HudLayout.Rect(id)
			if live and corner and size and corner.X + size.X > left and corner.X < left + WIDE then floor = math.min(floor, corner.Y - gui.AbsolutePosition.Y - 12) end
		end
		if prices then high = math.clamp(floor - MONEY_HIGH, HIGH + 60, high) end
	end
	local top = math.max(math.min(view.Y * 0.45 - high / 2, floor - high), 12)
	local over = left + WIDE > across - MONEY_WIDE
	if over and MONEY_HIGH + high <= floor - (if floor == view.Y then 12 else 0) then top = math.max(top, MONEY_HIGH) end
	gui:SetAttribute("OverMoney", over and top < MONEY_HIGH)
	panel.Size, panel.Position = UDim2.fromOffset(WIDE / TvSize.Window(), high / TvSize.Window()), UDim2.fromOffset(left, top + high / 2)
end

OpenRE.OnClientEvent:Connect(function(name: string, open: boolean, today: { [string]: number }?)
	local words = NPCChats.Of(name, Near(name))
	if open and words and not words.SellItem then
		saying = name
		Say(words.Greeting)
		return
	end
	chat = if open then words else nil
	gui.Enabled = chat ~= nil
	if not chat then return end
	prices = today
	if today then ScrapPrices.Set(today) end
	board.Visible = today ~= nil
	Place()
	task.defer(Place)
	heading.Text, saying = name, name
	tip.Text = chat.Tip.Button
	Draw()
	local character = Players.LocalPlayer.Character
	local held = character and character:FindFirstChildOfClass("Tool")
	if not (held and held:HasTag("Gun")) then Say(chat.Greeting) end
end)
tip.Activated:Connect(function() if chat then Say(chat.Tip.Answer) end end)
sellOne.Activated:Connect(function() SaleRE:FireServer("SellItem") end)
sellAll.Activated:Connect(function() SaleRE:FireServer("SellInventory") end)
SaleRE.OnClientEvent:Connect(function(method: string, name: string, sold: any)
	if method == "Prices" then
		ScrapPrices.Set(sold)
		if not chat or saying ~= name then return end
		prices = sold
		Draw()
		return
	end
	task.delay(0.2, Draw)
	local words = NPCChats.Of(name, Near(name))
	if not words or not words[method] then return end
	saying = name
	Say(if sold then words[method].Success else words[method].Failure)
end)
task.spawn(function()
	while true do
		task.wait(0.5)
		if gui.Enabled and prices then Draw() end
	end
end)
local function Close()
	chat, gui.Enabled = nil, false
	OpenRE:FireServer(false)
end
close.Activated:Connect(Close)
UIStyle.CloseButton(panel, Close, { Position = UDim2.new(1, -6, 0, 1) })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(gui, "Enabled", Close)
