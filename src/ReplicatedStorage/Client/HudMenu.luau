



local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local MenuPrompts = require(script.Parent:WaitForChild("MenuPrompts"))
local MenuRows = require(ReplicatedStorage:WaitForChild("MenuRows"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))
local UISound = require(script.Parent:WaitForChild("UISound"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()
local BOX = THEME.HudBox or THEME.Small
local Make = UIStyle.Make

local player = Players.LocalPlayer
local WHITE, BLACK, RED = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB(240, 100, 95)
local WIDTH, PAD, EDGE = 304, 6, 8
local TOOLBAR = 90
local SCROLL_EDGE, SCROLL_SPEED = 26, 420
local TAP, TAP_MOVE = 0.3, 12
local MOVE = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local ACTION = "HudMenuKeys"

local NAV = { Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Return, Enum.KeyCode.Backspace, Enum.KeyCode.Delete,
	Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX }

local WALKING = { W = true, A = true, S = true, D = true, Space = true, Left = true, Right = true }

type Row = MenuRows.Row

type Stop = { Box: any, Y: number, Run: () -> (), Row: Row?, Texts: { TextLabel | TextButton }, Marks: { Frame }, Chip: any?, Off: { any } }

local HudMenu = {}

local frame: any = nil
local links: { RBXScriptConnection } = {}
local title: TextLabel, edit: TextButton, list: ScrollingFrame, plus: TextButton, hints: Frame
local plusMarks: { Frame } = {}
local page = "Menu"
local rows: { Row }, gone: { [string]: boolean } = {}, {}
local stops: { Stop } = {}
local rowStops = 0
local picked = 1
local byKey: { [string]: Row } = {}
local refused: { [string]: boolean } = {}
local lifted: Stop? = nil
local drag: { Stop: Stop, Touch: InputObject?, Y: number, Grab: number }? = nil
local listening: Row? = nil
local touch, head, rowH = false, 40, 40

local Draw: () -> ()



local function RowsShown(): { Row }
	local shown = {}
	for i = 1, rowStops do shown[i] = stops[i].Row :: Row end
	return shown
end
local function Store() PlayerSettings.Set("MenuRows", MenuRows.Write(rows, gone)) end

local function StoreOrder()
	local shown, at = RowsShown(), 0
	for i, row in rows do
		if table.find(shown, row) then
			at += 1
			rows[i] = shown[at]
		end
	end
	Store()
end

local function Labels()
	table.clear(byKey)
	if touch or page == "Add" then return end
	local shown = RowsShown()
	local keys = MenuRows.Keys(shown, refused)
	for i, row in shown do
		local chip = stops[i].Chip
		if keys[i] then byKey[keys[i]] = row end
		if chip then
			chip.Text = if listening == row then "Press" elseif keys[i] then PlayerSettings.KeyText(keys[i]) else ""
			chip.TextTransparency = if page == "Edit" or keys[i] then 0 else 1
			if page == "Edit" then chip.TextColor3 = WHITE end
		end
	end
end
local function Place(now: boolean?)
	for i = 1, rowStops do
		local stop = stops[i]
		stop.Y = (i - 1) * rowH
		if drag and stop == drag.Stop then continue end
		local goal = UDim2.fromOffset(if stop == lifted then 10 else 0, stop.Y)
		if now then stop.Box.Position = goal else TweenService:Create(stop.Box, MOVE, { Position = goal }):Play() end
	end
end

local function Paint(stop: Stop, on: boolean)
	stop.Box.BackgroundColor3 = if on then WHITE else stop.Off[1]
	stop.Box.BackgroundTransparency = if on then 0 else stop.Off[2]
	for _, text in stop.Texts do
		text.TextColor3 = if on then BLACK else WHITE
		local outline = text:FindFirstChild("TextOutline") :: UIStroke?
		if outline then outline.Enabled = not on end
	end
	for _, mark in stop.Marks do mark.BackgroundColor3 = if on then BLACK else WHITE end
end
local function Pick(index: number, follow: boolean?)
	picked = (index - 1) % #stops + 1
	for i, stop in stops do Paint(stop, i == picked) end
	local stop = stops[picked]
	if not follow or stop.Box.Parent ~= list then return end
	local times = TvSize.Inside(list)
	local top, height = list.CanvasPosition.Y / times, list.AbsoluteSize.Y / times
	list.CanvasPosition = Vector2.new(0, (if stop.Y < top then stop.Y else math.max(top, stop.Y + rowH - height)) * times)
end



local function MoveRow(stop: Stop, to: number)
	table.remove(stops, table.find(stops, stop) :: number)
	table.insert(stops, to, stop)
	Labels()
	Place()
end
local function Lift(stop: Stop?)
	if lifted and not stop then StoreOrder() end
	lifted = stop
	Place()
end

local function Grab(stop: Stop, input: InputObject)
	local finger = input.UserInputType == Enum.UserInputType.Touch
	if drag or listening or not (finger or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
	if lifted then Lift(nil) end
	list.ScrollingEnabled = false
	drag = { Stop = stop, Touch = if finger then input else nil, Y = input.Position.Y, Grab = input.Position.Y - stop.Box.AbsolutePosition.Y }
	stop.Box.ZIndex = 3
	Pick(table.find(stops, stop) :: number)
	DragCursor.Grab("HudMenu", true)
end
local function LetGo()
	local held = drag
	if not held then return end
	drag = nil
	list.ScrollingEnabled = true
	held.Stop.Box.ZIndex = 1
	if touch then Paint(held.Stop, false) end
	DragCursor.Grab("HudMenu", false)
	Place()
	StoreOrder()
end

local function Settle()
	LetGo()
	if lifted then Lift(nil) end
end
local function FollowDrag(dt: number)
	local held = drag
	if not held then return end
	local inside, height = held.Y - list.AbsolutePosition.Y, list.AbsoluteSize.Y
	local push = if inside < SCROLL_EDGE then -1 elseif inside > height - SCROLL_EDGE then 1 else 0
	if push ~= 0 then
		local most = math.max(0, rowStops * rowH * TvSize.Inside(list) - height)
		list.CanvasPosition = Vector2.new(0, math.clamp(list.CanvasPosition.Y + push * SCROLL_SPEED * dt, 0, most))
	end
	local y = math.clamp((inside - held.Grab + list.CanvasPosition.Y) / TvSize.Inside(list), 0, (rowStops - 1) * rowH)
	held.Stop.Box.Position = UDim2.fromOffset(0, y)
	local to = math.round(y / rowH) + 1
	if stops[to] ~= held.Stop then
		MoveRow(held.Stop, to)
		picked = to
	end
end




local function Close(key: Enum.KeyCode?)
	if not frame then return end
	if listening then
		listening = nil
		player:SetAttribute("BindingKey", nil)
	end
	Settle()
	ContextActionService:UnbindAction(ACTION)
	for _, link in links do link:Disconnect() end
	table.clear(links)
	DragCursor.Clear("HudMenu")
	hints:Destroy()
	frame:Destroy()
	frame = nil
	task.spawn(function()
		while key and UserInputService:IsKeyDown(key) do task.wait() end
		task.wait(0.1)
		if frame then return end
		player:SetAttribute("MenuList", nil)
		if not player:GetAttribute("ActionsOpen") then player:SetAttribute("ListOverBar", nil) end
		PlayerSettings.Take({})
	end)
end
HudMenu.Close = Close


local function Listen(row: Row?)
	Settle()
	listening = row
	if row then
		player:SetAttribute("BindingKey", true)
	else
		task.delay(0.1, function() if not listening then player:SetAttribute("BindingKey", nil) end end)
	end
	Draw()
end
local function Choose(id: string, key: Enum.KeyCode?)
	Close(key)
	HudActions.Run(id)
end
local function Turn(to: string)
	Settle()
	if listening then Listen(nil) end
	page, picked = to, 1
	list.CanvasPosition = Vector2.zero
	Draw()
end
local function Remove(row: Row)
	Settle()
	if listening then Listen(nil) end
	table.remove(rows, table.find(rows, row) :: number)
	if table.find(MenuRows.Start, row.Id) or table.find(MenuRows.Pad, row.Id) then gone[row.Id] = true end
	Store()
	Draw()
end
local function Add(id: string)
	gone[id] = nil
	table.insert(rows, { Id = id })
	Store()
	Draw()
end

local function Heard(name: string)
	local row = listening :: Row
	if name == "Backspace" then
		row.Key = nil
	elseif refused[name] then
		local chip
		for _, stop in stops do if stop.Row == row then chip = stop.Chip end end
		chip.Text, chip.TextColor3 = "No", RED
		UISound.Play("Error")
		task.delay(0.6, function() if listening == row then Labels() end end)
		return
	else
		local shown = RowsShown()
		MenuRows.SetKey(shown, table.find(shown, row) :: number, name)
	end
	Store()
	Listen(nil)
end



local held: Enum.KeyCode? = nil
local presses = 0
local function Step(by: number)
	if lifted then
		local to = math.clamp(picked + by, 1, rowStops)
		if to ~= picked then MoveRow(lifted, to) end
		Pick(to, true)
	else
		Pick(picked + by, true)
	end
end

local function Hold(key: Enum.KeyCode, by: number)
	held = key
	presses += 1
	local mine, on = presses, frame
	Step(by)
	UISound.Play("Hover")
	local wait = 0.3
	while true do
		task.wait(wait)
		if presses ~= mine or held ~= key or frame ~= on then return end
		Step(by)
		wait = 0.07
	end
end

local function OnKey(_, state: Enum.UserInputState, input: InputObject)
	local key = input.KeyCode
	if state == Enum.UserInputState.End and key == held then held = nil end
	if state ~= Enum.UserInputState.Begin or drag then return Enum.ContextActionResult.Sink end
	if listening then
		Heard(key.Name)
		return Enum.ContextActionResult.Sink
	end
	local stop = stops[picked]
	local row = if page == "Menu" then byKey[key.Name] else nil
	if row then Choose(row.Id, key)
	elseif key == Enum.KeyCode.Up or key == Enum.KeyCode.Q or key == Enum.KeyCode.DPadUp then task.spawn(Hold, key, -1)
	elseif key == Enum.KeyCode.Down or key == Enum.KeyCode.E or key == Enum.KeyCode.DPadDown then task.spawn(Hold, key, 1)
	elseif key == Enum.KeyCode.Backspace or key == Enum.KeyCode.ButtonB then
		UISound.Play("Back")
		if page == "Menu" then Close(key) else Turn("Menu") end
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.ButtonA then
		UISound.Play("Click")
		if page == "Edit" and stop.Row then Lift(if lifted then nil else stop) else stop.Run() end
	elseif (key == Enum.KeyCode.Delete or key == Enum.KeyCode.ButtonX) and page == "Edit" and stop.Row then
		UISound.Play("Click")
		Remove(stop.Row)
	end
	return Enum.ContextActionResult.Sink
end

local everyKey: { Enum.KeyCode } = {}
for _, code in Enum.KeyCode:GetEnumItems() do
	if PlayerSettings.IsKey(code.Name) and code ~= Enum.KeyCode.Escape then table.insert(everyKey, code) end
end
local function BindKeys()
	local codes: { Enum.KeyCode }, taken: { [string]: boolean } = {}, {}
	if listening then
		codes = everyKey
		for _, code in everyKey do taken[code.Name] = true end
	else
		codes = table.clone(NAV)

		for _, name in MenuRows.Numbers do taken[name] = true end
		for name in byKey do taken[name] = true end
		local menu = PlayerSettings.Get("KeyMenu")
		taken[menu] = nil
		local at = table.find(codes, (Enum.KeyCode :: any)[menu])
		if at then table.remove(codes, at) end
		for name in taken do
			local code = (Enum.KeyCode :: any)[name]
			if not table.find(codes, code) then table.insert(codes, code) end
		end
	end
	PlayerSettings.Take(taken)
	ContextActionService:BindActionAtPriority(ACTION, OnKey, false, Enum.ContextActionPriority.High.Value + 10, table.unpack(codes))
end



local function Bar(parent: GuiObject, across: number, down: number, x: number, y: number): Frame
	return Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(across, down),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Parent = parent })
end
local function PlusMark(parent: GuiObject): { Frame } return { Bar(parent, 14, 2, 0, 0), Bar(parent, 2, 14, 0, 0) } end

local function EndButton(box: Frame, at: number): TextButton
	local wide = if touch then 44 else 34
	return Make("TextButton", { Text = "", BackgroundTransparency = 1, Selectable = false, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -at * wide, 0, 0), Size = UDim2.new(0, wide, 1, 0), ZIndex = 2, Parent = box })
end

local function DrawRow(id: string, row: Row?, y: number): Stop
	local box = Make("Frame", { Name = id, BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, rowH), Parent = list }, { Make("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	local stop: Stop = { Box = box, Y = y, Row = row, Texts = {}, Marks = {}, Off = { WHITE, 1 }, Run = function()
		if page == "Add" then Add(id) elseif page == "Menu" then Choose(id) end
	end }
	local hit = Make("TextButton", { Text = "", BackgroundTransparency = 1, Selectable = false, AutoButtonColor = false, Size = UDim2.fromScale(1, 1), Parent = box })
	hit.Activated:Connect(function() stop.Run() end)
	local line = Make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -8, 1, 0), Parent = box }, {
		Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center }) })
	if row and not touch and UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		local editing = page == "Edit"
		local chip = Make(if editing then "TextButton" else "TextLabel", { Name = "Key", Text = "", FontFace = THEME.Bold, TextSize = 14, TextColor3 = WHITE,
			BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(26, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = line }, {
			Make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
			Make("UISizeConstraint", { MaxSize = Vector2.new(56, 26) }) })
		if editing then
			UIStyle.Dress(chip, BOX)
			UIStyle.Outline(chip)
			chip.Selectable = false
			chip.Activated:Connect(function() Listen(if listening == row then nil else row) end)
		else
			UIStyle.Outline(chip)
			table.insert(stop.Texts, chip)
		end
		stop.Chip = chip
	end
	table.insert(stop.Texts, UIStyle.Label(MenuRows.Label(id), 16, { Name = "Title", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2, Parent = line }))
	if row then
		local grip = EndButton(box, 0)
		grip.Name = "Grip"
		for i = 0, 5 do
			local dot = Bar(grip, 4, 4, (i % 2) * 7 - 5, (i // 2) * 7 - 9)
			dot.AnchorPoint = Vector2.zero
			Make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
			table.insert(stop.Marks, dot)
		end
		grip.InputBegan:Connect(function(input)
			if input.UserInputState == Enum.UserInputState.Begin then Grab(stop, input) end
		end)
		if not touch then DragCursor.Watch(grip) end
		if page == "Edit" then
			local out = EndButton(box, 1)
			out.Name = "Remove"
			table.insert(stop.Marks, Bar(out, 14, 2, 0, 0))
			out.Activated:Connect(function() Remove(row) end)
		end
	else
		local add = EndButton(box, 0)
		stop.Marks = PlusMark(add)
		add.Activated:Connect(stop.Run)
	end
	if not touch then
		local function Over()
			local at = table.find(stops, stop)
			if at and at ~= picked and not drag and not lifted then Pick(at) end
		end
		box.MouseEnter:Connect(Over)
		hit.MouseEnter:Connect(Over)
	end
	return stop
end


local function Spare(): ({ string }, { string })
	local menus, apps, has = {}, {}, {}
	for _, row in rows do has[row.Id] = true end
	for _, action in HudActions.List() do
		if has[action.Name] then continue end
		if table.find(MenuRows.Apps, action.Name) then table.insert(apps, action.Name)
		elseif table.find(MenuRows.Start, action.Name) or table.find(MenuRows.More, action.Name) then table.insert(menus, action.Name) end
	end
	return menus, apps
end

local function DrawHints()
	hints:ClearAllChildren()
	Make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = if hints.AnchorPoint.X == 1 then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left, Parent = hints })
	if touch then return end
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local keys = if pad then (if page == "Edit" then { "D-pad", "A  Move", "X  Remove", "B" } else { "D-pad", "A", "B" })
		elseif page == "Edit" then { "↑ ↓", "Enter  Move", "Del  Remove" } else { "↑ ↓", "Enter" }
	for i, key in keys do
		local hint = Make("TextLabel", { Text = key, FontFace = THEME.Bold, TextSize = 13, TextColor3 = WHITE,
			AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = i, Parent = hints }, {
			Make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
		UIStyle.Dress(hint, BOX)
		UIStyle.Outline(hint)
	end
end

function Draw()
	local menus, apps = Spare()
	if page == "Add" and #menus + #apps == 0 then page = "Menu" end
	for _, child in list:GetChildren() do child:Destroy() end
	table.clear(stops)
	local y = 0
	if page == "Add" then
		for _, group in { { "Menus", menus }, { "Phone", apps } } :: { { any } } do
			if #group[2] == 0 then continue end
			UIStyle.Label(group[1], 13, { FontFace = THEME.Bold, TextColor3 = Color3.fromRGB(170, 170, 170), Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -8, 0, 24), Parent = list })
			y += 24
			for _, id in group[2] do
				table.insert(stops, DrawRow(id, nil, y))
				y += rowH
			end
		end
		rowStops = 0
	else
		for _, row in rows do
			if HudActions.Has(row.Id) then
				table.insert(stops, DrawRow(row.Id, row, y))
				y += rowH
			end
		end
		rowStops = #stops
	end
	title.Text = if page == "Add" then "Add" else "Interaction Menu"
	edit.Text = if page == "Menu" then "Edit" else "Done"
	edit.Modal = page ~= "Menu"
	plus.Visible = page ~= "Add" and #menus + #apps > 0
	if plus.Visible then
		table.insert(stops, { Box = plus, Y = 0, Run = function() Turn("Add") end, Texts = {}, Marks = plusMarks, Off = { BOX.Color, BOX.Transparency } })
	end
	table.insert(stops, { Box = edit, Y = 0, Run = function() Turn(if page == "Menu" then "Edit" else "Menu") end, Texts = { edit }, Marks = {}, Off = { BOX.Color, BOX.Transparency } })


	local foot = if plus.Visible then rowH + PAD else 0
	local bottom = if touch then EDGE elseif TvSize.On() then 2 * TOOLBAR else TOOLBAR
	local screen, from = frame.Parent :: ScreenGui, frame.Position
	local low = screen.AbsoluteSize.Y - bottom
	local map, mapSize, mapShown = HudLayout.Rect("Map")
	if map and mapSize and mapShown and not touch then
		local x, y = map.X - screen.AbsolutePosition.X, map.Y - screen.AbsolutePosition.Y
		local under = x < from.X.Offset + WIDTH * TvSize.Window() and x + mapSize.X > from.X.Offset
		if under and y - from.Y.Offset > screen.AbsoluteSize.Y / 3 then low = math.min(low, y - PAD) end
	end
	local room = (low - from.Y.Offset) / TvSize.Window() - head - foot - 2 * PAD
	local tall = math.min(y, math.max(room, rowH))
	list.Size = UDim2.new(1, 0, 0, tall)
	list.CanvasSize = UDim2.fromOffset(0, y)
	plus.Position = UDim2.fromOffset(0, head + tall + PAD)
	frame.Size = UDim2.fromOffset(WIDTH, head + tall + foot + 2 * PAD)
	Labels()
	DrawHints()
	if touch then
		for _, stop in stops do Paint(stop, false) end
	else
		Pick(math.min(picked, #stops))
		BindKeys()
	end
end



local function Inside(object: GuiObject, input: InputObject): boolean
	local p, a, s = input.Position, object.AbsolutePosition, object.AbsoluteSize
	return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
end

local function Outside()
	local at = frame
	task.defer(function() if frame and frame == at then Close() end end)
end


function HudMenu.Toggle(root: ScreenGui, button: GuiObject)
	if frame then Close() return end
	touch = UIStyle.Touch()
	rowH, head = if touch then 46 else 36, if touch then 46 else 40
	page, picked = "Menu", 1
	rows, gone = MenuRows.Read(PlayerSettings.Get("MenuRows"), UserInputService.PreferredInput == Enum.PreferredInput.Gamepad)
	refused = table.clone(MenuRows.Refused)
	refused[PlayerSettings.Get("KeyMenu")], refused[PlayerSettings.Get("KeyNavigate")] = true, true

	local wide = WIDTH * TvSize.Window()
	local at, size = button.AbsolutePosition - root.AbsolutePosition, button.AbsoluteSize
	local low, last = at.Y + size.Y / 2 > root.AbsoluteSize.Y / 2, math.max(EDGE, root.AbsoluteSize.X - wide - EDGE)
	local onLeft = low and at.X + size.X + 6 > last
	local x = math.clamp(if onLeft then at.X - 6 - wide elseif low then at.X + size.X + 6 else at.X, EDGE, last)
	frame = Make("Frame", { Name = "MenuList", Active = true, Position = UDim2.fromOffset(x, if low then EDGE else math.max(EDGE, at.Y + size.Y + 6)), ZIndex = 20 }, {
		Make("UIPadding", { PaddingTop = UDim.new(0, PAD), PaddingBottom = UDim.new(0, PAD), PaddingLeft = UDim.new(0, PAD), PaddingRight = UDim.new(0, PAD) }) })
	UIStyle.Dress(frame, BOX)
	title = UIStyle.Label("", 17, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -124, 0, head), Parent = frame })
	edit = UIStyle.TextButton("Edit", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -48, 0, if touch then 0 else 3), Selectable = false,
		AutoButtonColor = false, Size = UDim2.fromOffset(62, if touch then 44 else 30), Parent = frame }, true)
	UIStyle.Dress(edit, BOX)
	UIStyle.Outline(edit)
	edit.Activated:Connect(function() Turn(if page == "Menu" then "Edit" else "Menu") end)
	local shut = UIStyle.CloseButton(frame, Close, { Position = edit.Position + UDim2.fromOffset(48, 0), Size = UDim2.fromOffset(44, edit.Size.Y.Offset), Selectable = false })
	UIStyle.Dress(shut, BOX)
	UIStyle.Outline(shut)
	list = Make("ScrollingFrame", { Name = "Rows", BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false, Position = UDim2.fromOffset(0, head),
		ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = frame })
	plus = UIStyle.TextButton("", { Name = "Add", Selectable = false, AutoButtonColor = false, Size = UDim2.new(1, 0, 0, rowH), Parent = frame }, true)
	UIStyle.Dress(plus, BOX)
	plusMarks = PlusMark(plus)
	plus.Activated:Connect(function() Turn("Add") end)
	hints = Make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(if onLeft then 1 else 0, 0),
		Position = UDim2.fromOffset(if onLeft then x - 8 else x + wide + 8, frame.Position.Y.Offset + 8), Size = UDim2.fromOffset(60, 60), Parent = root })
	TvSize.Grow(frame)
	TvSize.Grow(hints, TvSize.Hud)
	frame:SetAttribute("Window", false)
	frame:SetAttribute("Solid", UIStyle.Touch() or nil)
	frame:SetAttribute("KeepMouse", true)
	frame.Parent = root
	Draw()
	frame:SetAttribute("StayOpen", true)
	MenuPrompts(frame, "Visible", true)
	local tip = button:FindFirstChild("Tip") :: GuiObject?
	if tip then tip.Visible = false end
	if touch then player:SetAttribute("ListOverBar", true) end
	player:SetAttribute("MenuList", true)

	local taps: { [InputObject]: { At: number, From: Vector3 } } = {}
	table.insert(links, UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Keyboard then
			local name = input.KeyCode.Name
			if listening then
				if name == "Escape" then Listen(nil) end
			elseif not (WALKING[name] or table.find(NAV, input.KeyCode) or table.find(MenuRows.Numbers, name) or byKey[name]
				or PlayerSettings.Is("Menu", input) or PlayerSettings.Is("Sprint", input) or PlayerSettings.Is("Crouch", input)) then
				Close()
			end
		elseif Inside(frame, input) or Inside(button, input) then return
		elseif kind == Enum.UserInputType.MouseButton1 then Outside()
		elseif kind == Enum.UserInputType.Touch then taps[input] = { At = os.clock(), From = input.Position } end
	end))
	table.insert(links, UserInputService.InputChanged:Connect(function(input)
		if drag and (input == drag.Touch or (not drag.Touch and input.UserInputType == Enum.UserInputType.MouseMovement)) then drag.Y = input.Position.Y end
	end))
	table.insert(links, UserInputService.InputEnded:Connect(function(input)
		if drag and (input == drag.Touch or (not drag.Touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then LetGo() end

		local tap = taps[input]
		taps[input] = nil
		if tap and os.clock() - tap.At < TAP and (input.Position - tap.From).Magnitude < TAP_MOVE then Outside() end
	end))
	table.insert(links, RunService.RenderStepped:Connect(FollowDrag))
	table.insert(links, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Close() end))
end

return HudMenu
