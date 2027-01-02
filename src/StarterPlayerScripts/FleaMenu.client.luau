

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Afford = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Afford"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ScrapPrices = require(Client:WaitForChild("ScrapPrices"))
local SearchBox = require(Client:WaitForChild("SearchBox"))
local UISound = require(Client:WaitForChild("UISound"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(Client:WaitForChild("TvSize"))
local Money = require(ReplicatedStorage:WaitForChild("ShopCatalog")).Format
local Remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Flea")

local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local WIDTH, HEIGHT, MARGIN = 520, 460, 12
local ROW, GAP, KEY = 48, 6, 44
local REFRESH = 3
local WAYS = { [1] = { "▲", GREEN }, [0] = { "•", GREY }, [-1] = { "▼", RED } }


local gui = UIStyle.Make("ScreenGui", { Name = "FleaMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(Client:WaitForChild("MenuPrompts"))(gui, "Enabled")
local backdrop = UIStyle.Make("TextButton", {
	Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45,
	Text = "", AutoButtonColor = false, Modal = true, Selectable = false, Parent = gui,
})
local panel = UIStyle.Window("Flea market", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = backdrop })
local close = UIStyle.TextButton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = panel }, true)
local tabs = {}
for i, name in { "Buy", "Sell" } do
	tabs[name] = UIStyle.TextButton(name, { Position = UDim2.new((i - 1) / 2, if i == 1 then 16 else 4, 0, 52), Size = UDim2.new(0.5, -20, 0, 36), Parent = panel }, true)
end
local listing = UIStyle.Make("ScrollingFrame", {
	BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 96), Size = UDim2.new(1, -28, 1, -192), CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5, Parent = panel,
}, { UIStyle.Make("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }) })
local empty = UIStyle.Label("Nothing to sell", 15, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(16, 96), Size = UDim2.new(1, -32, 0, ROW), Visible = false, Parent = panel })


local footer = UIStyle.Make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -12), Size = UDim2.new(1, -32, 0, 76), Parent = panel })
local picking = UIStyle.Label("", 16, { Size = UDim2.new(0.5, 0, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = footer })
local status = UIStyle.Label("", 15, { Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Parent = footer })
local bottom = UIStyle.Make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, KEY), Parent = footer })
local function Key(text: string, x: number, wide: number): TextButton
	return UIStyle.TextButton(text, { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(wide, KEY), Parent = bottom }, true)
end
local less = Key("-", 0, KEY)
local count = UIStyle.Label("1", 18, { Position = UDim2.fromOffset(KEY, 0), Size = UDim2.fromOffset(40, KEY), TextXAlignment = Enum.TextXAlignment.Center, Parent = bottom })
local more, most = Key("+", KEY + 40, KEY), Key("Max", 2 * KEY + 40 + GAP, 56)
local KEYS = 2 * KEY + 40 + GAP + 56 + 10
local trade = UIStyle.TextButton("Buy", { Position = UDim2.fromOffset(KEYS, 0), Size = UDim2.new(1, -KEYS, 0, KEY), Parent = bottom })

local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	panel.Size = UDim2.fromOffset(math.min(WIDTH, view.X - 2 * MARGIN), math.min(HEIGHT, view.Y - 2 * MARGIN))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
Fit()


local tab, picked, amount = "Buy", nil :: string?, 1
local seen: any = nil
local rows: { [string]: any } = {}
local Ask: (string) -> ()
local Draw: () -> ()
local search = SearchBox.New({ Parent = panel, Right = UDim2.new(1, -58, 0, 26), Width = 200, Lists = { listing }, Changed = function()
	listing.CanvasPosition = Vector2.zero
	Draw()
end })


local function Side(info: any): string?
	local buy, sell = info.Sells, info.Held > 0
	if not search.On() then return if (if tab == "Buy" then buy else sell) then tab else nil end
	if not search.Has(info.Name) then return nil end
	if buy and sell then return tab end
	return if buy then "Buy" elseif sell then "Sell" else nil
end


local function PaidEach(name: string): number?
	local total, n = 0, 0
	for _, holder in { player.Character or false, player:FindFirstChildOfClass("Backpack") or false } :: { any } do
		if not holder then continue end
		for _, tool in holder:GetChildren() do
			local paid = tool.Name == name and tool:GetAttribute("FleaPaid")
			if type(paid) == "number" then
				total += paid
				n += 1
			end
		end
	end
	return if n > 0 then math.round(total / n) else nil
end

local function Totals(): { number }
	if not (seen and picked and seen.Picked == picked) then return {} end
	return if tab == "Buy" then seen.Buying else seen.Selling
end


local raised = false
local function Raise(to: boolean)
	if to == raised then return end
	raised = to
	local by = UDim2.fromOffset(0, if to then 44 else -44)
	listing.Position -= by
	empty.Position -= by
	listing.Size += by
	for _, button in tabs do button.Visible = not to end
end


local FOOT = 80
local tall = false
local function Grow(to: boolean)
	if to == tall then return end
	tall = to
	listing.Size += UDim2.fromOffset(0, if to then FOOT else -FOOT)
	local row = not to and picked and rows[picked]
	if not row then return end
	local below = row.Box.AbsolutePosition.Y + (ROW + FOOT) * TvSize.Inside(listing) - listing.AbsolutePosition.Y - listing.AbsoluteSize.Y
	if below > 0 then listing.CanvasPosition += Vector2.new(0, below) end
end

function Draw()
	Raise(search.On() and UIStyle.Touch())
	for name, button in tabs do
		UIStyle.Dress(button, if name == tab then THEME.Button else THEME.Small)
		button.TextColor3 = if name == tab then THEME.Button.TextColor else WHITE
	end
	local any = false
	for i, info in if seen then seen.Rows else {} do
		local row = rows[info.Name]
		if not row then
			row = { Box = UIStyle.Row("TextButton", { Name = info.Name, Size = UDim2.new(1, -8, 0, ROW), Parent = listing }) }
			row.Mark = UIStyle.Make("Frame", { BorderSizePixel = 0, BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 3, 1, -16), Parent = row.Box })
			row.Way = UIStyle.Label("", 15, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 18, 1, 0), Parent = row.Box })
			row.Name = UIStyle.Label(info.Name, 16, { Position = UDim2.fromOffset(34, 5), Size = UDim2.new(1, -124, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row.Box })
			row.Note = UIStyle.Label("", 13, { TextColor3 = GREY, Position = UDim2.fromOffset(34, 26), Size = UDim2.new(1, -124, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row.Box })
			row.Price = UIStyle.Label("", 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 5), Size = UDim2.fromOffset(74, 20), TextXAlignment = Enum.TextXAlignment.Right, Parent = row.Box })
			row.Left = UIStyle.Label("", 13, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 26), Size = UDim2.fromOffset(74, 16), TextXAlignment = Enum.TextXAlignment.Right, Parent = row.Box })
			row.Box.Activated:Connect(function()
				tab, picked, amount, status.Text = row.Side, info.Name, 1, ""
				Draw()

				for _, key in { less, more, most, trade } do key.NextSelectionUp = row.Box end
				if GuiService.SelectedObject == row.Box then GuiService.SelectedObject = trade end
				Ask("Look")
			end)
			rows[info.Name] = row
		end
		local side = Side(info)
		row.Side, row.Box.Visible = side, side ~= nil
		any = any or side ~= nil
		row.Box.LayoutOrder = i
		if info.Name == picked and side ~= tab then picked = nil end
		row.Mark.Visible = info.Name == picked
		row.Way.Text, row.Way.TextColor3 = WAYS[info.Way][1], WAYS[info.Way][2]
		local paid = side == "Sell" and PaidEach(info.Name)
		row.Note.Text = (if paid then ("Paid $%d   "):format(Hell.Price(paid)) else "") .. (if info.Scrap then ScrapPrices.Text(info.Name) else "")
		row.Name.Position = UDim2.fromOffset(34, if row.Note.Text == "" then 14 else 5)
		row.Price.Text = if side == "Sell" then Money(info.Sell) elseif info.Buy then Money(info.Buy) else "-"
		row.Left.Text = if side == "Sell" then ("%d held"):format(info.Held) elseif info.Left > 0 then ("%d left"):format(info.Left) else "Sold out"
		row.Left.TextColor3 = if side == "Buy" and info.Left == 0 then RED else GREY
	end
	empty.Visible = seen ~= nil and not any
	empty.Text = if search.On() then "Nothing found" else "Nothing to sell"
	local totals = Totals()
	amount = math.clamp(amount, 1, math.max(#totals, 1))
	local total = totals[amount]
	footer.Visible = picked ~= nil or status.Text ~= ""
	Grow(not footer.Visible)
	bottom.Visible, picking.Text, count.Text = picked ~= nil, picked or "", tostring(amount)
	trade.Text = if total then ("%s %s"):format(tab, Money(total)) else tab
	trade.TextTransparency = if total then 0 else 0.5
end

local asked = 0
function Ask(action: string)
	asked += 1
	local mine = asked
	local ok, answer = pcall(function() return Remote:InvokeServer(action, picked, if action == "Look" then nil else amount) end)
	if not gui.Enabled or not ok then return end
	if answer == nil then
		gui.Enabled = false
		return
	end
	if answer.Busy then return end
	if answer.Said then
		status.Text, status.TextColor3 = (string.gsub(answer.Said, "%$(%d+)", function(n) return Money(tonumber(n) :: number) end)), if answer.Good then GREEN else RED
		if not answer.Good then UISound.Play("Error") end
	end
	if mine ~= asked then return end
	seen = answer
	Draw()
end


for name, button in tabs do
	button.Activated:Connect(function()
		search.Clear()
		tab, picked, amount, status.Text = name, nil, 1, ""
		Draw()
	end)
end
less.Activated:Connect(function() amount -= 1 Draw() end)
more.Activated:Connect(function() amount += 1 Draw() end)
most.Activated:Connect(function()
	local totals = Totals()
	local money = Afford.Funds()
	amount = #totals
	if tab == "Buy" then
		while amount > 1 and totals[amount] > money do amount -= 1 end
	end
	Draw()
end)
local trading = false
trade.Activated:Connect(function()
	if trading or not Totals()[amount] then return end
	trading = true
	Ask(tab)
	trading = false
end)

local function Close() gui.Enabled = false end
close.Activated:Connect(Close)
UIStyle.CloseOutside(backdrop, panel, Close)
require(Client:WaitForChild("PadClose"))(gui, "Enabled", Close)

local visit = 0
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "FleaPrompt" or gui.Enabled then return end
	tab, picked, amount, status.Text, seen = prompt:GetAttribute("Tab") or "Buy", nil, 1, "", nil
	for _, row in rows do row.Box.Visible = false end
	visit += 1
	local mine = visit
	gui.Enabled = true
	Draw()
	Ask("Look")
	while true do
		task.wait(REFRESH)
		if not gui.Enabled or visit ~= mine then return end
		if not trading then Ask("Look") end
	end
end)
