



local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local Fresh = require(ReplicatedStorage:WaitForChild("Fresh"))
local SearchBox = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("SearchBox"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Products = require(ReplicatedStorage:WaitForChild("DeveloperProductIDs")).MultiUse
local Make = UIStyle.Make
local UpdateStorageGUIRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("GUIUpdates"):WaitForChild("UpdateStorageGUI")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FULL = Vector2.new(640, 460)
local SEND_GAP = 0.45
local CLOSE_DISTANCE = 5
local MUTED = Color3.fromRGB(160, 160, 166)
local FIELD = Color3.fromRGB(40, 40, 45)


local function DropOld(object: Instance)
	if object.Name == "StorageGUI" and object:IsA("ScreenGui") then task.defer(object.Destroy, object) end
end
for _, object in playerGui:GetDescendants() do DropOld(object) end
playerGui.DescendantAdded:Connect(DropOld)

local gui = Make("ScreenGui", { Name = "SafeMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, Parent = playerGui })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled")
local panel = UIStyle.Window("Safe", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = gui })

local function Column(name: string, x: number, action: string)
	local side = Make("Frame", { Name = name, BackgroundTransparency = 1, Position = UDim2.new(x, if x == 0 then 16 else 6, 0, 53), Size = UDim2.new(0.5, -22, 1, -117), Parent = panel })
	local title = UIStyle.Label("", 14, { Name = "Title", Size = UDim2.new(1, 0, 0, 20), TextColor3 = MUTED, Parent = side })
	local list = Make("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 1, -74),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = side,
	}, { Make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local empty = UIStyle.Label("", 14, { Name = "Empty", Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 0, 20), TextColor3 = MUTED, Parent = side })
	local all = UIStyle.TextButton(action, { Name = "All", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 44), Parent = side })
	return { Title = title, List = list, Empty = empty, All = all }
end
local carried = Column("Carried", 0, "Put it all in")
local stored = Column("Stored", 0.5, "Take it all out")
carried.Title.Text = "You're carrying"


local Refresh
local search = SearchBox.New({ Parent = panel, Right = UDim2.new(1, -58, 0, 26), Width = 220, Lists = { carried.List, stored.List }, Changed = function() Refresh() end })
local function Wanted(name: string, ammo: boolean?): boolean
	return not search.On() or search.Has(name, if ammo then "Ammo" else "")
end


local strip = Make("Frame", { Name = "Strip", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -10), Size = UDim2.new(1, -32, 0, 44), Parent = panel })
UIStyle.Label("Rounds to move", 14, { Size = UDim2.new(0, 112, 1, 0), Parent = strip })
local amountBox = Make("TextBox", {
	Name = "Amount", Position = UDim2.fromOffset(116, 4), Size = UDim2.fromOffset(76, 36), BackgroundColor3 = FIELD, TextColor3 = Color3.new(1, 1, 1), PlaceholderText = "All",
	Text = "", TextSize = 16, FontFace = UIStyle.Current().Font, ClearTextOnFocus = false, Parent = strip,
}, { Make("UICorner", { CornerRadius = UDim.new(0, 4) }) })
if not Hell.On() then
	for i, slots in { 18, 12, 6 } do
		local button = UIStyle.TextButton("+" .. slots, { Name = "Slots" .. slots, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(i - 1) * 60, 0, 0), Size = UDim2.new(0, 56, 1, 0), Parent = strip }, true)
		button.Activated:Connect(function() Fresh.BuyProduct(player, Products["Plus" .. slots .. "StorageSlots"]) end)
	end
	UIStyle.Label("More slots", 14, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -184, 0, 0), Size = UDim2.new(0, 80, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = strip })
end

amountBox:GetPropertyChangedSignal("Text"):Connect(function()
	local digits = amountBox.Text:gsub("%D", ""):sub(1, 5)
	if digits ~= amountBox.Text then amountBox.Text = digits end
end)
local function Amount(available: number): number
	local n = tonumber(amountBox.Text)
	return if n and n > 0 then math.min(n, available) else available
end

local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	panel.Size = UDim2.fromOffset(math.min(FULL.X, view.X - 24), math.min(FULL.Y, view.Y - 24))
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)



type Move = { Action: string, Name: string, Rounds: number? }
local queue: { Move } = {}
local sending = false
local maxSlots, storedNames, ammo = 0, {}, { Ammo = {}, Total = 0, Cap = 0 }

local function Send()
	if sending then return end
	sending = true
	while queue[1] and gui.Enabled do
		local action = queue[1].Action
		if action == "ToStorage" or action == "ToInventory" then

			local names = {}
			for i = #queue, 1, -1 do
				if #names < 50 and queue[i].Action == action then table.insert(names, table.remove(queue, i).Name) end
			end
			UpdateStorageGUIRE:FireServer(action, names)
		else
			local move = table.remove(queue, 1) :: Move
			UpdateStorageGUIRE:FireServer(action, move.Name, move.Rounds)
		end
		task.wait(SEND_GAP)
	end
	table.clear(queue)
	sending = false
end
local function Queue(action: string, name: string, rounds: number?)
	table.insert(queue, { Action = action, Name = name, Rounds = rounds })
	task.spawn(Send)
end



local ALWAYS = { Fists = true, Phone = true, ["Car Key"] = true }
local function CarriedTools(): { Tool }
	local tools = {}
	for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } :: { Instance } do
		for _, item in container:GetChildren() do
			if item:IsA("Tool") and not ALWAYS[item.Name] then table.insert(tools, item) end
		end
	end
	table.sort(tools, function(a, b) return a.Name < b.Name end)
	return tools
end



type Entry = { Frame: TextButton, Detail: TextLabel, Click: () -> (), Used: boolean }
local rows: { [ScrollingFrame]: { [string]: Entry } } = { [carried.List] = {}, [stored.List] = {} }
local function Row(list: ScrollingFrame, name: string, order: number, text: string, detail: string, click: () -> ())
	local key, copy = name, 1
	while rows[list][key] and rows[list][key].Used do
		copy += 1
		key = name .. " " .. copy
	end
	local entry = rows[list][key]
	if not entry then
		local frame = UIStyle.Row("TextButton", { Name = key, Size = UDim2.new(1, -8, 0, 44), Parent = list })
		UIStyle.Label(text, 15, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -80, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
		local label = UIStyle.Label("", 14, { Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 60, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = MUTED, Parent = frame })
		entry = { Frame = frame, Detail = label, Click = click, Used = true }
		rows[list][key] = entry
		frame.Activated:Connect(function() entry.Click() end)
	end
	entry.Used, entry.Click = true, click
	entry.Frame.LayoutOrder, entry.Frame.Visible, entry.Detail.Text = order, true, detail
	return entry.Frame
end

local function Rounds(tool: Tool): (string?, number)
	local kind, rounds = tool:GetAttribute("AmmoType"), tool:FindFirstChild("Rounds")
	if type(kind) == "string" and rounds then return kind, (rounds :: IntValue).Value end
	return nil, 0
end

function Refresh()
	for _, list in rows do
		for _, entry in list do entry.Used = false end
	end

	local waiting = {}
	for _, move in queue do
		local key = move.Action .. move.Name
		waiting[key] = (waiting[key] or 0) + 1
	end
	local function Waiting(key: string): boolean
		if (waiting[key] or 0) == 0 then return false end
		waiting[key] -= 1
		return true
	end
	local count = 0
	for _, tool in CarriedTools() do
		local kind, rounds = Rounds(tool)
		if not Wanted(tool.Name, kind ~= nil) then continue end
		if not kind and Waiting("ToStorage" .. tool.Name) then continue end
		count += 1
		local row
		row = Row(carried.List, tool.Name, count, tool.Name, if kind then tostring(rounds) else "", function()
			if kind then
				Queue("AmmoToStorage", kind, Amount(rounds))
			else
				row.Visible = false
				Queue("ToStorage", tool.Name)
			end
		end)
	end
	carried.Empty.Visible = count == 0
	count = 0
	for _, entry in ammo.Ammo do
		if not Wanted(entry.Name, true) then continue end
		count += 1
		Row(stored.List, "Ammo " .. entry.Kind, count, entry.Name, tostring(entry.Rounds), function() Queue("AmmoToInventory", entry.Kind, Amount(entry.Rounds)) end)
	end
	for _, name in storedNames do
		if not Wanted(name) or Waiting("ToInventory" .. name) then continue end
		count += 1
		local row
		row = Row(stored.List, name, count, name, "", function()
			row.Visible = false
			Queue("ToInventory", name)
		end)
	end
	stored.Empty.Visible = count == 0
	carried.Empty.Text, stored.Empty.Text = if search.On() then "Nothing found" else "Nothing", if search.On() then "Nothing found" else "Empty"
	for _, list in rows do
		for key, entry in list do
			if not entry.Used then
				entry.Frame:Destroy()
				list[key] = nil
			end
		end
	end
	stored.Title.Text = ("Safe: %d/%d slots, %d/%d rounds"):format(#storedNames, maxSlots, ammo.Total, ammo.Cap)
end

carried.All.Activated:Connect(function()
	for _, tool in CarriedTools() do
		if Wanted(tool.Name, Rounds(tool) ~= nil) then Queue("ToStorage", tool.Name) end
	end
end)
stored.All.Activated:Connect(function()
	for _, name in storedNames do
		if Wanted(name) then Queue("ToInventory", name) end
	end
	for _, entry in ammo.Ammo do
		if Wanted(entry.Name, true) then Queue("AmmoToInventory", entry.Kind, entry.Rounds) end
	end
end)



local openedAt: Vector3? = nil
local function Root(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function Close()
	gui.Enabled = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

UpdateStorageGUIRE.OnClientEvent:Connect(function(action, p2, names, ammoInfo)
	if action == "UpdateGUI" then
		maxSlots, storedNames, ammo = p2, names, ammoInfo
		Refresh()
	elseif action == "ExtraStoragePurchased" then
		maxSlots = p2
		Refresh()
	elseif action == "EnableGUI" then
		local root = Root()
		if not p2 or not root then Close() return end
		openedAt = root.Position
		amountBox.Text = ""
		gui.Enabled = true
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = carried.All end
	end
end)
UIStyle.CloseButton(panel, Close)
UserInputService.InputBegan:Connect(function(input)
	if gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonB and not UserInputService:GetFocusedTextBox() then Close() end
end)


while true do
	task.wait(0.3)
	if gui.Enabled then
		local root = Root()
		if not root or (openedAt and (root.Position - openedAt).Magnitude > CLOSE_DISTANCE) then Close() end
	end
end
