



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local Afford = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Afford"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ShopShut = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ShopShut"))
local Options = require(ReplicatedStorage:WaitForChild("CharacterOptions"))
local BodyPreview = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("BodyPreview"))
local BareHead = require(ReplicatedStorage.Client:WaitForChild("BareHead"))
local BankLine = require(ReplicatedStorage.Client:WaitForChild("BankLine"))
local LazyCards = require(ReplicatedStorage.Client:WaitForChild("LazyCards"))
local PadWay = require(ReplicatedStorage.Client:WaitForChild("PadWay"))
local ShopFormat = require(ReplicatedStorage:WaitForChild("ShopCatalog")).Cost
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local openRE = remotes:WaitForChild("BarberOpen")
local buyRF = remotes:WaitForChild("BarberBuy")

local player = Players.LocalPlayer
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 196)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local KINDS, CARD = 92, 112
local TALL = if UIStyle.Touch() then 46 else 40
local TOP = if UIStyle.Touch() then 54 else 48
local BEARDS, DYES = "Beards", "Dye"

local New, Label = UIStyle.Make, UIStyle.Label

local gui = New("ScreenGui", { Name = "Barber", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(ReplicatedStorage.Client.MenuPrompts)(gui, "Enabled")
local UISound = require(ReplicatedStorage.Client.UISound)
local panel, title = UIStyle.Window("", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = gui })
local preview = BodyPreview.new({ Position = UDim2.fromOffset(12, TOP), Parent = panel })
local status = Label("", 14, { Position = UDim2.new(1, -364, 0, 14), Size = UDim2.fromOffset(300, 22), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREY, Parent = panel })
local Say = BankLine(status)
local function List(layout: Instance): ScrollingFrame
	return New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4, Parent = panel }, { layout })
end
local kinds = List(New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }))
New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = kinds })
local cells = New("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder })
local list = List(cells)
New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = list })
local lazy = LazyCards.new(list)
local done = UIStyle.TextButton("Done", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(90, TALL), Parent = panel }, true)
local pay = UIStyle.TextButton("", { TextSize = 18, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Parent = panel })
UIStyle.ShopSize(panel, Vector2.new(684, 460), function(width: number)
	local you = if width > 800 then 300 else 200
	preview.View.Size = UDim2.new(0, you - 8, 1, -TOP - 12)
	kinds.Position, kinds.Size = UDim2.fromOffset(you + 12, TOP), UDim2.new(0, KINDS, 1, -TOP - 12)
	list.Position, list.Size = UDim2.fromOffset(you + KINDS + 20, TOP), UDim2.new(1, -you - KINDS - 28, 1, -TOP - TALL - 20)
	done.Position, pay.Size = UDim2.new(0, you + KINDS + 22, 1, -12), UDim2.new(1, -you - KINDS - 132, 0, TALL)
	local room = width - you - KINDS - 28 - 8
	local across = (room + 6) // (CARD + 6)
	cells.CellSize = UDim2.fromOffset((room + 6) // across - 6, 122)
end)

local level, current = "Cheap", {}
local clerk: Vector3? = nil
local reach = 17
local busy = false
local trying: { [string]: any } = {}
local refresh: { () -> () } = {}

local function Refresh()
	for _, step in refresh do step() end
	local any, total = next(trying) ~= nil, 0
	for key, value in trying do total += Options.BarberPrice(level, key, value, current.Owned) or 0 end
	pay.Text = if not any then "Pick one" elseif total == 0 then "Change" else "Pay " .. ShopFormat(total)
	pay.Active, pay.AutoButtonColor, pay.Selectable = any, any, any
	Afford.Show(pay, any and Afford.Can(Hell.Price(total)))
	done.Text = if any then "Cancel" else "Done"
	if not current.Look then return end
	local look = table.clone(current.Look)
	for key, value in trying do look[key] = value end
	look.Hat, look.Mask = 0, 0
	preview.Show(look, "Hair")
end



local function Card(order: number, name: string, key: string, value: any, picture: any)
	local price = Options.BarberPrice(level, key, value)
	local card = New("TextButton", { Text = "", LayoutOrder = order, AutoButtonColor = price ~= nil, Parent = list })
	UIStyle.Dress(card, UIStyle.Current().HudBox or UIStyle.Current().Small)
	local back = New("Frame", { BackgroundColor3 = if typeof(picture) == "Color3" then picture else Color3.fromRGB(92, 92, 98), BorderSizePixel = 0,
		Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 0, 78) }, { New("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	back:SetAttribute("KeepColour", true)
	back.Parent = card
	if picture == nil and current.Look then BareHead(current.Look, 52, back) end
	if type(picture) == "string" then
		lazy.Add(card, function()
			New("ImageLabel", { BackgroundTransparency = 1, Image = picture, ImageTransparency = if price then 0 else 0.5, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit, Parent = back })
		end)
	end
	Label(name, 13, { Position = UDim2.fromOffset(7, 84), Size = UDim2.new(1, -12, 0, 17), FontFace = UIStyle.Current().Bold, TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = if price then WHITE else GREY, Parent = card })
	local cost = Label(if price then "" else "Parnell's only", 13, { Position = UDim2.fromOffset(7, 101), Size = UDim2.new(1, -12, 0, 16), TextColor3 = GREY, Parent = card })
	if not price then return end
	local ring = New("UIStroke", { Color = WHITE, Thickness = 2, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	PadWay(list, card, pay)
	card.Activated:Connect(function()
		if busy then return end
		trying[key] = if current[key] ~= value and trying[key] ~= value then value else nil
		Say("")
		Refresh()
	end)
	table.insert(refresh, function()
		local on = current[key] == value
		cost.Text = if on then "Current" elseif Options.BarberPrice(level, key, value, current.Owned) == 0 then "Owned" else ShopFormat(price)
		cost.TextColor3 = if on then GREY else GREEN
		ring.Enabled = if trying[key] ~= nil then trying[key] == value else on
	end)
end
pay.Activated:Connect(function()
	if busy or next(trying) == nil then return end
	busy = true
	Say("Cutting", GREY)
	local ok, success, message, now = pcall(buyRF.InvokeServer, buyRF, trying)
	busy = false
	if not gui.Enabled then return end
	Say(if ok then message else "Try again", if ok and success then GREEN else RED, 3)
	if not (ok and success) then UISound.Play("Error") end
	if ok and success and now then
		current = now
		table.clear(trying)
		Refresh()
	end
end)

local function ShowKind(name: string)
	for _, child in kinds:GetChildren() do
		if child:IsA("TextButton") then
			UIStyle.Open(child, child.Name == name)
		end
	end
	table.clear(refresh)
	lazy.Clear()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	list.CanvasPosition = Vector2.zero
	if name == BEARDS then
		for order, beard in table.move(Options.ShopBeards, 1, #Options.ShopBeards, #Options.FacialHair + 1, table.clone(Options.FacialHair) :: { any }) do
			Card(order, beard.Name, "FacialHair", beard.Id, if beard.Id == 0 then nil elseif beard.Accessory then `rbxthumb://type=Asset&id={beard.Id}&w=150&h=150` else `rbxassetid://{beard.Id}`)
		end
	elseif name == DYES then
		for step, colours in { Options.HairColours, Options.ShopHairColours } do
			for order, colour in colours do
				Card(step * 100 + order, colour.Name, "HairColour", colour.Hex, if colour.Hex == "Natural" then Color3.fromRGB(90, 70, 55) else Color3.fromHex(colour.Hex))
			end
		end
	else
		for order, hair in Options.Cuts(name) do
			Card(order, hair.Name, "Hair", hair.Id, if hair.Id == 0 then nil else `rbxthumb://type=Asset&id={hair.Id}&w=150&h=150`)
		end
	end
	Refresh()
end

do
	local names = table.clone(Options.HairKinds)
	table.insert(names, BEARDS)
	table.insert(names, DYES)
	for order, name in names do
		local row = UIStyle.Row("TextButton", { Name = name, LayoutOrder = order, AutoButtonColor = false, Size = UDim2.new(1, -6, 0, if UIStyle.Touch() then 46 else 36), Parent = kinds })
		Label(name, 14, { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -9, 1, 0), FontFace = UIStyle.Current().Bold, Parent = row })
		row.Activated:Connect(function() ShowKind(name) end)
	end
end

local function SetOpen(on: boolean)
	gui.Enabled = on
	if on then return end
	clerk = nil
	table.clear(trying)
	preview.Clear()
end
done.Activated:Connect(function() SetOpen(false) end)
UIStyle.CloseButton(panel, function() SetOpen(false) end)
require(ReplicatedStorage.Client:WaitForChild("PadClose"))(gui, "Enabled", function() SetOpen(false) end)
openRE.OnClientEvent:Connect(function(newLevel: string, name: string, now, at: Vector3, leave: number)
	level, current, clerk, reach = newLevel, now or {}, at, leave
	title.Text = name
	Say("")
	table.clear(trying)
	SetOpen(true)
	kinds.CanvasPosition = Vector2.zero
	ShowKind(Options.HairKinds[1])
end)
player.CharacterAdded:Connect(function() if gui.Enabled then SetOpen(false) end end)
RunService.Heartbeat:Connect(function()
	if not clerk then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local gone = root and (root.Position - clerk).Magnitude > reach
	local shut = ShopShut(clerk)
	if shut then Notify.Show("Closed") elseif gone then Notify.Show("Too far away") end
	if shut or gone or not root or player.Character:GetAttribute("Downed") then SetOpen(false) end
end)
