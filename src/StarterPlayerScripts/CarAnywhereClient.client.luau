


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local Afford = require(Client:WaitForChild("Afford"))
local CarCall = require(Client:WaitForChild("CarCall"))
local DragRows = require(Client:WaitForChild("DragRows"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local SearchBox = require(Client:WaitForChild("SearchBox"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local CarAnywhereRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarAnywhere")
local LocalPlayer = Players.LocalPlayer
local theme = UIStyle.Current()

local gui = Instance.new("ScreenGui")
gui.Name = "CarAnywhere"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui:SetAttribute("Window", false)
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(300, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.Parent = gui
UIStyle.Dress(panel, theme.Panel)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = panel
local pad = Instance.new("UIPadding")
for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do pad[side] = UDim.new(0, 10) end
pad.Parent = panel

local rows: { Add: (string, GuiObject, GuiButton?) -> (), Clear: () -> () }?
local function Close()
	gui.Enabled = false
	if rows then rows.Clear() rows = nil end
end
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadMenu"))(gui, "Enabled", Close)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled", true)


LocalPlayer:GetAttributeChangedSignal("WindowOpen"):Connect(function() if LocalPlayer:GetAttribute("WindowOpen") then Close() end end)

local GREEN, MUTED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(160, 160, 166)
local prices: { TextLabel } = {}
local opened = 0

local head = UIStyle.Make("Frame", { Name = "Head", BackgroundTransparency = 1, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 32), Parent = panel })
local title = UIStyle.Label("", 18, { Size = UDim2.fromScale(1, 1), Parent = head })
UIStyle.CloseButton(head, Close, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 6, 0.5, 0) })
local list = UIStyle.Make("ScrollingFrame", { LayoutOrder = 1, BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
	VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, Parent = panel })

local names: { string } = {}
local Draw: () -> ()
local finder = UIStyle.Make("Frame", { Name = "Finder", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = head })


local function Place(up: boolean)
	panel.AnchorPoint = Vector2.new(0.5, if up then 0 else 0.5)
	panel.Position = if up then UDim2.new(0.5, 0, 0, 4) else UDim2.new(0.5, 0, 0.5, if workspace.CurrentCamera.ViewportSize.Y < 500 then -16 else 0)
end
local search = SearchBox.New({ Parent = finder, Right = UDim2.new(1, -42, 0.5, 0), Width = 0, Fold = "Always", Left = 0, Lists = { list }, Changed = function() Draw() end,
	Over = function(over)
		title.Visible = not over
		Place(over and UIStyle.Touch())
	end })

local function Prices()
	local price = CarCall.Mine(LocalPlayer)
	if not price then return end
	for _, label in prices do
		label.Text = ShopCatalog.Cost(price)
		label.TextColor3 = if Afford.Can(Hell.Price(price), true) then GREEN else MUTED
	end
end

function Draw()
	table.clear(prices)
	if rows then rows.Clear() rows = nil end
	for _, child in list:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	list.CanvasPosition, list.CanvasSize = Vector2.zero, UDim2.new()
	local touch = UIStyle.Touch()
	local drag = DragRows.New(list, 46, function(name, place)
		table.insert(names, place, table.remove(names, table.find(names, name)) :: string)
		CarAnywhereRE:FireServer("Move", name, place)
	end)
	rows = drag
	local found = {}
	for _, name in names do
		if not search.On() or search.Has(name) then table.insert(found, name) end
	end
	local movable = #names > 1 and not search.On()
	local right = if not movable then 12 elseif touch then 46 else 38
	for _, name in found do
		local row = UIStyle.Row("TextButton", { Name = "Car", Size = UDim2.new(1, 0, 0, 40), Parent = list })
		UIStyle.Label(name, 16, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -72 - right, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		table.insert(prices, UIStyle.Label("", 15, { Name = "Price", Position = UDim2.new(1, -56 - right, 0, 0), Size = UDim2.new(0, 56, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = row }))
		row.Activated:Connect(function()
			Close()
			CarAnywhereRE:FireServer("Spawn", name)
		end)
		drag.Add(name, row, if movable then DragRows.Grip(row, touch) else nil)
	end
	if search.On() and #found == 0 then UIStyle.Label("Nothing found", 15, { TextColor3 = MUTED, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -12, 0, 40), Parent = list }) end
	Prices()
end

CarAnywhereRE.OnClientEvent:Connect(function(action: string, sent: { string })
	if action ~= "List" then return end
	names = sent
	title.Text = if #names > 0 then "Personal vehicle" else "No vehicles"

	local shown = math.min(#names, 6, math.max(1, math.floor((workspace.CurrentCamera.ViewportSize.Y - 196) / 46)))
	list.Size, list.Visible = UDim2.new(1, 0, 0, shown * 46), #names > 0
	list.ScrollBarThickness = if #names > shown then 4 else 0
	finder.Visible = #names > shown
	Draw()
	Place(false)
	gui.Enabled = true
	opened += 1
	local this = opened
	while gui.Enabled and opened == this do
		task.wait(0.5)
		Prices()
	end
end)

local function Toggle()
	if gui.Enabled then Close() else CarAnywhereRE:FireServer("List") end
end

require(ReplicatedStorage:WaitForChild("HudActions")).Register("Call a car", 1.7, Toggle)

local function Bind()
	ContextActionService:UnbindAction("CallCar")
	ContextActionService:BindAction("CallCar", function(_, state)
		if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() and (gui.Enabled or not LocalPlayer:GetAttribute("WindowOpen")) then Toggle() end
		return Enum.ContextActionResult.Pass
	end, UserInputService.TouchEnabled and LocalPlayer:GetAttribute("HasCarPass") == true, PlayerSettings.Key("CallCar"))
	ContextActionService:SetTitle("CallCar", "Car")
	ContextActionService:SetPosition("CallCar", UDim2.new(1, -240, 1, -170))
end
Bind()
if PlayerSettings.Changed then PlayerSettings.Changed:Connect(Bind) end
LocalPlayer:GetAttributeChangedSignal("HasCarPass"):Connect(Bind)
