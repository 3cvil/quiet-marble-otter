



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local MapWorld = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapWorld"))
local MapMarkers = require(ReplicatedStorage.Client:WaitForChild("MapMarkers"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local HudFold = require(ReplicatedStorage.Client:WaitForChild("HudFold"))
local RaceMenu = require(ReplicatedStorage.Client:WaitForChild("RaceMenu"))
local PromptWants = require(ReplicatedStorage.Client:WaitForChild("PromptWants"))
local UISound = require(ReplicatedStorage.Client:WaitForChild("UISound"))
local TvSize = require(ReplicatedStorage.Client:WaitForChild("TvSize"))
local LocalPlayer = Players.LocalPlayer
local KeyfobRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Keyfob")
local DoorActions = script.Parent:WaitForChild("CarKeys"):WaitForChild("DoorActions")
local SetWaypoint = script.Parent:WaitForChild("MapClient"):WaitForChild("SetWaypoint", math.huge)
local Markers = ReplicatedStorage:WaitForChild("MapData"):WaitForChild("Markers")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local HEAD, PAD = 40, 6
local rowH = 36

local gui = Instance.new("ScreenGui")
gui.Name = "InteractionMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.Enabled = false
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Position = UDim2.fromOffset(9, 4)
frame.Size = UDim2.fromOffset(300, 0)
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.BorderSizePixel = 0
UIStyle.Dress(frame, THEME.HudBox or THEME.Panel)
frame.Parent = gui
frame:SetAttribute("Window", false)
local MenuLook = require(ReplicatedStorage.Client:WaitForChild("MenuLook"))
MenuLook.Watch(frame)
TvSize.Grow(frame)
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = frame
local pad = Instance.new("UIPadding")
pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, PAD), UDim.new(0, PAD), UDim.new(0, PAD), UDim.new(0, PAD)
pad.Parent = frame

local title = UIStyle.Label("", 17, { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, HEAD), Parent = frame })
UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = title })
local onTouch = false
local leave = UIStyle.TextButton("X", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(62, 44), Selectable = false, Parent = title }, true)
UIStyle.Dress(leave, THEME.HudBox or THEME.Small)
UIStyle.Outline(leave)
local ScrollBars = require(ReplicatedStorage.Client:WaitForChild("ScrollBars"))

local list = Instance.new("ScrollingFrame")
list.Name = "Rows"
list.LayoutOrder = 1
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.CanvasSize = UDim2.new()
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 4
list.Parent = frame
local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list
local movedAt = 0

local stack = {}
local rows = {}

local function MyPosition(): Vector3?
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

local function Nearest(kind: string): (Vector2?, string?)
	local here = MyPosition()
	if not here then return nil, nil end
	local best, bestName, bestDistance = nil, nil, math.huge
	for _, marker in Markers:GetChildren() do
		if marker:GetAttribute("Kind") == kind then
			local pos = MapMarkers.Door(marker)
			local distance = (pos - Vector2.new(here.X, here.Z)).Magnitude
			if distance < bestDistance then best, bestName, bestDistance = pos, marker:GetAttribute("Label"), distance end
		end
	end
	return best, bestName
end

local Draw
local closedAt = 0

local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local EDGE, TOP = 9, 4
local function ChatRight(): number?
	if not StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) then return nil end
	local ok, active = pcall(StarterGui.GetCore, StarterGui, "ChatActive")
	if not ok or not active then return nil end
	local right = 0
	for _, part in { TextChatService:FindFirstChildOfClass("ChatWindowConfiguration"), TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration") } do
		if part.Enabled then right = math.max(right, part.AbsolutePosition.X + part.AbsoluteSize.X) end
	end
	return if right > 0 then right else nil
end
local function Place(): number
	local times = TvSize.Inside(frame)
	if UIStyle.Touch() then
		frame.Position = UDim2.fromOffset(math.floor((gui.AbsoluteSize.X - frame.Size.X.Offset) / 2), TOP)
		return gui.AbsoluteSize.Y - 2 * TOP
	end
	local first = EDGE + TvSize.Edge()
	local x, width = math.max((ChatRight() or 0) + EDGE, first), frame.Size.X.Offset * times
	local bottom = gui.AbsoluteSize.Y - (if TvSize.On() then 160 else 70)
	local playerGui = LocalPlayer.PlayerGui
	local mapGui, gunGui = playerGui:FindFirstChild("Minimap"), playerGui:FindFirstChild("GunHud")
	local map, ammo = mapGui and mapGui:FindFirstChild("Minimap", true), gunGui and gunGui:FindFirstChild("AmmoCard", true)
	if map and map.Visible and map.AbsolutePosition.Y < gui.AbsoluteSize.Y / 3 and map.AbsolutePosition.X < x + width
		and map.AbsolutePosition.X + map.AbsoluteSize.X / 2 < gui.AbsoluteSize.X / 2 then
		x = math.max(x, map.AbsolutePosition.X + map.AbsoluteSize.X + EDGE)
	end
	x = math.max(first, math.min(x, gui.AbsoluteSize.X - width - EDGE))
	for _, part in { map or false, ammo or false } do
		if part and part.Visible and part.AbsolutePosition.Y > gui.AbsoluteSize.Y / 3
			and part.AbsolutePosition.X < x + width and part.AbsolutePosition.X + part.AbsoluteSize.X > x then
			bottom = math.min(bottom, part.AbsolutePosition.Y - 6)
		end
	end
	frame.Position = UDim2.fromOffset(x, TOP)
	return (bottom - TOP) / times
end

local function Close()
	UISound.Play("Back")
	closedAt = os.clock()
	gui.Enabled = false
	LocalPlayer:SetAttribute("ActionsOpen", nil)
	if onTouch then LocalPlayer:SetAttribute("ListOverBar", nil) end
	ScrollBars(gui, false)
	table.clear(stack)
	ContextActionService:UnbindAction("InteractionMenuKeys")
end
local function Open(menu)
	menu.Index = 1
	table.insert(stack, menu)
	Draw(true)
end
local function Back()
	table.remove(stack)
	UISound.Play("Back")
	if #stack == 0 then Close() else Draw(true) end
end
leave.Activated:Connect(Back)

local function NearestMenu()
	local kinds = {}
	for _, marker in Markers:GetChildren() do kinds[marker:GetAttribute("Kind")] = true end
	local items = {}
	for kind in kinds do
		local info = MapWorld.Kinds[kind]
		table.insert(items, { Text = if info then info.Label else kind, Run = function()
			local pos, name = Nearest(kind)
			if pos then SetWaypoint:Fire(pos) end
			Close()
		end })
	end
	table.sort(items, function(a, b) return a.Text < b.Text end)
	return { Title = "Waypoints", Items = items }
end


local function PointsMenu(favouritesOnly: boolean)
	local ok, list = pcall(HttpService.JSONDecode, HttpService, LocalPlayer:GetAttribute("MapPins") or "[]")
	local items = {}
	for _, point in if ok and type(list) == "table" then list else {} do
		if type(point) == "table" and type(point.X) == "number" and (point.F or not favouritesOnly) then
			local label = (if type(point.I) == "string" and point.I ~= "" and not point.I:match("^%a%a") then point.I .. "  " else "") .. tostring(point.N or "Point")
			table.insert(items, { Text = label, Run = function()
				SetWaypoint:Fire(Vector2.new(point.X, point.Z))
				Close()
			end })
		end
	end
	if #items == 0 then
		table.insert(items, { Text = if favouritesOnly then "No favourites" else "No points", Run = Back })
	end
	return { Title = if favouritesOnly then "Favourites" else "My points", Items = items }
end

local function Races() return RaceMenu.Build({ Open = Open, Back = Back, Close = Close, Redraw = function() Draw() end }) end


local function HudRows()
	local items = HudFold.Rows()
	for _, item in items do
		local run = item.Run
		item.Run = function() Close(); run() end
	end
	return { Title = "HUD", Items = items }
end

local function MainMenu()
	local items = {
		{ Text = "Races", Run = function() Open(Races()) end },
		{ Text = "Waypoints", Run = function() Open(NearestMenu()) end },
		{ Text = "Outfit", Run = function() Close(); HudActions.Run("Outfit") end },
		{ Text = "Favourites", Run = function() Open(PointsMenu(true)) end },
		{ Text = "My points", Run = function() Open(PointsMenu(false)) end },
		{ Text = "Clear waypoint", Run = function() SetWaypoint:Fire(nil); Close() end },
	}
	if #HudFold.Rows() > 0 then table.insert(items, { Text = "HUD", Run = function() Open(HudRows()) end }) end
	for _, door in DoorActions:Invoke() do
		table.insert(items, { Text = door.Text, Run = function() KeyfobRE:FireServer(door.Action, door.On); Close() end })
	end

	table.insert(items, { Text = "Personal vehicle", Run = function() Close(); ReplicatedStorage.RemoteEvents.CarAnywhere:FireServer("List") end })
	if LocalPlayer.Character and LocalPlayer.Character:GetAttribute("HeavyArmour") == true then
		table.insert(items, { Text = "Take off armour", Run = function() Close(); ReplicatedStorage.RemoteEvents.TakeOffArmour:FireServer() end })
	end
	local wearing = LocalPlayer.Character and LocalPlayer.Character:GetAttribute("NightVision") == true
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if wearing or (backpack and backpack:FindFirstChild("Night Vision Goggles")) then
		table.insert(items, { Text = if wearing then "Goggles off" else "Goggles on", Run = function() Close(); ReplicatedStorage.RemoteEvents.NightVision:FireServer() end })
	end
	table.insert(items, { Text = "Close", Run = Close })
	return { Title = "Actions", Items = items }
end


local function PadWheelie(): boolean
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local rig = seat and seat.Name == "DriverSeat" and seat:FindFirstAncestor("Car Rig")
	return rig ~= nil and rig ~= false and rig.Parent:GetAttribute("Bike") ~= nil
		and UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadUp)
end


function Draw(follow: boolean?)
	local menu = stack[#stack]
	if not menu then return end
	title.Text = menu.Title
	leave.Text = if #stack > 1 then "Back" else "X"
	local touch = onTouch
	for _, row in rows do row:Destroy() end
	table.clear(rows)
	local room = math.max(4, math.floor((Place() - title.Size.Y.Offset - 2 * PAD) / rowH))
	local shown = math.min(#menu.Items, room)
	list.Size = UDim2.new(1, 0, 0, shown * rowH)
	list.CanvasSize = UDim2.fromOffset(0, #menu.Items * rowH)
	local high = rowH * TvSize.Inside(list)
	local top = math.floor(list.CanvasPosition.Y / high + 0.5)
	if follow then list.CanvasPosition = Vector2.new(0, math.clamp(top, menu.Index - shown, menu.Index - 1) * high) end
	for i, item in menu.Items do
		local selected = i == menu.Index and not touch
		local row = Instance.new("TextButton")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, rowH)
		row.BackgroundColor3 = WHITE
		row.BackgroundTransparency = if selected then 0 else 1
		row.BorderSizePixel = 0
		row.AutoButtonColor = false
		row.FontFace = THEME.Bold
		row.TextSize = 16
		row.TextTruncate = Enum.TextTruncate.AtEnd
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if selected then BLACK else WHITE
		row.Text = item.Text
		UIStyle.Make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = row })
		UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = row })
		if not selected then UIStyle.Outline(row) end
		row.Parent = list
		row.MouseEnter:Connect(function()
			if not touch and menu.Index ~= i and os.clock() - movedAt > 0.3 then menu.Index = i; Draw() end
		end)
		row.Activated:Connect(item.Run)
		table.insert(rows, row)
	end
end

local function Move(step: number)
	local menu = stack[#stack]
	menu.Index = (menu.Index - 1 + step) % #menu.Items + 1
	movedAt = os.clock()
	UISound.Play("Hover")
	Draw(true)
end

local function OnKey(_, state: Enum.UserInputState, input: InputObject)
	if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
	local key = input.KeyCode
	if key == PlayerSettings.Key("Interaction") then Close()
	elseif key == Enum.KeyCode.Up or key == Enum.KeyCode.Q or key == Enum.KeyCode.DPadUp then Move(-1)
	elseif key == Enum.KeyCode.Down or key == Enum.KeyCode.E or key == Enum.KeyCode.DPadDown then Move(1)
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.Right or key == Enum.KeyCode.ButtonA then
		local menu = stack[#stack]
		UISound.Play("Click")
		menu.Items[menu.Index].Run()
	elseif key == Enum.KeyCode.Left or key == Enum.KeyCode.Backspace or key == Enum.KeyCode.DPadLeft or key == Enum.KeyCode.ButtonB then Back()
	end
	return Enum.ContextActionResult.Sink
end

local function Alive(): boolean
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function Show(menu)
	if not Alive() then return end
	if not gui.Enabled then
		local touch = UIStyle.Touch()
		rowH = if touch then 46 else 36
		onTouch = touch
		leave.Size = UDim2.fromOffset(62, if touch then 44 else 34)
		title.Size = UDim2.new(1, 0, 0, if touch then 46 else HEAD)
		frame.Size = UDim2.fromOffset(if touch then 256 else 300, 0)
		frame:SetAttribute("Solid", touch or nil)
		MenuLook.Redraw(frame)
		if touch then LocalPlayer:SetAttribute("ListOverBar", true) end
		gui.Enabled = true
		UISound.Play("Open")
		ScrollBars(gui, true)
		LocalPlayer:SetAttribute("ActionsOpen", true)
		task.spawn(function()
			local chat = ChatRight()
			while gui.Enabled do
				task.wait(0.15)
				if gui.Enabled and ChatRight() ~= chat then
					chat = ChatRight()
					Draw()
				end
			end
		end)
	end
	Open(menu)

	ContextActionService:BindActionAtPriority("InteractionMenuKeys", OnKey, false, Enum.ContextActionPriority.High.Value + 10,
		Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Return, Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Backspace,
		Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, PlayerSettings.Key("Interaction"))
end

local function CloseOnDeath(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then humanoid.Died:Once(function() if gui.Enabled then Close() end end) end
end
LocalPlayer.CharacterAdded:Connect(CloseOnDeath)
if LocalPlayer.Character then task.spawn(CloseOnDeath, LocalPlayer.Character) end
HudActions.Register("Races", 7, function()
	if gui.Enabled then Close() else Show(Races()) end
end)
HudActions.Register("Waypoints", 1.5, function()
	if gui.Enabled then Close() else Show(NearestMenu()) end
end)
HudActions.Register("Actions", 13, function()
	if gui.Enabled then Close() else Show(MainMenu()) end
end)

require(script.Parent:WaitForChild("GameInputs")).Pressed("Interaction", function()
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad

	if LocalPlayer:GetAttribute("PromptsCovered") and (pad or not LocalPlayer:GetAttribute("MenuList")) then return end
	if LocalPlayer:GetAttribute("OfferUp") and pad then return end
	if pad and PromptWants(Enum.KeyCode.DPadUp) then return end
	if PadWheelie() then return end

	if gui.Enabled or os.clock() - closedAt < 0.2 then return end
	Show(MainMenu())
end)
