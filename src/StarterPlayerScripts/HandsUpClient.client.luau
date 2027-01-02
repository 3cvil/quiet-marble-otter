



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local ToolPicture = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ToolPicture"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local PocketsRE = RemoteEvents:WaitForChild("HandsUpPockets")
local RobbedRE = RemoteEvents:WaitForChild("Robbed")
local LocalPlayer = Players.LocalPlayer

local RAISE = math.rad(170)
local SPEED = 8


local raised = {}

local function Show(torso: BasePart, name: string, on: boolean)
	local prompt = torso:FindFirstChild(name)
	if prompt and prompt.Enabled ~= on then prompt.Enabled = on end
end

type Item = { string }
type Shown = { Id: number, Name: string, Items: { Item } }
local seen: { [number]: Shown } = {}
local theirs: Shown? = nil
local Redraw: () -> ()

local function Nearest(): Shown?
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local best, near = nil, math.huge
	for id, shown in seen do
		local player = Players:GetPlayerByUserId(id)
		local body = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local far = if root and body then (root.Position - body.Position).Magnitude else 1e6
		if far < near - (if theirs and best and theirs.Id == best.Id then 1 else 0) then best, near = shown, far end
	end
	return best
end

local PROMPTS_EVERY = 0.1
local sincePrompts = 0
RunService.PreSimulation:Connect(function(dt)
	sincePrompts += dt
	local prompts = sincePrompts >= PROMPTS_EVERY
	if prompts then sincePrompts = 0 end
	local armed = prompts and MeleeConfig.HoldsWeapon(LocalPlayer.Character)
	if prompts and next(seen) then
		local nearest = Nearest()
		if nearest ~= theirs then
			theirs = nearest
			Redraw()
		end
	end
	for character in raised do
		if not character.Parent then raised[character] = nil end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then continue end
		local target = if character:GetAttribute("HandsUp") then 1 else 0
		local amount = raised[character] or 0
		local torso = (prompts or target > 0 or amount > 0) and character:FindFirstChild("Torso")
		if torso then
			if amount ~= target then
				amount = if target > amount then math.min(amount + dt * SPEED, 1) else math.max(amount - dt * SPEED, 0)
				raised[character] = amount
			end
			if amount > 0 then
				local right, left = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
				if right then right.Transform = right.Transform:Lerp(CFrame.Angles(0, 0, RAISE), amount) end
				if left then left.Transform = left.Transform:Lerp(CFrame.Angles(0, 0, -RAISE), amount) end
			end
			if not prompts then continue end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local other = player ~= LocalPlayer and humanoid ~= nil and humanoid.Health > 0 and not character:GetAttribute("Downed")
			local up = other and character:GetAttribute("HandsUp") == true
			local on = up and seen[player.UserId]
			local first = on and on.Items[1] and on.Items[1][1]
			Show(torso, "Rob", (first == "Cash" or first == "Dirty Money") and armed and humanoid.SeatPart == nil and not character:GetAttribute("NewPlayerShield")
				and not character:FindFirstChildOfClass("ForceField"))
		end
	end
end)



local THEME = UIStyle.Current()
local GOLD = Color3.fromRGB(232, 192, 92)
local WIDE, NARROW, TALL, SHORT, GAP, EDGE = 86, 74, 74, 58, 5, 8

local gui = UIStyle.Make("ScreenGui", { Name = "OnShow", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, Parent = LocalPlayer:WaitForChild("PlayerGui") })
local card = UIStyle.Make("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
	AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), Parent = gui }, {
	UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, EDGE), PaddingRight = UDim.new(0, EDGE), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, EDGE) }),
	UIStyle.Make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})
UIStyle.Dress(card, THEME.Panel)
local title = UIStyle.Label("", 16, { Name = "Title", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20),
	TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
local grid = UIStyle.Make("Frame", { Name = "Items", BackgroundTransparency = 1, LayoutOrder = 2, Parent = card }, {
	UIStyle.Make("UIGridLayout", { CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})
TopStack.Track(card, TopStack.Order.OnShow)

local mine: { Items: { Item }, By: { string } }? = nil


local ToolsFolder = ReplicatedStorage:WaitForChild("Tools")
local looks: { [string]: Tool | false } = {}
local function Look(name: string): Tool?
	if looks[name] == nil then
		local found = ToolsFolder:FindFirstChild(if name == "Cash" then "Clean Bank Notes" else name, true)
		looks[name] = if found and found:IsA("Tool") then found else false
	end
	return looks[name] or nil
end

local function Slot(name: string, count: string, order: number, wide: number, tall: number)
	local size = if TopStack.IsShort() then 11 else 12
	local box = UIStyle.Row("Frame", { LayoutOrder = order, Parent = grid })
	local look = Look(name)
	local picture = look and ToolPicture.New(look, { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(wide - 8, tall - 22), Parent = box })
	local label = UIStyle.Label(name, size, { FontFace = THEME.Bold, TextWrapped = picture == nil, TextScaled = picture ~= nil, TextXAlignment = Enum.TextXAlignment.Center,
		Position = if picture then UDim2.new(0, 3, 1, -18) else UDim2.fromOffset(3, 3), Size = if picture then UDim2.new(1, -6, 0, 15) else UDim2.new(1, -6, 1, -6), Parent = box })
	if picture then UIStyle.Make("UITextSizeConstraint", { MaxTextSize = size, Parent = label }) end
	if count ~= "" then
		UIStyle.Label(count, size + 1, { TextXAlignment = Enum.TextXAlignment.Right, FontFace = THEME.Bold,
			Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 0, 15), ZIndex = 3, Parent = box })
	end
end

function Redraw()
	local shown = if mine then mine.Items elseif theirs then theirs.Items else nil
	gui.Enabled = shown ~= nil and not LocalPlayer:GetAttribute("WindowOpen")
	if not shown then return end
	if mine then
		title.Text = if #mine.By == 0 then "Others can see your inventory"
			elseif #mine.By == 1 then mine.By[1] .. " sees your inventory"
			else #mine.By .. " people see your inventory"
		title.TextColor3 = if #mine.By > 0 then GOLD else Color3.new(1, 1, 1)
	elseif theirs then
		title.Text = theirs.Name .. "'s inventory"
		title.TextColor3 = Color3.new(1, 1, 1)
	end
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	local short = TopStack.IsShort()
	local across, wide = if short then 6 else 7, if short then NARROW else WIDE
	local lines = if mine then 1 else 2
	local tall = if short then SHORT else TALL
	local room = across * lines
	local fits = if #shown > room then room - 1 else #shown
	for i = 1, fits do Slot(shown[i][1], shown[i][2], i, wide, tall) end
	if #shown == 0 then Slot("Nothing", "", 1, wide, tall) elseif fits < #shown then Slot("+" .. #shown - fits, "", room, wide, tall) end
	local boxes = math.clamp(#shown, 1, room)
	local rows, columns = math.ceil(boxes / across), math.min(boxes, across)
	grid.UIGridLayout.CellSize = UDim2.fromOffset(wide, tall)
	grid.Size = UDim2.fromOffset(columns * (wide + GAP) - GAP, rows * (tall + GAP) - GAP)
end
LocalPlayer:GetAttributeChangedSignal("WindowOpen"):Connect(Redraw)

PocketsRE.OnClientEvent:Connect(function(what: string, a: any, b: any, c: any)
	if what == "Mine" then
		mine = { Items = a, By = b }
	elseif what == "Down" then
		mine = nil
	elseif what == "See" then
		seen[a] = { Id = a, Name = b, Items = c }
		theirs = Nearest()
	elseif what == "Gone" then
		seen[a] = nil
		theirs = Nearest()
	end
	Redraw()
end)

RobbedRE.OnClientEvent:Connect(function(what: string, name: string, cash: number?, bundles: number?)
	local haul = {}
	if cash and cash > 0 then table.insert(haul, "$" .. cash) end
	if bundles and bundles > 0 then table.insert(haul, CarriedMoney.Say(bundles)) end
	local text = if #haul > 0 then table.concat(haul, ", ") else "Nothing"
	Notify.Show(if what == "Took" then "Robbed " .. name else name .. " robbed you", text)
end)
