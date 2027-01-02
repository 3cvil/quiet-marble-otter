--!strict




local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MenuRows = require(ReplicatedStorage:WaitForChild("MenuRows"))
local PhoneOrder = require(ReplicatedStorage:WaitForChild("PhoneOrder"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local PhoneWidgets = require(script.Parent:WaitForChild("PhoneWidgets"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))

local ACROSS, DOCK_MOST, DOCK_H, DOTS_H = PhoneOrder.ACROSS, PhoneOrder.DOCK_MOST, 72, 34
local ROW, ICON = 74, 50
local SHORT, TAP = 230, 44
local HOLD, SWIPE, EDGE, EDGE_WAIT = 0.45, 10, 18, 0.55


local function WhenHeld(run: () -> ())
	task.spawn(function()
		local held = 0
		while held < HOLD do held += math.min(task.wait(), 0.05) end
		run()
	end)
end
local WHITE, GREY, CARD, FIELD = Color3.fromRGB(240, 242, 247), Color3.fromRGB(186, 191, 203), Color3.fromRGB(22, 24, 30), Color3.fromRGB(44, 47, 55)
local ACCENT, INK = Color3.fromRGB(168, 199, 250), Color3.fromRGB(14, 30, 58)
local MIDDLE = Vector2.new(0.5, 0.5)
local MOVE = TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local GLIDE = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local GROW, GROWN, GROWN_WIDGET = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), 1.15, 1.04


local ICONS = "rbxassetid://104513198782308"
local ICON_AT: { [string]: number } = { Left = 0, Circle = 1, Square = 2, Plus = 3, Minus = 4, Check = 5, Picture = 6, Widgets = 7, Moon = 8, Sun = 9, Skull = 10, Wallet = 11,
	Brush = 12, Cookie = 13, Gauge = 14, Play = 15, Pause = 16, Skip = 17, Note = 18, Clock = 19 }
local WALLPAPERS = { "rbxassetid://93107335699237", "rbxassetid://139523156737246", "rbxassetid://82367134679720", "rbxassetid://140553164110200",
	"rbxassetid://91224067639813", "rbxassetid://95498032105980", "rbxassetid://71241745146513", "rbxassetid://79362816273309" }

type Item = { Name: string, Wide: number, High: number, Cell: any, Button: any, App: any?, Cover: any?, Remove: any?,
	Update: (() -> ())?, Fit: ((number, number) -> ())?, Page: number, Column: number, Row: number, Phase: number,
	Goal: UDim2?, Slide: Tween? }
type Press = { Item: Item?, Touch: InputObject?, Start: Vector2, Point: Vector2, At: number, Swipe: number? }

return function(kit: any)
	local New, Text, Corner = kit.New, kit.Text, kit.Corner
	local screen: Frame = kit.Screen
	local Home = {}

	local function SetPicture(image: ImageLabel, name: string)
		local at = ICON_AT[name]
		image.ImageRectOffset = Vector2.new(at % 5, at // 5) * 102
	end
	local function Picture(name: string, size: number, props: { [string]: any }): any
		local image = New("ImageLabel", { BackgroundTransparency = 1, Image = ICONS, ImageColor3 = WHITE, ImageRectSize = Vector2.new(102, 102), Size = UDim2.fromOffset(size, size) })
		SetPicture(image, name)
		for k, v in props do image[k] = v end
		return image
	end
	kit.Picture, kit.SetPicture, Home.Picture = Picture, SetPicture, Picture



	local wallpaper = New("ImageLabel", { Name = "Wallpaper", BackgroundColor3 = Color3.fromRGB(20, 22, 30), ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1),
		Parent = screen }, { Corner(kit.Round) })
	New("Frame", { BackgroundColor3 = Color3.new(), Size = UDim2.fromScale(1, 1), Parent = wallpaper }, { Corner(kit.Round),
		New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.22, 0.86),
			NumberSequenceKeypoint.new(0.7, 0.86), NumberSequenceKeypoint.new(1, 0.5) }) }) })



	local page: Frame = New("Frame", { Name = "Home", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, kit.StatusH),
		Size = UDim2.new(1, 0, 1, -kit.StatusH - kit.NavH), Parent = screen })
	local area: Frame = New("Frame", { Name = "Pages", BackgroundTransparency = 1, Active = true, ClipsDescendants = true, Size = UDim2.new(1, 0, 1, -DOCK_H - DOTS_H), Parent = page })
	local strip: Frame = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = area })
	local dots: Frame = New("Frame", { Name = "Dots", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -DOCK_H),
		Size = UDim2.new(1, 0, 0, DOTS_H), Parent = page }, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center }) })

	local turns: { [number]: TextButton } = {}
	for by, side in { [-1] = 0, [1] = 1 } do
		turns[by] = New("TextButton", { Name = if by < 0 then "Before" else "After", Text = "", BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, Selectable = false,
			AnchorPoint = Vector2.new(side, 1), Position = UDim2.new(side, if by < 0 then 8 else -8, 1, -DOCK_H - 3), Size = UDim2.fromOffset(72, DOTS_H - 6), Parent = page },
			{ Corner(14), Picture("Left", 16, { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Rotation = if by < 0 then 0 else 180 }) })
	end
	local dock: Frame = New("Frame", { Name = "Dock", BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, 0), Size = UDim2.new(1, -16, 0, DOCK_H - 4), Parent = page }, { Corner(20) })
	local float: Frame = New("Frame", { Name = "Float", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = page })
	kit.Pages.Home = page

	local function Keep(holder: GuiObject, sides: { string })
		holder.SelectionGroup = true
		for _, side in sides do (holder :: any)["SelectionBehavior" .. side] = Enum.SelectionBehavior.Stop end
	end
	Keep(area, { "Left", "Right" })
	Keep(screen, { "Left", "Right", "Up", "Down" })

	local items: { [string]: Item } = {}
	local sizes: PhoneOrder.Sizes = {}
	local order: { string }, docked: { string } = {}, {}
	local pageNow, pageCount = 1, 1
	local rows, rowH, columnW = 5, ROW, 66
	local editing = false
	local lifted: Item? = nil
	local byKey = false

	local function Written(): string return PhoneOrder.Write(docked, order) end
	local function Save() PlayerSettings.Set("PhoneHome", Written()) end
	local function Pour(list: { string }) return PhoneOrder.Pour(list, sizes, rows) end
	local function Remove(name: string)
		for _, list in { order, docked } do
			local at = table.find(list, name)
			if at then table.remove(list, at) end
		end
	end



	local turning: Tween? = nil
	local function ShowPage(to: number, now: boolean?)
		local most = pageCount
		if lifted and not byKey then most = select(3, Pour(PhoneOrder.Lifted(order, lifted.Name))) + 1 end
		pageNow = math.clamp(to, 1, most)
		local wanted = pageNow
		for _, item in items do if item.Page > 0 then item.Cell.Visible = true end end

		local function Settle()
			if wanted ~= pageNow then return end
			for _, item in items do if item.Page > 0 and item ~= lifted then item.Cell.Visible = item.Page == pageNow end end
		end
		local goal = { Position = UDim2.fromScale(1 - pageNow, 0) }
		if turning then turning:Cancel() end
		if now then
			turning = nil
			strip.Position = goal.Position
			Settle()
		else
			local tween = TweenService:Create(strip, MOVE, goal)
			turning = tween
			tween.Completed:Once(function(state) if state == Enum.PlaybackState.Completed then Settle() end end)
			tween:Play()
		end
		turns[-1].Visible, turns[1].Visible = pageNow > 1, pageNow < pageCount
		for _, dot in dots:GetChildren() do if dot:IsA("Frame") then dot:Destroy() end end
		for i = 1, if pageCount > 1 then pageCount else 0 do
			New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = if i == pageNow then 0 else 0.6, Size = UDim2.fromOffset(if i == pageNow then 14 else 5, 5), LayoutOrder = i, Parent = dots }, { Corner(3) })
		end
	end

	for by, button in turns do button.Activated:Connect(function() ShowPage(pageNow + by) end) end


	local function Glide(item: Item, parent: GuiObject, goal: UDim2, now: boolean?)
		local cell = item.Cell
		if not now and cell.Parent == parent and item.Goal == goal then return end
		if item.Slide then item.Slide:Cancel() end
		item.Goal, item.Slide = goal, nil
		local from: GuiObject? = cell.Parent
		if now or not from or not (cell.Visible or (from == parent and item.Page == pageNow)) then
			cell.Parent, cell.Position = parent, goal
			return
		end
		if from ~= parent then
			local middle = (cell.AbsolutePosition + cell.AbsoluteSize / 2 - parent.AbsolutePosition) / TvSize.Inside(parent)
			cell.Parent, cell.Position = parent, UDim2.fromOffset(middle.X, middle.Y)
		end
		local slide = TweenService:Create(cell, GLIDE, { Position = goal })
		item.Slide = slide
		slide:Play()
	end

	local function Layout(now: boolean?)
		local size = area.AbsoluteSize / TvSize.Inside(area)
		if size.Y < 1 then return end
		rows = if size.Y < SHORT and size.Y / 3 - 18 < TAP then 2 else math.max(3, math.floor(size.Y / ROW))
		rowH, columnW = math.min(size.Y / rows, 92), (size.X - 12) / ACROSS
		local icon = math.floor(math.min(ICON, rowH - 18))
		local at, _, sheets = Pour(order)
		pageCount = sheets
		local function Put(item: Item, parent: GuiObject, position: UDim2, wide: number, high: number)
			item.Cell.Size = UDim2.fromOffset(wide, high)
			if item.App then
				local inDock = parent == dock
				local side = if inDock then 46 else icon
				local top = math.max(0, (high - side - 16) / 2)
				item.Button.Size, item.Button.Position = UDim2.fromOffset(side, side), UDim2.new(0.5, 0, 0, top)
				item.Cell.Label.Position = UDim2.fromOffset(-6, top + side + 1)
			elseif item.Fit then
				item.Fit(wide, high - 8)
			end
			if item == lifted and not byKey then return end
			Glide(item, parent, position + UDim2.fromOffset(wide / 2, high / 2), now)
		end
		for _, item in items do item.Page = 0 end
		for name, place in at do
			local item = items[name]
			item.Page, item.Column, item.Row = place[1], place[2], place[3]
			Put(item, strip, UDim2.new(place[1] - 1, 6 + place[2] * columnW, 0, place[3] * rowH), item.Wide * columnW, math.min(item.High, rows) * rowH)
		end
		for i, name in docked do
			local wide = dock.AbsoluteSize.X / TvSize.Inside(dock) / #docked
			Put(items[name], dock, UDim2.fromOffset((i - 1) * wide, 0), wide, DOCK_H - 4)
			items[name].Cell.Visible = true
		end
		for _, item in items do
			if item.Page == 0 and not table.find(docked, item.Name) and item ~= lifted then item.Cell.Parent = nil end
		end
		ShowPage(pageNow, now)
	end



	local function ItemOf(object: Instance?): Item?
		for _, item in items do if object and (object == item.Button or object:IsDescendantOf(item.Cell)) then return item end end
		return nil
	end
	local pressing: Press? = nil
	local eaten = false
	local edgeSince: number? = nil
	local grab = Vector2.zero
	local liftOrder: { string }, liftDock: { string } = {}, {}


	local function Aim(point: Vector2)
		local item = lifted :: Item
		if point.Y >= dock.AbsolutePosition.Y - 4 and item.App then
			Remove(item.Name)
			local place = math.floor((point.X - dock.AbsolutePosition.X) / dock.AbsoluteSize.X * (#docked + 1)) + 1
			docked = PhoneOrder.PutInDock(docked, item.Name, place) or docked
			return
		end
		local was = table.find(docked, item.Name)
		if was then table.remove(docked, was) end
		local at = (point - area.AbsolutePosition) / TvSize.Inside(area)
		local column = math.clamp(math.floor((at.X - 6) / columnW - (item.Wide - 1) / 2), 0, ACROSS - item.Wide)
		local row = math.clamp(math.floor(at.Y / rowH - (math.min(item.High, rows) - 1) / 2), 0, rows - 1)
		order = PhoneOrder.Put(order, item.Name, sizes, rows, pageNow, column, row)
	end
	local function Follow(point: Vector2)
		local to = (point + grab - float.AbsolutePosition) / TvSize.Inside(float);
		(lifted :: Item).Cell.Position = UDim2.fromOffset(to.X, to.Y)
	end

	local function Drag(point: Vector2)
		Follow(point)
		local before = Written()
		Aim(point + grab)
		if before ~= Written() then Layout() end
	end

	local function Grow(item: Item, to: number)
		local scale = item.Cell:FindFirstChildOfClass("UIScale") or New("UIScale", { Parent = item.Cell })
		TweenService:Create(scale, GROW, { Scale = to }):Play()
	end
	local Drop: () -> ()
	local function Lift(item: Item, press: Press?)
		Drop()
		lifted, byKey, eaten = item, press == nil, press ~= nil
		liftOrder, liftDock = table.clone(order), table.clone(docked)
		Grow(item, if item.App then GROWN else GROWN_WIDGET)
		if not press then return end
		if item.Slide then item.Slide:Cancel() end
		item.Goal, item.Slide = nil, nil
		grab = item.Cell.AbsolutePosition + item.Cell.AbsoluteSize / 2 - press.Start
		item.Cell.Parent = float
		Follow(press.Point)
	end
	function Drop()
		local item = lifted
		if not item then return end
		lifted, byKey, edgeSince = nil, false, nil
		Grow(item, 1)
		if not table.find(order, item.Name) and not table.find(docked, item.Name) then order, docked = liftOrder, liftDock end
		order = PhoneOrder.Tidy(order)
		Layout()
		Save()
	end

	local function Begin(item: Item?, input: InputObject)
		local touch = input.UserInputType == Enum.UserInputType.Touch
		local old = pressing
		if old and old.Touch and (old.Touch.UserInputState == Enum.UserInputState.End or old.Touch.UserInputState == Enum.UserInputState.Cancel) then pressing = nil end
		if pressing or not (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
		eaten = false
		local start = Vector2.new(input.Position.X, input.Position.Y)
		local press: Press = { Item = item, Touch = if touch then input else nil, Start = start, Point = start, At = os.clock() }
		pressing = press
		WhenHeld(function()
			if pressing ~= press or press.Swipe or lifted or not kit.IsOpen() or kit.Current() ~= "Home" then return end
			eaten = true
			Home.Edit(true)
			if item then Lift(item, press) end
		end)
	end
	area.InputBegan:Connect(function(input) task.defer(Begin, nil, input) end)

	UserInputService.InputChanged:Connect(function(input)
		local press = pressing
		if not press then return end
		if press.Touch then
			if input ~= press.Touch then return end
		elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		local moved = point - press.Start
		press.Point = point
		if lifted and not byKey then
			Drag(point)
			local left = area.AbsolutePosition.X
			local side = if point.Y >= dock.AbsolutePosition.Y - 4 then 0 elseif point.X < left + EDGE then -1 elseif point.X > left + area.AbsoluteSize.X - EDGE then 1 else 0
			if side == 0 then
				edgeSince = nil
			elseif not edgeSince then
				local since = os.clock()
				edgeSince = since
				task.spawn(function()
					while true do
						task.wait(EDGE_WAIT)
						if edgeSince ~= since or not lifted or byKey then return end
						ShowPage(pageNow + side)
						Drag(press.Point)
					end
				end)
			end
		elseif press.Swipe then
			press.Swipe = moved.X
			local stuck = (moved.X > 0 and pageNow == 1) or (moved.X < 0 and pageNow == pageCount)
			strip.Position = UDim2.new(1 - pageNow, (if stuck then moved.X * 0.25 else moved.X) / TvSize.Inside(area), 0, 0)
		elseif moved.Magnitude > SWIPE then
			eaten = true
			if editing and press.Item then
				Lift(press.Item, press)
				Drag(point)
			else
				press.Swipe = 0
				if turning then turning:Cancel() end
				for _, item in items do if item.Page > 0 then item.Cell.Visible = true end end
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local press = pressing
		if not press or not (input == press.Touch or (not press.Touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then return end
		pressing = nil
		if press.Swipe then
			local far = math.abs(press.Swipe)
			local turn = far > area.AbsoluteSize.X * 0.3 or (far > 24 and os.clock() - press.At < 0.3)
			ShowPage(pageNow - (if turn then math.sign(press.Swipe) else 0))
		elseif lifted and not byKey then
			Drop()
		end
		task.delay(0.1, function() if not pressing then eaten = false end end)
	end)

	local padPress = 0
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.ButtonA or editing or not kit.IsOpen() or kit.Current() ~= "Home" then return end
		local item = ItemOf(GuiService.SelectedObject)
		if not item then return end
		padPress += 1
		local press = padPress
		WhenHeld(function()
			if padPress ~= press or editing or lifted or not kit.IsOpen() or kit.Current() ~= "Home" or ItemOf(GuiService.SelectedObject) ~= item then return end
			Home.Edit(true)
			Lift(item)
			GuiService.SelectedObject = item.Button
			eaten = true
		end)
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.ButtonA then return end
		padPress += 1
		task.delay(0.1, function() if not pressing then eaten = false end end)
	end)

	local function Use(item: Item, run: () -> ())
		if eaten then return end
		if not editing then run() return end
		if not GuiService.SelectedObject then return end
		if lifted then Drop() else Lift(item) end
	end



	local pickedAt = 0
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		pickedAt = os.clock()
		local held = lifted
		if not held or not byKey or GuiService.SelectedObject == held.Button then return end

		local other = ItemOf(GuiService.SelectedObject)
		if other then
			local list = if table.find(docked, other.Name) then docked else order
			if list == order or (held.App and (#docked < DOCK_MOST or table.find(docked, held.Name))) then
				local to = table.find(list, other.Name) :: number
				Remove(held.Name)
				table.insert(list, math.min(to, #list + 1), held.Name)
				Layout()
			end
		end
		GuiService.SelectedObject = held.Button
	end)
	local SIDES = { [Enum.KeyCode.Left] = -1, [Enum.KeyCode.Right] = 1, [Enum.KeyCode.DPadLeft] = -1, [Enum.KeyCode.DPadRight] = 1 }
	UserInputService.InputBegan:Connect(function(input)
		local side = SIDES[input.KeyCode]
		local item = if side then ItemOf(GuiService.SelectedObject) else nil
		if not item or item.Page == 0 or kit.Current() ~= "Home" then return end
		local from = pageNow
		task.wait(0.06)
		if os.clock() - pickedAt < 0.1 or pageNow ~= from or from + side < 1 or from + side > pageCount then return end

		if lifted and byKey then
			local _, last = Pour(order)
			local to = if side > 0 then last[from] + 1 else last[from - 1]
			Remove(item.Name)
			table.insert(order, math.clamp(to, 1, #order + 1), item.Name)
			pageNow = from + side
			Layout()
			return
		end
		ShowPage(from + side, true)
		local best: Item?, score = nil, math.huge
		for _, other in items do
			if other.Page ~= pageNow then continue end
			local far = math.abs(other.Row - item.Row) * 10 + (if side > 0 then other.Column else ACROSS - other.Column)
			if far < score then best, score = other, far end
		end
		if best then GuiService.SelectedObject = best.Button end
	end)



	local bar: Frame = New("Frame", { Name = "EditBar", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 0, 30), ZIndex = 9, Visible = false, Parent = screen })
	local sheet: Frame = New("Frame", { Name = "Sheet", BackgroundColor3 = CARD, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), ZIndex = 10,
		Active = true, Visible = false, Parent = screen }, { Corner(24) })
	Keep(sheet, { "Left", "Right", "Up", "Down" })
	local sheetTitle = Text("", 17, { Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -100, 0, 28), ZIndex = 10, FontFace = kit.Theme.Bold, Parent = sheet })
	local shelf: ScrollingFrame = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46 - kit.NavH), ZIndex = 10,
		ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = sheet })
	local function Pill(text: string, icon: string?, props: { [string]: any }, press: () -> ())
		local pill = New("TextButton", { Text = if icon then "" else text, FontFace = kit.Theme.Bold, TextSize = 14, TextColor3 = INK, BackgroundColor3 = ACCENT, ZIndex = 10 }, { Corner(14) })
		if icon then
			pill.BackgroundColor3, pill.BackgroundTransparency = Color3.fromRGB(16, 18, 24), 0.25
			Picture(icon, 16, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), ZIndex = 10, Parent = pill })
			Text(text, 13, { Position = UDim2.fromOffset(31, 0), Size = UDim2.new(1, -36, 1, 0), ZIndex = 10, FontFace = kit.Theme.Bold, Parent = pill })
		end
		for k, v in props do pill[k] = v end
		pill.Activated:Connect(press)
	end
	local tint = { Card = CARD, Field = FIELD, Ink = WHITE, Soft = GREY, Accent = ACCENT }
	local function OpenSheet(title: string, gap: number, sort: Enum.SortOrder)
		local look = PlayerSettings.Get("MenuLook")
		if look == 1 or look == 2 then
			tint = { Card = Color3.fromRGB(247, 247, 247), Field = Color3.fromRGB(226, 228, 233), Ink = Color3.fromRGB(24, 26, 32), Soft = Color3.fromRGB(96, 100, 110), Accent = Color3.fromRGB(38, 92, 184) }
		else
			tint = { Card = CARD, Field = FIELD, Ink = WHITE, Soft = GREY, Accent = ACCENT }
		end
		sheet.BackgroundColor3, sheetTitle.TextColor3, shelf.ScrollBarImageColor3 = tint.Card, tint.Ink, tint.Ink
		sheetTitle.Text = title
		sheet.Size = UDim2.new(1, 0, 0, math.min(312, screen.AbsoluteSize.Y / TvSize.Inside(screen) - 44))
		for _, child in shelf:GetChildren() do child:Destroy() end
		shelf.CanvasPosition = Vector2.zero
		New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6), Parent = shelf })
		New("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = sort, Parent = shelf })
		sheet.Visible = true
	end

	local function PickFirst()
		if GuiService.SelectedObject then GuiService.SelectedObject = shelf:FindFirstChildWhichIsA("GuiButton", true) end
	end
	local function ShowWallpapers()
		OpenSheet("Wallpaper", 10, Enum.SortOrder.LayoutOrder)
		local thumbs = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 10, Parent = shelf }, {
			New("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 0, 84), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
		local rings: { UIStroke } = {}
		local function Mark()
			for i, ring in rings do ring.Transparency = if PlayerSettings.Get("PhoneWallpaper") == i then 0 else 1 end
		end
		for i, image in WALLPAPERS do
			rings[i] = New("UIStroke", { Color = tint.Accent, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			local thumb = New("ImageButton", { Image = image, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = tint.Field, LayoutOrder = i, ZIndex = 10, Parent = thumbs }, { Corner(12), rings[i] })
			thumb.Activated:Connect(function()
				PlayerSettings.Set("PhoneWallpaper", i)
				Mark()
			end)
		end
		Mark()
		local own = New("TextBox", { PlaceholderText = "Roblox image ID", Text = "", ClearTextOnFocus = false, TextSize = 14, FontFace = kit.Theme.Font, TextColor3 = tint.Ink, PlaceholderColor3 = tint.Soft,
			BackgroundColor3 = tint.Field, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 2, ZIndex = 10, Parent = shelf }, { Corner(12) })
		own.FocusLost:Connect(function()
			local id = tonumber((own.Text:gsub("%D", "")))
			if not id or id <= 100 then return end
			PlayerSettings.Set("PhoneWallpaper", id)
			Mark()
		end)
		PickFirst()
	end
	local widgets: { [string]: PhoneWidgets.Widget } = PhoneWidgets(kit, Use)
	local function ShowWidgets()
		OpenSheet("Widgets", 6, Enum.SortOrder.Name)
		for name, widget in widgets do
			local row = New("TextButton", { Name = name, Text = "", BackgroundColor3 = tint.Field, Size = UDim2.new(1, 0, 0, 42), ZIndex = 10, Parent = shelf }, { Corner(12) })
			local place = { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 10, Parent = row }
			if ICON_AT[widget.Icon] then Picture(widget.Icon, 22, place).ImageColor3 = tint.Ink else Text(widget.Icon, 20, place) end
			Text(widget.Title, 14, { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -84, 1, 0), ZIndex = 10, TextColor3 = tint.Ink, Parent = row })
			local mark = Picture("Plus", 18, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), ZIndex = 10, Parent = row })
			local function Show()
				local on = table.find(order, name) ~= nil
				SetPicture(mark, if on then "Check" else "Plus")
				mark.ImageColor3 = if on then tint.Accent else tint.Ink
			end
			Show()
			row.Activated:Connect(function()
				if table.find(order, name) then
					Remove(name)
					order = PhoneOrder.Tidy(order)
				else
					local at = Pour(order)
					local index = #order + 1
					for i, other in order do
						if at[other] and at[other][1] == pageNow then index = i break end
					end
					table.insert(order, index, name)
				end
				Show()
				Layout(true)
				Home.Update()
				Save()
			end)
		end
		PickFirst()
	end
	local function CloseSheet()
		if not sheet.Visible then return end
		sheet.Visible = false
		if GuiService.SelectedObject then GuiService.SelectedObject = bar:FindFirstChildWhichIsA("TextButton") end
	end
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseWheel or not kit.IsOpen() or kit.Current() ~= "Home" or sheet.Visible then return end
		local at = Vector2.new(input.Position.X, input.Position.Y) - area.AbsolutePosition
		if at.X >= 0 and at.Y >= 0 and at.X <= area.AbsoluteSize.X and at.Y <= area.AbsoluteSize.Y then ShowPage(pageNow - math.sign(input.Position.Z)) end
	end)
	Pill("Done", nil, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 10), Size = UDim2.fromOffset(60, 28), Parent = sheet }, CloseSheet)
	Pill("Wallpaper", "Picture", { Size = UDim2.fromOffset(104, 28), Parent = bar }, ShowWallpapers)
	Pill("Widgets", "Widgets", { Size = UDim2.fromOffset(88, 28), Position = UDim2.fromOffset(110, 0), Parent = bar }, ShowWidgets)
	Pill("Save", nil, { Size = UDim2.fromOffset(54, 28), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Parent = bar }, function() Home.Edit(false) end)


	local function Jiggle()
		local now, left = os.clock(), area.AbsolutePosition.X
		local right = left + area.AbsoluteSize.X
		for _, item in items do
			local cell, turn = item.Cell, 0
			if item ~= lifted and cell.Parent and cell.Visible then
				local x = cell.AbsolutePosition.X
				if x > left - 1 and x + cell.AbsoluteSize.X < right + 1 then turn = math.sin(now * 20 + item.Phase) * (if item.App then 2.2 else 0.6) end
			end
			item.Button.Rotation = turn
		end
	end
	local wiggle: RBXScriptConnection? = nil
	function Home.Edit(on: boolean)
		if on == editing then return end
		if not on then Drop() end
		editing = on
		bar.Visible = on
		kit.Status(not on)
		CloseSheet()
		for _, item in items do
			if not item.Cover then continue end
			item.Cover.Visible, (item.Remove :: any).Visible = on, on
			for _, inner in item.Button:GetDescendants() do
				if inner:IsA("TextButton") and inner ~= item.Cover and inner ~= item.Remove then inner.Selectable = not on end
			end
		end
		if wiggle then wiggle:Disconnect() end
		wiggle = if on then RunService.RenderStepped:Connect(Jiggle) else nil
		if not on then
			for _, item in items do item.Button.Rotation = 0 end
			Save()
		end
	end

	function Home.Back(): boolean
		if sheet.Visible then CloseSheet() return true end
		if editing then Home.Edit(false) return true end
		if pageNow > 1 then ShowPage(1) return true end
		return false
	end



	local made = 0
	local function Add(item: Item)
		items[item.Name], sizes[item.Name] = item, { item.Wide, item.High }
		made += 1
		item.Phase = made * 2.4
		item.Cell.AnchorPoint = MIDDLE
		item.Button.Parent = item.Cell
		item.Button.InputBegan:Connect(function(input) Begin(item, input) end)
		item.Button.MouseButton2Click:Connect(function() Home.Edit(true) end)
	end
	for _, app in kit.Apps do
		local cell = New("Frame", { Name = app.Name, BackgroundTransparency = 1 })
		local button = New("TextButton", { Text = "", AutoButtonColor = true, AnchorPoint = Vector2.new(0.5, 0) }, { Corner(15) })
		kit.Icon(button, app.Name)
		Text(MenuRows.Label(app.Name), 11, { Name = "Label", Size = UDim2.new(1, 12, 0, 14), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.8, Parent = cell })
		local item: Item = { Name = app.Name, Wide = 1, High = 1, Cell = cell, Button = button, App = app, Page = 0, Column = 0, Row = 0, Phase = 0 }
		Add(item)
		button.Activated:Connect(function() Use(item, app.Run) end)
	end
	for name, widget in widgets do
		local item: Item = { Name = name, Wide = widget.Wide, High = widget.High, Cell = New("Frame", { Name = name, BackgroundTransparency = 1 }), Button = nil :: any, Page = 0, Column = 0, Row = 0, Phase = 0 }
		item.Button = widget.Make(item)
		Add(item)

		local cover = New("TextButton", { Name = "Cover", Text = "", BackgroundTransparency = 1, Selectable = false, Size = UDim2.fromScale(1, 1), Visible = false, Parent = item.Button })
		cover.InputBegan:Connect(function(input) Begin(item, input) end)
		local remove = New("TextButton", { Name = "Remove", Text = "", BackgroundColor3 = Color3.fromRGB(230, 232, 238), Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(22, 22),
			Visible = false, Parent = item.Button }, { Corner(11) })
		Picture("Minus", 12, { ImageColor3 = Color3.fromRGB(24, 26, 32), AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Parent = remove })
		remove.Activated:Connect(function()
			Remove(name)
			order = PhoneOrder.Tidy(order)
			Layout()
			Save()
		end)
		item.Cover, item.Remove = cover, remove
	end

	local function Load()
		if lifted then return end
		local newDock, newOrder = PhoneOrder.Read(PlayerSettings.Get("PhoneHome"))
		for _, app in kit.Apps do
			if not table.find(newDock, app.Name) and not table.find(newOrder, app.Name) then table.insert(newOrder, app.Name) end
		end
		for _, list in { newDock, newOrder } do
			for i = #list, 1, -1 do if list[i] ~= "-" and not items[list[i]] then table.remove(list, i) end end
		end
		if PhoneOrder.Write(newDock, newOrder) == Written() then return end
		docked, order = newDock, newOrder
		Layout(true)
	end
	local function Look()
		local value = PlayerSettings.Get("PhoneWallpaper")
		wallpaper.Image = WALLPAPERS[value] or `rbxthumb://type=Asset&id={value}&w=420&h=420`
		Load()
	end
	PlayerSettings.Changed:Connect(Look)
	Look()
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Layout(true) end)


	function Home.Find(name: string): GuiObject
		local item = items[name]
		if not editing and item.Page > 0 and item.Page ~= pageNow then ShowPage(item.Page, true) end
		return item.Button
	end
	function Home.Update()
		for _, item in items do if item.Update and item.Cell.Parent then item.Update() end end
	end

	function Home.Show()
		wallpaper.Visible = kit.Current() == "Home"
		Home.Edit(false)
		Home.Update()
	end
	return Home
end
