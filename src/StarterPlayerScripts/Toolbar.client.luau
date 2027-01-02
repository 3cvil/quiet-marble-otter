








local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local BikePoses = require(ReplicatedStorage:WaitForChild("BikePoses"))
local BarrelWear = require(ReplicatedStorage:WaitForChild("BarrelWear"))
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local GunWords = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GunWords"))
local FoldLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("FoldLayout"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local MenuLook = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuLook"))
local AdminRanks = require(ReplicatedStorage:WaitForChild("AdminRanks"))
local GunPrices = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("Weapons"):WaitForChild("Guns"):WaitForChild("Prices"))

local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 170, 170)
local GREEN = Color3.fromRGB(110, 210, 110)
local AMBER = Color3.fromRGB(240, 180, 60)
local RED = Color3.fromRGB(235, 70, 70)

local SLOTS = 10
local GREYED = 0.7

local GAP = 5
local CELL = 60
local ROWS_SHOWN = 4
local KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9, [Enum.KeyCode.Zero] = 10,
}
local SLOT_STYLE = THEME.HudBox or THEME.Small
local ROUND, BARE = 2, 3
local LIST, LIST_ROW = 2, 40



local PHONE_CELL = 56
local PHONE_COLS = 6
local PHONE_LEFT = 270
local PHONE_RIGHT = 190
local function Touch(): boolean return UIStyle.Touch() end
local function Down(): boolean return HudLayout.Get("Toolbar").d == 1 end

local function BarUsual(): boolean return HudLayout.On("Toolbar") and not HudLayout.Moved("Toolbar") and not Down() end
local function PhoneSlots(whole: boolean): number
	local size = HudLayout.Size("Toolbar")
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(749, 381)
	local room = view.X - PHONE_LEFT - PHONE_RIGHT
	local _, area = HudLayout.Area()
	if Down() then room = area.Y - 16 elseif whole then room = area.X - 16 end
	return math.clamp(math.floor((room - math.floor(PHONE_CELL * 0.7) * size) / ((PHONE_CELL + GAP) * size)), 3, SLOTS)
end
local function Shown(): number
	local usual = if Touch() then PhoneSlots(HudLayout.Moved("Toolbar")) else SLOTS
	local own = HudLayout.Get("Toolbar").n
	if own == 0 then return usual end
	local count = if Touch() then math.min(own + 2, PhoneSlots(true)) else own + 2
	return if (player:GetAttribute("TutorialStep") or 0) > 0 then math.max(count, usual) else count
end
local function Cols(): number
	local own = HudLayout.Get("Bag").q
	return if own > 0 then own + 3 elseif Touch() then PHONE_COLS else SLOTS
end
local function MostRows(): number
	local own = HudLayout.Get("Bag").r
	if own == 0 then return if Touch() then 2 else ROWS_SHOWN end
	return if Touch() then math.min(own + 1, 3) else own + 1
end
local function GridWidth(): number return Cols() * CELL + (Cols() - 1) * GAP end
local HELD_TRANSPARENCY = THEME.Row.Selected

local function SlotStyle(): any
	local style, look = HudLayout.Style("Toolbar", SLOT_STYLE, true), HudLayout.Get("Toolbar").k
	if look == ROUND then style.Corner = 999
	elseif look == BARE then
		style.Transparency = 1
		if style.Stroke then style.Stroke.Transparency = 1 end
	end
	return style
end

local function BagStyle(): any
	local style = HudLayout.Style("Bag", SLOT_STYLE)
	style.Color = SLOT_STYLE.Color
	return style
end

local function DressWords(id: string, object: TextButton | TextBox, style: any)
	UIStyle.Dress(object, style)
	object.TextTransparency = HudLayout.Clear(id, 0)
	local outline = object:FindFirstChild("TextOutline")
	if outline and outline:IsA("UIStroke") then outline.Transparency = HudLayout.Clear(id, THEME.TextStroke.Transparency) end
end



task.spawn(function()
	while true do
		pcall(function()
			if StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) then
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			end
		end)
		task.wait(0.5)
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Toolbar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 4
gui.Parent = player:WaitForChild("PlayerGui")

local New = UIStyle.Make
local function Label(props)
	props.BackgroundTransparency = 1
	props.TextColor3 = props.TextColor3 or WHITE
	props.FontFace = props.FontFace or THEME.Bold
	local label = New("TextLabel", props)
	UIStyle.Outline(label)
	return label
end

local bar = New("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
	AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = gui }, {
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom }),
})
local barScale = New("UIScale", { Parent = bar })
bar:SetAttribute("Window", false)
MenuLook.Watch(bar)


local PAD = 10
local GRID_WIDTH = SLOTS * CELL + (SLOTS - 1) * GAP
local inventory = New("Frame", { Name = "Inventory", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -86),
	Size = UDim2.fromOffset(GRID_WIDTH + 2 * PAD, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = gui })
local inventoryScale = New("UIScale", { Parent = inventory })
New("UIPadding", { PaddingTop = UDim.new(0, PAD), PaddingBottom = UDim.new(0, PAD), PaddingLeft = UDim.new(0, PAD), PaddingRight = UDim.new(0, PAD), Parent = inventory })
New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = inventory })
local header = New("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 1, Parent = inventory })
local title = Label({ Text = "Inventory", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0, 120, 1, 0), Parent = header })
local hint = Label({ Text = "", FontFace = THEME.Font, TextSize = 13, TextColor3 = GREY,
	TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(110, 0), Size = UDim2.new(1, -330, 1, 0), Parent = header })
local search = New("TextBox", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46, 0, 0), Size = UDim2.new(0, 164, 1, 0),
	PlaceholderText = "Search", Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15,
	FontFace = THEME.Font, TextColor3 = WHITE, PlaceholderColor3 = GREY, Parent = header }, {
	New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
})

local valuesButton = New("TextButton", { Name = "Values", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -218, 0, 0), Size = UDim2.new(0, 70, 1, 0),
	Text = "Value", TextSize = 15, FontFace = THEME.Bold, TextColor3 = GREY, AutoButtonColor = false, Visible = false, Parent = header })
UIStyle.Outline(valuesButton)
valuesButton.Activated:Connect(function() PlayerSettings.Set("GunValues", 1 - PlayerSettings.Get("GunValues")) end)
local function ShowValues(): boolean
	return (player:GetAttribute("StaffLevel") or 0) >= AdminRanks.STAFF and PlayerSettings.Get("GunValues") == 1
end

local KINDS = { "All", "Pistols", "SMGs", "Shotguns", "Rifles", "Heavy", "Melee", "Throwables", "Medical", "Ammo", "Other" }
local HEAVY = { ["Minigun"] = true, ["M249"] = true, ["MG42"] = true, ["BFG-50"] = true }
local THROWN = { ["Frag Grenade"] = true, ["Flashbang"] = true, ["Molotov"] = true }
local function KindOf(tool: Tool): string
	if tool:HasTag("Gun") then
		local category = tool:GetAttribute("Category")
		if HEAVY[(tool:GetAttribute("SaveId") or tool.Name)] then return "Heavy" end
		if category == "Shotgun" then return "Shotguns" end
		if category == "Pistol" then return "Pistols" end
		return if category ~= "Rifle" and AmmoTypes.Of(tool) == "Pistol" then "SMGs" else "Rifles"
	end
	if tool:HasTag("Melee") then return "Melee" end
	if tool:GetAttribute("AmmoType") ~= nil then return "Ammo" end
	if THROWN[tool.Name] then return "Throwables" end
	return if tool.Name == "Bandage" then "Medical" else "Other"
end
local kind = "All"
local Redraw
local grid
local kindRow = New("ScrollingFrame", { Name = "Kinds", Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
	LayoutOrder = 2, Parent = inventory }, {
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }),
})
local fullRows = 1
local kindButtons: { [string]: TextButton } = {}
for i, name in KINDS do
	local button = New("TextButton", { Name = name, Text = name, TextSize = 14, FontFace = THEME.Bold, TextColor3 = GREY, AutoButtonColor = false,
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), LayoutOrder = i, Parent = kindRow }, {
		New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	})
	UIStyle.Outline(button)
	button.Activated:Connect(function()
		kind = name
		grid.CanvasPosition = Vector2.zero
		Redraw()
	end)
	kindButtons[name] = button
end

grid = New("ScrollingFrame", { Size = UDim2.fromOffset(GRID_WIDTH + 8, CELL), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(), LayoutOrder = 3, Parent = inventory }, {
	New("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }),
})
local empty = Label({ Text = "Nothing else on you.", FontFace = THEME.Font, TextSize = 14, TextColor3 = GREY, Size = UDim2.new(1, 0, 0, 20),
	LayoutOrder = 4, Visible = false, Parent = inventory })

local about = New("Frame", { Name = "About", Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = 5, Parent = inventory })
local aboutName = Label({ Text = "", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	Size = UDim2.new(1, 0, 0, 20), Parent = about })
local aboutLine = Label({ Text = "", FontFace = THEME.Font, TextSize = 14, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 20), Parent = about })

local function DressBag()
	HudLayout.Keep("Bag", inventory)
	UIStyle.Dress(inventory, HudLayout.Style("Bag", THEME.Panel, true))
	local style = BagStyle()
	DressWords("Bag", search, style)
	DressWords("Bag", valuesButton, style)
	for _, button in kindButtons do DressWords("Bag", button, style) end
	for _, label in { title, hint, empty, aboutName, aboutLine } do HudLayout.Fade("Bag", label) end
	grid.ScrollBarImageTransparency = HudLayout.Clear("Bag", 0)
end
local function About(tool: Tool?)
	aboutName.Text, aboutLine.Text = "", ""
	if not tool then return end
	aboutName.Text, aboutLine.Text = tool.Name, GunWords.Line(tool)
end



local slots: { Tool? } = {}
local extra: { Tool } = {}
local backpack: Backpack? = nil
local character: Model? = nil


local function SlotOf(tool: Tool): number?
	for i = 1, SLOTS do if slots[i] == tool then return i end end
	return nil
end

local function Carried(tool: Tool): boolean
	return tool.Parent ~= nil and (tool.Parent == backpack or tool.Parent == character)
end




local function StackKey(tool: Tool): string?
	if tool:HasTag("Gun") then return nil end
	return tool.Name .. "|" .. tostring(tool:GetAttribute("AmmoType") or "")
end

local function StackHead(tool: Tool): Tool?
	local key = StackKey(tool)
	if not key then return nil end
	for i = 1, SLOTS do
		local other = slots[i]
		if other and other ~= tool and StackKey(other) == key then return other end
	end
	for _, other in extra do
		if other ~= tool and StackKey(other) == key then return other end
	end
	return nil
end

local function StackTotal(tool: Tool): (number, boolean)
	local key = StackKey(tool)
	if not key then return 1, false end
	local rounds = tool:FindFirstChild("Rounds")
	local isAmmo = rounds ~= nil and rounds:IsA("ValueBase")
	local total = 0
	for _, list in { slots, extra } do
		for _, other in list do
			if other == tool or (key and StackKey(other) == key) then
				local r = other:FindFirstChild("Rounds")
				total += if isAmmo then (if r and r:IsA("ValueBase") then r.Value else 0)
					else other:GetAttribute("Count") or 1
			end
		end
	end
	return total, isAmmo
end

local function Short(n: number): string
	if n < 1000 then return tostring(n) end
	if n < 10000 then return (string.gsub(("%.1fk"):format(math.floor(n / 100) / 10), "%.0k", "k")) end
	if n < 1e6 then return ("%dk"):format(math.floor(n / 1000)) end
	return (string.gsub(("%.1fm"):format(math.floor(n / 1e5) / 10), "%.0m", "m"))
end


local stowed: { [Tool]: true? } = {}
local function Stowed(tool: Tool): boolean
	if stowed[tool] then return true end
	local key = StackKey(tool)
	if key then
		for other in stowed do if StackKey(other) == key then return true end end
	end
	return false
end
local function Unstow(tool: Tool)
	local key = StackKey(tool)
	for other in stowed do
		if other == tool or (key and StackKey(other) == key) then stowed[other] = nil end
	end
end



local layout: { string } = {}
local restoring = true
local HANDED_BACK = 5
local SETTLED = 1

local function Place(tool: Tool)
	if SlotOf(tool) or table.find(extra, tool) then return end

	if StackHead(tool) then table.insert(extra, tool) return end
	for i = 1, SLOTS do
		if not slots[i] then slots[i] = tool return end
	end
	table.insert(extra, tool)
end


local function Restore()
	local waiting: { Tool } = {}
	for i = 1, SLOTS do if slots[i] then table.insert(waiting, slots[i]) end end
	table.move(extra, 1, #extra, #waiting + 1, waiting)
	table.clear(slots)
	table.clear(extra)
	table.clear(stowed)
	local gap = table.find(layout, "")
	for i, name in layout do
		for k, tool in waiting do
			if tool.Name == name then
				table.remove(waiting, k)
				if i <= SLOTS then slots[i] = tool else
					local head = StackHead(tool)
					if gap and gap <= SLOTS and not (head and SlotOf(head)) then stowed[tool] = true end
					table.insert(extra, tool)
				end
				break
			end
		end
	end
	for _, tool in waiting do Place(tool) end
end

local function Layout(): { string }
	local now = {}
	for i = 1, SLOTS do now[i] = if slots[i] then slots[i].Name else "" end
	for _, tool in extra do table.insert(now, tool.Name) end
	return now
end


local function Tidy()
	for i = #extra, 1, -1 do
		if not Carried(extra[i]) then stowed[table.remove(extra, i) :: Tool] = nil end
	end
	for i = 1, SLOTS do
		local gone = slots[i]
		if gone and not Carried(gone) then
			slots[i] = nil

			local key = StackKey(gone)
			if key then
				for k, other in extra do
					if StackKey(other) == key then
						slots[i] = table.remove(extra, k)
						break
					end
				end
			end
		end
	end
	for i = 1, SLOTS do
		if not slots[i] then

			for k, tool in extra do
				local head = StackHead(tool)
				if not (head and SlotOf(head)) and not Stowed(tool) then
					slots[i] = table.remove(extra, k)
					break
				end
			end
		end
	end
	Redraw()
end

local function Watch(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("Tool") then Place(child) end
	end
	container.ChildAdded:Connect(function(child)
		if not child:IsA("Tool") then return end
		Place(child)
		if restoring then Restore() end
		Redraw()
	end)

	container.ChildRemoved:Connect(function() task.defer(Tidy) end)
end



local function Humanoid(): Humanoid?
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function Held(): Tool?
	return character and character:FindFirstChildOfClass("Tool")
end


local function May(tool: Tool): boolean
	return BikePoses.MayHold(tool, BikePoses.Vehicle(character), BikePoses.Driving(character))
end

local function Toggle(tool: Tool?)
	local humanoid = Humanoid()
	if not tool or not humanoid or humanoid.Health <= 0 then return end
	if tool.Parent == character then
		humanoid:UnequipTools()
	elseif May(tool) and not character:GetAttribute("OnFire") then
		humanoid:EquipTool(tool)
	end
end



local function Swap(a, b, byHand: boolean?)
	local function Get(at) return if at[1] == "slot" then slots[at[2]] else extra[at[2]] end
	local function Set(at, tool)
		if at[1] == "slot" then slots[at[2]] = tool
		elseif tool then extra[math.min(at[2], #extra + 1)] = tool
		else table.remove(extra, at[2]) end
	end
	restoring = false
	local first, second = Get(a), Get(b)
	Set(a, second)
	Set(b, first)
	if a[1] ~= b[1] then
		local up, down = if a[1] == "slot" then first else second, if a[1] == "slot" then second else first
		if down then Unstow(down) end
		if up and byHand then stowed[up] = true end
	end
	Tidy()
end

local function Stow(index: number)
	local tool = slots[index]
	if not tool then return end
	restoring = false
	slots[index] = nil
	stowed[tool] = true
	table.insert(extra, tool)
	Tidy()
end




local DRAG_START = 10


local function PlaceOf(object: Instance): any?
	local kind, index = object:GetAttribute("PlaceKind"), object:GetAttribute("PlaceIndex")
	if kind == nil or index == nil then return nil end
	return { kind, index }
end
local drag: { At: any, Box: GuiObject, Start: Vector2, Ghost: GuiObject?, Input: InputObject }? = nil
local justDragged = false

local function PlaceUnder(position: Vector2): any?
	for _, object in player.PlayerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		local at = PlaceOf(object)
		if at and object:IsDescendantOf(gui) then return at end
	end
	return nil
end

local function Within(object: GuiObject, position: Vector2): boolean
	local at = position - object.AbsolutePosition
	return at.X >= 0 and at.Y >= 0 and at.X <= object.AbsoluteSize.X and at.Y <= object.AbsoluteSize.Y
end

local function EndDrag(position: Vector2?)
	local current = drag
	drag = nil
	if not current or not current.Ghost then return end
	current.Ghost:Destroy()
	justDragged = true
	task.defer(function() justDragged = false end)
	local target = position and PlaceUnder(position)
	if target and (target[1] ~= current.At[1] or target[2] ~= current.At[2]) then
		Swap(current.At, target, true)
	elseif not target and position and inventory.Visible and current.At[1] == "slot" and Within(inventory, position) and not Within(inventory, current.Start) then
		Stow(current.At[2])
	end
end

UserInputService.InputChanged:Connect(function(input)
	if not drag then return end
	local moving = input.UserInputType == Enum.UserInputType.MouseMovement or input == drag.Input
	if not moving then return end
	local at = Vector2.new(input.Position.X, input.Position.Y)
	if not drag.Ghost then
		if (at - drag.Start).Magnitude < DRAG_START then return end

		local source = if drag.Box.Parent then drag.Box else nil
		if not source then
			for _, object in gui:GetDescendants() do
				local place = PlaceOf(object)
				if place and place[1] == drag.At[1] and place[2] == drag.At[2] then source = object break end
			end
		end
		if not source then drag = nil return end
		local ghost = source:Clone()
		ghost:SetAttribute("PlaceKind", nil)
		ghost:SetAttribute("PlaceIndex", nil)
		for _, object in ghost:GetDescendants() do
			if object:IsA("GuiObject") then object.Active = false end
		end
		ghost:RemoveTag(UIStyle.BOX_TAG)
		ghost.Active = false
		ghost.AnchorPoint = Vector2.new(0.5, 0.5)
		local scale = HudLayout.Size(if source:IsDescendantOf(bar) then "Toolbar" else "Bag")
		ghost.Size = UDim2.fromOffset(source.AbsoluteSize.X / scale, source.AbsoluteSize.Y / scale)
		if scale ~= 1 then New("UIScale", { Scale = scale, Parent = ghost }) end
		ghost.ZIndex = 50
		ghost.Parent = gui
		drag.Ghost = ghost
		for _, object in ghost:GetDescendants() do
			if object:IsA("GuiObject") then object.ZIndex += 50 end
		end
		ghost.BackgroundTransparency = math.min(ghost.BackgroundTransparency + 0.25, 0.9)
	end
	local inset = gui.AbsolutePosition
	drag.Ghost.Position = UDim2.fromOffset(at.X - inset.X, at.Y - inset.Y)
end)

UserInputService.InputEnded:Connect(function(input)
	if not drag then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input == drag.Input then
		EndDrag(Vector2.new(input.Position.X, input.Position.Y))
	end
end)

local function OnPad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		or (RunService:IsStudio() and workspace:GetAttribute("StudioPad") == true)
end

local function Click(at)
	if justDragged then return end
	Toggle(if at[1] == "slot" then slots[at[2]] else extra[at[2]])
	if not inventory.Visible then return end
	if OnPad() or (Touch() and Held()) then inventory.Visible = false end
	Redraw()
end



type Drawn = { Box: TextButton, Facts: { any }, Outline: UIStroke, Style: { any }, Held: boolean, Used: boolean,
	HeldFill: number, HeldEdge: number }
local boxes: { [string]: Drawn } = {}


local function ShowHeld(drawn: Drawn, held: boolean)
	if drawn.Held == held then return end
	drawn.Held = held
	local box, outline, style = drawn.Box, drawn.Outline, drawn.Style
	box.BackgroundTransparency = if held then drawn.HeldFill else style[1]
	outline.Thickness = if held then 2 else style[2]
	outline.Transparency = if held then drawn.HeldEdge else style[3]
	outline.Color = if held then WHITE else style[4]
end

local MakeBox
local function Box(tool: Tool?, key: string?, at, size: number, parent: Instance, order: number)
	local total, isAmmo = 0, false
	if tool then total, isAmmo = StackTotal(tool) end
	local price = tool and inventory.Visible and ShowValues() and tool:HasTag("Gun") and (GunPrices[(tool:GetAttribute("SaveId") or tool.Name)] or GunPrices[tool.Name]) or false
	local barrel = if tool and tool:GetAttribute("BarrelHealth") ~= nil then math.ceil(BarrelWear.Health(tool) * 25) / 25 else 1
	local may = tool == nil or May(tool)
	local widget = if parent == bar then "Toolbar" else "Bag"
	local facts = { may, tool or false, if tool then tool.Name else "", if tool then tool.TextureId else "", key or "", size, total, isAmmo, price, barrel,
		HudLayout.Key(widget) }
	local id = (if parent == bar then "bar " else "bag ") .. at[1] .. at[2]
	local drawn = boxes[id]
	local same = drawn ~= nil
	if drawn then
		for i, fact in facts do same = same and drawn.Facts[i] == fact end
		if not same then drawn.Box:Destroy() end
	end
	if not drawn or not same then
		local box = MakeBox(tool, key, at, size, parent, total, isAmmo, price, barrel, may)
		local outline = box:FindFirstChild("StyleOutline")
			or New("UIStroke", { Name = "StyleOutline", ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = 1, Parent = box })
		drawn = { Box = box, Facts = facts, Outline = outline, Held = false, Used = true,
			Style = { MenuLook.Raw(box, "BackgroundTransparency"), outline.Thickness, MenuLook.Raw(outline, "Transparency"), MenuLook.Raw(outline, "Color") },
			HeldFill = if widget == "Toolbar" and HudLayout.Get(widget).k == BARE then 1 else HudLayout.Clear(widget, HELD_TRANSPARENCY),
			HeldEdge = HudLayout.Clear(widget, 0) }
		for _, child in box:GetChildren() do
			if child:IsA("GuiObject") then HudLayout.Fade(widget, child) end
		end
		boxes[id] = drawn
	end
	drawn.Used = true
	drawn.Box.LayoutOrder = order
	ShowHeld(drawn, tool ~= nil and tool.Parent == character)
end



function MakeBox(tool: Tool?, key: string?, at, size: number, parent: Instance, total: number, isAmmo: boolean, price, barrel: number, may: boolean): TextButton
	local box = New("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(size, size), Parent = parent })
	UIStyle.Dress(box, if parent == bar then SlotStyle() else BagStyle())
	local round = parent == bar and HudLayout.Get("Toolbar").k == ROUND
	local list = parent ~= bar and HudLayout.Get("Bag").k == LIST
	if key then
		Label({ Text = key, TextSize = 12, TextColor3 = GREY, TextXAlignment = if round then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, Position = if round then UDim2.new(0.5, -8, 0, 3) else UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(16, 14), ZIndex = 3, Parent = box })
	end
	if tool then
		if tool.TextureId ~= "" then
			New("ImageLabel", { Image = tool.TextureId, BackgroundTransparency = 1, AnchorPoint = Vector2.new(if list then 0 else 0.5, 0.5),
				Position = if list then UDim2.new(0, 5, 0.5, 0) elseif round then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 0.5, -4),
				Size = if list then UDim2.fromOffset(32, 32) else UDim2.fromScale(0.62, 0.62),
				ScaleType = Enum.ScaleType.Fit, Parent = box })
			if not (list or round) then
				Label({ Name = "ItemName", Text = tool.Name, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, -4, 0, 12), ZIndex = 2, Parent = box })
			end
		end
		if list then
			local left = if tool.TextureId ~= "" then 43 else 9
			local right = if isAmmo or total > 1 or price or barrel <= 0 then 52 else 6
			Label({ Text = tool.Name, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -left - right, 1, 0), Parent = box })
		elseif tool.TextureId == "" then
			local name = Label({ Name = "ItemName", Text = tool.Name, TextScaled = true, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52), Size = if round then UDim2.fromScale(0.8, 0.46) else UDim2.new(1, -6, 1, -20), Parent = box })
			New("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 8, Parent = name })
		end
		if isAmmo or total > 1 then
			local top = not (round or list or price) and tool.TextureId == ""
			local name = top and box:FindFirstChild("ItemName")
			if name then name.Position, name.Size = UDim2.new(0.5, 0, 0.5, 7), UDim2.new(1, -6, 1, -20) end
			Label({ Text = if isAmmo then Short(total) else "x" .. Short(total), TextSize = 12,
				TextXAlignment = if round then Enum.TextXAlignment.Center else Enum.TextXAlignment.Right,
				AnchorPoint = if round then Vector2.new(0.5, 1) elseif top then Vector2.new(1, 0) elseif list then Vector2.new(1, 0.5) else Vector2.new(1, 1),
				Position = if round then UDim2.new(0.5, 0, 1, -4) elseif top then UDim2.new(1, -5, 0, 3) elseif list then UDim2.new(1, -8, 0.5, 0) else UDim2.new(1, -5, 1, -3), Size = UDim2.fromOffset(40, 14), ZIndex = 3, Parent = box })
		end
		if price then
			local name = box:FindFirstChild("ItemName")
			if name then name.Position, name.Size = UDim2.new(0.5, 0, 0.5, 8), UDim2.new(1, -6, 1, -22) end
			Label({ Text = "$" .. Short(price), TextSize = 12, TextColor3 = GREEN,
				TextXAlignment = if round then Enum.TextXAlignment.Center else Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(if round then 0.5 else 1, 0),
				Position = if round then UDim2.new(0.5, 0, 0, 15) else UDim2.new(1, -4, 0, 3), Size = UDim2.fromOffset(44, 14), ZIndex = 3, Parent = box })
		end
		if barrel < 1 then
			local track = New("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if round then -6 else -4),
				Size = if round then UDim2.new(0.5, 0, 0, 4) else UDim2.new(1, -10, 0, 4),
				BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3, Parent = box }, {
				New("UICorner", { CornerRadius = UDim.new(1, 0) }),
			})
			New("Frame", { Size = UDim2.fromScale(math.max(barrel, 0.02), 1), BorderSizePixel = 0, ZIndex = 4,
				BackgroundColor3 = if barrel <= 0 then RED elseif barrel < 0.3 then RED elseif barrel < 0.6 then AMBER else GREEN, Parent = track }, {
				New("UICorner", { CornerRadius = UDim.new(1, 0) }),
			})
			if barrel <= 0 then
				Label({ Text = "BROKEN", TextSize = 10, TextColor3 = RED, AnchorPoint = Vector2.new(if list then 1 else 0.5, 1),
					Position = if list then UDim2.new(1, -5, 1, -9) else UDim2.new(0.5, 0, 1, -9),
					Size = if list then UDim2.fromOffset(46, 12) else UDim2.new(1, 0, 0, 12), ZIndex = 3, Parent = box })
			end
		end
	end
	if not may then
		for _, object in box:GetDescendants() do
			if object:IsA("TextLabel") then object.TextTransparency = GREYED elseif object:IsA("ImageLabel") then object.ImageTransparency = GREYED end
		end
	end
	box.Activated:Connect(function() Click(at) end)
	box:SetAttribute("PlaceKind", at[1])
	box:SetAttribute("PlaceIndex", at[2])
	if tool then
		box:SetAttribute("Tool", tool.Name)
		local function Show() if inventory.Visible then About(tool) end end
		box.MouseEnter:Connect(Show)
		box.SelectionGained:Connect(Show)
		box.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if drag or input.UserInputState ~= Enum.UserInputState.Begin then return end
			if (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) then return end
			drag = { At = at, Box = box, Start = Vector2.new(input.Position.X, input.Position.Y), Input = input }
		end)
	end
	return box
end

local function SlotSize(): number
	if Touch() then return PHONE_CELL end
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	return if view.X < 800 or view.Y < 500 then 50 else CELL
end

local bagButton = New("TextButton", { Text = "Bag", TextSize = 15, FontFace = THEME.Bold, TextColor3 = WHITE, AutoButtonColor = false,
	LayoutOrder = 99, Visible = false, Parent = bar })
UIStyle.Outline(bagButton)
bagButton.Activated:Connect(function()
	inventory.Visible = not inventory.Visible
	Redraw()
end)

local function DressBar()
	HudLayout.Keep("Toolbar", bar)
	bar.UIListLayout.FillDirection = if Down() then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
	bar.UIListLayout.HorizontalAlignment = if Down() then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
	DressWords("Toolbar", bagButton, SlotStyle())
end



local bagTall = 1
local function PlaceBag()
	local view = workspace.CurrentCamera.ViewportSize
	local at, area = HudLayout.Area()
	local own, size, wide = HudLayout.Get("Bag"), HudLayout.Size("Bag"), GridWidth() + 2 * PAD
	local scale = math.min(1, (view.X - 20) / wide) * size
	local middle = bar.AbsolutePosition.X + bar.AbsoluteSize.X / 2
	local position = UDim2.new(0.5, 0, 1, -(SlotSize() * barScale.Scale + 22))
	if area.X > 0 and not (BarUsual() and size == 1 and own.q == 0 and own.r == 0 and HudLayout.Size("Toolbar") == 1) then
		scale = math.min(scale, (area.X - 16) / wide, (area.Y - 16) / bagTall)
		local half, tall = wide * scale / 2, bagTall * scale
		local x, foot = at.X + area.X / 2, at.Y + area.Y - 16
		if HudLayout.On("Toolbar") and not Down() then
			local top, bottom = bar.AbsolutePosition.Y, bar.AbsolutePosition.Y + bar.AbsoluteSize.Y
			x = middle
			foot = if top + bottom > 2 * at.Y + area.Y then top - 12 else bottom + 12 + tall
		end
		x = math.max(math.min(x, at.X + area.X - 8 - half), at.X + 8 + half)
		foot = math.max(math.min(foot, at.Y + area.Y - 8), at.Y + 8 + tall)

		local block = if Down() then bar else bagButton
		local from, to = block.AbsolutePosition, block.AbsolutePosition + block.AbsoluteSize
		if HudLayout.On("Toolbar") and x - half < to.X and x + half > from.X and foot - tall < to.Y and foot > from.Y then
			local left, right = from.X - at.X - 16, at.X + area.X - to.X - 16
			scale = math.min(scale, math.max(left, right) / wide)
			x = if left > right then from.X - 8 - wide * scale / 2 else to.X + 8 + wide * scale / 2
		end
		position = UDim2.fromOffset(x - gui.AbsolutePosition.X, foot - gui.AbsolutePosition.Y)
	elseif Touch() then
		local half = wide * scale / 2
		position = UDim2.new(0, math.max(math.min(middle, view.X - half), half), 1, position.Y.Offset)
	end
	HudLayout.Put("Bag", inventory, Vector2.new(0.5, 1), position, scale / size)
end

function Redraw()
	for _, drawn in boxes do drawn.Used = false end
	local size = SlotSize()

	local shownSlots = Shown()
	local last = 0
	for i = 1, shownSlots do if slots[i] then last = i end end
	if inventory.Visible or HudLayout.Sample("Toolbar") then last = shownSlots end
	local keys = HudLayout.Get("Toolbar").h == 1
	for i = 1, last do
		Box(slots[i], if not keys then nil elseif i == 10 then "0" else tostring(i), { "slot", i }, size, bar, i)
	end

	local waiting = 0
	local counted: { [string]: boolean } = {}
	for i = 1, SLOTS do
		local key = slots[i] and StackKey(slots[i])
		if key then counted[key] = true end
	end
	for _, tool in extra do
		local key = StackKey(tool)
		if not (key and counted[key]) then
			waiting += 1
			if key then counted[key] = true end
		end
	end
	for i = shownSlots + 1, SLOTS do if slots[i] then waiting += 1 end end
	bagButton.Visible = waiting > 0 or inventory.Visible or Touch()

	bagButton.Text = if inventory.Visible then "Close" elseif waiting > 0 then "+" .. waiting else "Bag"
	local short = math.floor(size * 0.7)
	bagButton.Size = if Down() then UDim2.fromOffset(size, short) else UDim2.fromOffset(short, size)
	if inventory.Visible then
		About(character and character:FindFirstChildOfClass("Tool"))

		local query = string.lower(search.Text)
		local carried = { All = true }
		for _, list in { slots, extra } do
			for _, tool in list do carried[KindOf(tool)] = true end
		end
		if not carried[kind] then kind = "All" end
		for name, button in kindButtons do
			button.Visible = carried[name] == true
			button.TextColor3 = if name == kind then WHITE else GREY
			button.BackgroundTransparency = HudLayout.Clear("Bag", if name == kind then HELD_TRANSPARENCY else SLOT_STYLE.Transparency)
		end
		local narrowed = query ~= "" or kind ~= "All"
		local function Matches(tool: Tool): boolean
			return (kind == "All" or KindOf(tool) == kind) and (query == "" or string.find(string.lower(tool.Name), query, 1, true) ~= nil)
		end
		local shown = 0
		local list, sample = HudLayout.Get("Bag").k == LIST, HudLayout.Sample("Bag")
		local cols, tall = if list then 2 else Cols(), if list then LIST_ROW else CELL
		grid.UIGridLayout.FillDirectionMaxCells = cols
		grid.UIGridLayout.CellSize = UDim2.fromOffset(if list then math.floor((GridWidth() - GAP) / 2) else CELL, tall)
		inventory.Size = UDim2.fromOffset(GridWidth() + 2 * PAD, 0)
		local searchWide = math.min(164, GridWidth() - (if valuesButton.Visible then 214 else 136))
		search.Size = UDim2.new(0, searchWide, 1, 0)
		valuesButton.Position = UDim2.new(1, -searchWide - 54, 0, 0)
		hint.Visible = not Touch()
		for i = 1, SLOTS do
			local tool = slots[i]

			if tool and (i > shownSlots or narrowed) and Matches(tool) then
				shown += 1
				Box(tool, nil, { "slot", i }, CELL, grid, shown)
			end
		end
		local drawn: { [string]: boolean } = {}
		for i = 1, SLOTS do
			local key = slots[i] and StackKey(slots[i])
			if key then drawn[key] = true end
		end
		for i, tool in extra do
			local key = StackKey(tool)
			local repeat_ = key ~= nil and drawn[key]
			if key then drawn[key] = true end
			if not repeat_ and Matches(tool) then
				shown += 1
				Box(tool, nil, { "extra", i }, CELL, grid, shown)
			end
		end
		local rows = math.clamp(math.ceil(shown / cols), 1, MostRows())
		if sample then
			rows = MostRows()
			for i = shown + 1, rows * cols do Box(nil, nil, { "blank", i }, CELL, grid, i) end
			shown = math.max(shown, 1)
		elseif narrowed then rows = math.min(math.max(rows, fullRows), MostRows()) else fullRows = rows end
		grid.Size = UDim2.fromOffset(GridWidth() + 10, rows * tall + (rows - 1) * GAP + 4 - (if narrowed and shown == 0 then 28 else 0))
		grid.Visible = shown > 0 or narrowed
		empty.Text = if query ~= "" then "Nothing called that." else "Nothing else on you."
		empty.Visible = shown == 0
		bagTall = 2 * PAD + 30 + 32 + 40 + 3 * 8 + grid.Size.Y.Offset + (if shown == 0 then 28 else 0)
		PlaceBag()
	end
	for id, drawn in boxes do
		if not drawn.Used then
			drawn.Box:Destroy()
			boxes[id] = nil
		end
	end
end



local function Snapshot(): string
	local parts = { tostring(Held()), tostring(BikePoses.Vehicle(character)), tostring(Shown()) }
	for i = 1, SLOTS do
		local tool = slots[i]
		if tool then
			table.insert(parts, ("%d:%s:%d:%s"):format(i, tool.Name, (StackTotal(tool)), tostring(tool:GetAttribute("BarrelHealth"))))
		end
	end
	return table.concat(parts, "|")
end
local function ValuesChanged()
	valuesButton.Visible = (player:GetAttribute("StaffLevel") or 0) >= AdminRanks.STAFF
	valuesButton.TextColor3 = if ShowValues() then GREEN else GREY
	if inventory.Visible then Redraw() end
end
player:GetAttributeChangedSignal("StaffLevel"):Connect(ValuesChanged)
PlayerSettings.Changed:Connect(ValuesChanged)
ValuesChanged()

local lastSnapshot = ""
task.spawn(function()
	while true do
		task.wait(0.2)
		local now = Snapshot()
		if now ~= lastSnapshot then
			lastSnapshot = now
			Redraw()
		end
	end
end)



local NUMBER_ROOM = 72
local HINTS_GAP, HINTS_FOLDED = 16, 66
local function Edges(): (number, number)
	local view = gui.AbsoluteSize.X
	local edge = TvSize.Edge()
	local left, right = 16 + edge, view - 16 - edge
	local miniGui = player.PlayerGui:FindFirstChild("Minimap")
	local map = miniGui and miniGui:FindFirstChild("Minimap", true)
	if map and map:IsA("GuiObject") and map.AbsoluteSize.X > 0 and HudLayout.On("Map") and not HudLayout.Moved("Map") then
		left = map.AbsolutePosition.X + map.AbsoluteSize.X + NUMBER_ROOM * TvSize.Hud()
	end
	if HudLayout.On("Keys") and not HudLayout.Moved("Keys") then
		local fold, wide = HudLayout.Get("Keys").f, FoldLayout.KEYS.X
		if fold == 1 then wide = HINTS_FOLDED
		elseif fold == 2 then
			local _, area = HudLayout.Area()
			wide *= FoldLayout.Keys(area, HudLayout.Size("Keys"))
		end
		right -= wide * HudLayout.Size("Keys") + HINTS_GAP
	end
	return left, right
end


local function PlaceSpeed()
	local speedGui = player.PlayerGui:FindFirstChild("SpeedometerGui")
	local speed = speedGui and speedGui:FindFirstChild("Speedometer")
	local number = speed and speed:FindFirstChild("SpeedFrame")
	if not number then return end
	local at, area = HudLayout.Area()
	local bottom = if BarUsual() then bar.AbsolutePosition.Y else at.Y + area.Y
	if (if BarUsual() then bar.AbsoluteSize.X else area.X) == 0 then return end
	speed.Visible = not inventory.Visible and not player:GetAttribute("WindowOpen")

	local dx = gui.AbsolutePosition.X + gui.AbsoluteSize.X / 2 - (number.AbsolutePosition.X + number.AbsoluteSize.X / 2)
	local dy = bottom - 14 - (number.AbsolutePosition.Y + number.AbsoluteSize.Y)
	if math.abs(dx) > 1 or math.abs(dy) > 1 then speed.Position += UDim2.fromOffset(math.round(dx), math.round(dy)) end
end
player.PlayerGui.ChildAdded:Connect(function(child)
	if child.Name ~= "SpeedometerGui" then return end
	RunService.Heartbeat:Wait()
	PlaceSpeed()
end)
player:GetAttributeChangedSignal("WindowOpen"):Connect(PlaceSpeed)
local sampling = false
inventory:GetPropertyChangedSignal("Visible"):Connect(function()
	task.defer(Redraw)
	PlaceSpeed()
	player:SetAttribute("InventoryOpen", (inventory.Visible and not sampling) or nil)
end)

local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	local size = HudLayout.Size("Toolbar")
	local anchor, position, base = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -10), 1
	if Touch() then

		local left, right = PHONE_LEFT, PHONE_RIGHT
		if HudLayout.Mirrored() then left, right = right, left end
		local x = left
		if not Down() then
			local width = bar.AbsoluteSize.X / barScale.Scale * size
			x = math.clamp(view.X / 2 - width / 2, left, math.max(left, view.X - right - width))
			if size ~= 1 or HudLayout.Get("Toolbar").n > 0 then x = math.max(math.min(x, view.X - 8 - width), 8) end
		end
		anchor, position = Vector2.new(0, 1), UDim2.new(0, x, 1, -8)
	else
		local full = Shown() * (SlotSize() + GAP) + math.floor(SlotSize() * 0.7)
		local room
		if Down() then
			local _, area = HudLayout.Area()
			anchor, position, room = Vector2.new(1, 0.5), UDim2.new(1, -16, 0.5, 0), area.Y - 32
		else
			local left, right = Edges()
			local middle = gui.AbsoluteSize.X / 2
			room = math.max(math.min(middle - left, right - middle) * 2, 200)
		end
		if TvSize.On() then full *= size end
		base = math.clamp(room / full, 0.8, 1)
	end
	HudLayout.Put("Toolbar", bar, anchor, position, base)
	bar.Visible = HudLayout.On("Toolbar")
	PlaceBag()
end
task.spawn(function()
	while true do
		task.wait(0.25)
		Fit()
		PlaceSpeed()
	end
end)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() Fit() Redraw() end)
HudLayout.Watch("Toolbar", function()
	DressBar()
	Redraw()
	Fit()
end)
HudLayout.Watch("Bag", function()
	DressBag()
	if HudLayout.Sample("Bag") then
		if not inventory.Visible then
			sampling = true
			inventory.Visible = true
		end
	elseif sampling then
		inventory.Visible = false
		sampling = false
	end
	Redraw()
	Fit()
end)
MenuLook.Changed:Connect(function()
	if not (HudLayout.Get("Toolbar").c or HudLayout.Get("Bag").c) then return end
	DressBar()
	DressBag()
	Redraw()
end)

local function ShowBar()


	local covered = player:GetAttribute("HudCovered") == true and (not player:GetAttribute("InventoryOpen") or player:GetAttribute("WindowOpen") == true)
	gui.Enabled = player:GetAttribute("ToolbarHidden") ~= true and player:GetAttribute("BarCovered") ~= true and not covered
		and player:GetAttribute("ListOverBar") ~= true and player:GetAttribute("ScopeUp") ~= true
end
player:GetAttributeChangedSignal("ScopeUp"):Connect(ShowBar)
player:GetAttributeChangedSignal("ToolbarHidden"):Connect(ShowBar)
player:GetAttributeChangedSignal("BarCovered"):Connect(ShowBar)
player:GetAttributeChangedSignal("HudCovered"):Connect(ShowBar)
player:GetAttributeChangedSignal("InventoryOpen"):Connect(ShowBar)
player:GetAttributeChangedSignal("WindowOpen"):Connect(ShowBar)
player:GetAttributeChangedSignal("ListOverBar"):Connect(ShowBar)
inventory:SetAttribute("Window", false)
inventory:SetAttribute("OpensLike", "Bag")
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(inventory, "Visible")
ShowBar()



local function AmmoMenuOpen(): boolean
	local menu = player.PlayerGui:FindFirstChild("AmmoMenu")
	return menu ~= nil and menu.Enabled
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() or not gui.Enabled or HudLayout.Editing() then return end
	local n = KEYS[input.KeyCode]
	if n and player:GetAttribute("MenuList") then return end
	if n and not AmmoMenuOpen() then
		Toggle(slots[n])
	elseif input.KeyCode == Enum.KeyCode.Backquote then
		inventory.Visible = not inventory.Visible
		Redraw()
	end
end)



local PAD_HOLD = 0.35
local padDown: { [Enum.KeyCode]: number } = {}

local function Step(by: number)
	local stops = { 0 }
	local at = 1
	local held = Held()
	for i = 1, Shown() do
		if slots[i] and slots[i].Name ~= "Phone" and May(slots[i]) then
			table.insert(stops, i)
			if slots[i] == held then at = #stops end
		end
	end
	local to = stops[(at - 1 + by) % #stops + 1]
	if to == 0 then
		if held then Toggle(held) end
	elseif slots[to] ~= held then
		Toggle(slots[to])
	end
end

local function ShowInventory(on: boolean)
	inventory.Visible = on
	Redraw()
end

UserInputService.InputBegan:Connect(function(input, processed)
	local key = input.KeyCode
	if processed or key ~= Enum.KeyCode.ButtonL1 and key ~= Enum.KeyCode.ButtonR1 then return end
	if not gui.Enabled or HudLayout.Editing() then return end
	if inventory.Visible then ShowInventory(false) return end
	if player:GetAttribute("PadMenu") or AmmoMenuOpen() then return end
	if key == Enum.KeyCode.ButtonR1 and player:GetAttribute("PadDrive") and character and character:FindFirstChildOfClass("Tool") then return end
	local began = os.clock()
	padDown[key] = began
	task.delay(PAD_HOLD, function()
		if padDown[key] ~= began then return end
		padDown[key] = nil
		if gui.Enabled and not player:GetAttribute("PadMenu") then ShowInventory(true) end
	end)
end)
UserInputService.InputEnded:Connect(function(input)
	if not padDown[input.KeyCode] then return end
	padDown[input.KeyCode] = nil
	if gui.Enabled then Step(if input.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1) end
end)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(inventory, "Visible", function() ShowInventory(false) end)
UIStyle.CloseButton(header, function() ShowInventory(false) end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 6, 0.5, 0) })
require(ReplicatedStorage:WaitForChild("HudActions")).Register("Inventory", 15, function() ShowInventory(not inventory.Visible) end)



local function OnCharacter(model: Model)
	character = model
	Watch(model)
	Tidy()
end
local function OnBackpack(pack: Instance)
	if not pack:IsA("Backpack") then return end
	backpack = pack

	table.clear(slots)
	table.clear(extra)
	restoring = true
	Watch(pack)
	Restore()
	Tidy()
	task.delay(HANDED_BACK, function()
		if backpack == pack then restoring = false end
	end)
end




local function LoadSaved()
	local json = player:GetAttribute("ToolOrder")
	if type(json) ~= "string" then return end
	local ok, saved = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(saved) ~= "table" then return end
	layout = if #saved > 0 then saved else { "Phone", "Fists" }
end
LoadSaved()
player:GetAttributeChangedSignal("ToolOrder"):Connect(LoadSaved)
local saveRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("SaveToolOrder")
task.spawn(function()
	local seen, since, sent = "", os.clock(), table.concat(layout, "|")
	while true do
		task.wait(0.25)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local bare = not next(slots) and #extra == 0
		if restoring or bare or not player:GetAttribute("ToolsLoaded") or not humanoid or humanoid.Health <= 0 then
			seen = ""
			continue
		end
		local now = Layout()
		local text = table.concat(now, "|")
		if text ~= seen then
			seen, since = text, os.clock()
		elseif text ~= sent and os.clock() - since > SETTLED then
			layout, sent = now, text
			saveRE:FireServer(now)
		end
	end
end)
player:GetAttributeChangedSignal("ToolsLoaded"):Connect(function()
	local pack = backpack
	restoring = true
	Restore()
	Tidy()
	task.delay(HANDED_BACK, function() if backpack == pack then restoring = false end end)
end)



local function ShowOnBar(tool: Tool)
	if not Carried(tool) then return end
	Place(tool)
	local head = StackHead(tool) or tool
	local last = Shown()
	local at = SlotOf(head)
	if at and at <= last then return end
	local into = last
	for i = 1, last do
		if not slots[i] then into = i break end
	end
	if into == last and slots[last] == Held() and last > 1 then into = last - 1 end
	Swap(if at then { "slot", at } else { "extra", table.find(extra, head) }, { "slot", into })
end
ReplicatedStorage.RemoteEvents:WaitForChild("GunStorePurchase").OnClientEvent:Connect(function(tool)
	if typeof(tool) == "Instance" and tool:IsA("Tool") then ShowOnBar(tool) end
end)

player.ChildAdded:Connect(OnBackpack)
local existing = player:FindFirstChildOfClass("Backpack")
if existing then OnBackpack(existing) end
player.CharacterAdded:Connect(OnCharacter)
if player.Character then OnCharacter(player.Character) end
search:GetPropertyChangedSignal("Text"):Connect(function()
	if string.find(search.Text, "`", 1, true) then
		search.Text = string.gsub(search.Text, "`", "")
		search:ReleaseFocus()
		ShowInventory(false)
	elseif inventory.Visible then
		Redraw()
	end
end)
RunService.Heartbeat:Wait()
Redraw()
