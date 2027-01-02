--!strict


local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Pack"))
local DishArt = require(script.Parent.Parent:WaitForChild("DishArt"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local GamePicture = require(script.Parent.Parent:WaitForChild("GamePicture"))
local NailArt = require(script.Parent.Parent:WaitForChild("NailArt"))

local ACROSS, TILE, GAP = 4, Vector2.new(70, 78), 6
local LEFT, TICKET = 138, 130
local FLY, SHUT = 0.18, 0.4
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local PAPER, INK, CARD = Color3.fromRGB(236, 234, 226), Color3.fromRGB(44, 42, 42), Color3.fromRGB(166, 126, 82)

return function(ui: any)
	local Make, Shape, puzzle = ui.Make, NailArt.Shape, ui.Puzzle
	local need = #puzzle.Order


	local kitchen = Make("Frame", { Name = "Kitchen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })
	local picture = GamePicture.New(ui, kitchen, { Unit = 0.05, Wide = ui.Size.X, Tall = ui.Size.Y, Ambient = Color3.fromRGB(96, 94, 94), Light = Color3.fromRGB(255, 238, 212) })
	local STEEL, Metal = Color3.fromRGB(132, 136, 140), Enum.Material.Metal
	picture.Box(0, 0, -70, 560, 330, 4, { Color = Color3.fromRGB(86, 89, 93), Material = Metal })
	for i = -3, 3 do picture.Box(i * 78, 0, -67, 1.5, 330, 1, { Color = Color3.fromRGB(58, 61, 65), Material = Metal }) end
	for row = 0, 1 do
		local y = row * (TILE.Y + GAP) + TILE.Y - 9 - ui.Size.Y / 2
		picture.Box(74, y + 3, -24, 316, 4, 80, { Color = STEEL, Material = Metal })
		picture.Box(74, y + 6, 17, 316, 9, 2, { Color = STEEL:Lerp(WHITE, 0.18), Material = Metal })
		for _, x in { -78, 226 } do picture.Box(x, y - 34, -58, 5, 90, 5, { Color = STEEL:Lerp(BLACK, 0.3), Material = Metal }) end
	end
	picture.Box(0, 116, 0, 560, 20, 60, { Color = STEEL:Lerp(BLACK, 0.35), Material = Metal })

	local ticket = GamePaint.Put(ui, ui.Body, "Receipt", TICKET / 2 - ui.Size.X / 2 + 6, 0, TICKET, 228, PAPER, { Name = "Ticket", ImageColor3 = Color3.new(1, 0.99, 0.97), ZIndex = 2 })
	local function Write(text: string, size: number, x: number, y: number, wide: number, tall: number): TextLabel
		local label = ui.Label(text, size, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, tall), TextColor3 = INK, ZIndex = 3, Parent = ticket })
		label.TextOutline.Enabled = false
		return label
	end
	Write(`No. {puzzle.Number}`, 18, 10, 6, TICKET - 20, 24)
	for i = -9, 9 do Shape(ui, ticket, i * 5.8, -80, 3.4, 1.2, INK, 0, { ZIndex = 2 }) end
	local lines = {}
	for i, dish in puzzle.Order do
		local y = -56 + (i - 1) * 46
		DishArt(ui, ticket, Rules.Dishes[dish], -43, y, 40, { ZIndex = 3 })
		Write(Rules.Dishes[dish], 13, 46, y + 114 - 12, TICKET - 48, 24)
		lines[dish] = Shape(ui, ticket, 18, y, 84, 3, ui.Red, nil, { Name = "Line" .. i, ZIndex = 4, Visible = false })
	end


	local bag = GamePaint.Put(ui, ui.Body, "Kraft", LEFT + 148 - ui.Size.X / 2, 205 - ui.Size.Y / 2, 296, 66, CARD, { Name = "Bag", ZIndex = 2 })
	Make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.12, WHITE), ColorSequenceKeypoint.new(0.13, Color3.new(0.5, 0.5, 0.5)), ColorSequenceKeypoint.new(1, Color3.new(0.86, 0.86, 0.86)) }), Parent = bag })
	local slots = {}
	for i = 1, need do
		local slot = Make("TextButton", { Name = "Slot" .. i, Text = "", AutoButtonColor = false, Selectable = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - (need + 1) / 2) * 68, 0.5, 3), Size = UDim2.fromOffset(58, 50), BackgroundColor3 = Color3.fromRGB(38, 25, 14), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 2, Parent = bag })
		ui.Round(slot, UDim.new(0, 3))
		slots[i] = { Button = slot, Line = ui.Line(slot, BLACK, 1.5), Place = nil :: number?, Picture = nil :: any }
		slots[i].Line.Transparency = 0.5
	end

	local touches: { number }, tiles: { any } = {}, {}
	local ring, shut, shown = 1, 0, false
	local function At(place: number): Vector2
		return Vector2.new(LEFT + ((place - 1) % ACROSS) * (TILE.X + GAP) + TILE.X / 2, (place - 1) // ACROSS * (TILE.Y + GAP) + TILE.Y / 2)
	end
	for place, dish in puzzle.Shelf do
		local at = At(place)
		local tile = Make("TextButton", { Name = "Dish" .. place, Text = "", AutoButtonColor = false, Selectable = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(at.X, at.Y), Size = UDim2.fromOffset(TILE.X, TILE.Y), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = ui.Body })
		ui.Round(tile, UDim.new(0, 4))
		local picture = DishArt(ui, tile, Rules.Dishes[dish], 0, 2, 76, { ZIndex = 2 })
		tiles[place] = { Button = tile, Picture = picture, Line = ui.Line(tile, WHITE, 2.5), In = false }
	end

	local function Ring(on: boolean)
		shown = on
		for place, tile in tiles do
			tile.Line.Transparency = if on and place == ring then 0 else 1
		end
	end
	Ring(ui.OnPad())

	local function Touch(place: number)
		if shut > 0 or #touches >= Rules.Longest then return end
		local dish, tile = puzzle.Shelf[place], tiles[place]
		local asked = table.find(puzzle.Order, dish) ~= nil
		local used: number?, free: number? = nil, nil
		for i, slot in slots do
			if slot.Place == place then used = i elseif not slot.Place then free = free or i end
		end
		if not used and not free then
			ui.Sound("Clunk", 0.5)
			ui.Thud()
			return
		end
		table.insert(touches, place)
		tile.In = not used
		tile.Picture.Visible = not tile.In
		if used then
			local slot = slots[used]
			slot.Picture:Destroy()
			slot.Place, slot.Picture = nil, nil
			slot.Line.Color, slot.Line.Transparency = BLACK, 0.5
			ui.Sound("Click", 0.8)
		else
			local slot = slots[free :: number]
			slot.Place = place
			slot.Picture = DishArt(ui, slot.Button, Rules.Dishes[dish], 0, 0, 58, { ZIndex = 2 })
			if not ui.Calm then
				local from = At(place) - Vector2.new(LEFT + 148 + slot.Button.Position.X.Offset, 208)
				slot.Picture.Position = UDim2.new(0.5, from.X, 0.5, from.Y)
				ui.Tween(slot.Picture, FLY, { Position = UDim2.fromScale(0.5, 0.5) })
			end
			slot.Line.Color, slot.Line.Transparency = if asked then ui.Green else ui.Red, 0
			ui.Sound(if asked then "Click" else "Clunk", if asked then 1.3 else 0.5)
			if asked then ui.Tap() else ui.Thud() end
		end
		if asked then lines[dish].Visible, lines[dish].BackgroundColor3 = tile.In, ui.Green end
		local right = 0
		for _, slot in slots do if slot.Place and table.find(puzzle.Order, puzzle.Shelf[slot.Place]) then right += 1 end end
		if right == need then
			shut = SHUT
			ui.Sound("Ping", 1.3)
		end
	end
	for place, tile in tiles do ui.Pressed(tile.Button, function() Touch(place) end) end
	for _, slot in slots do ui.Pressed(slot.Button, function() if slot.Place then Touch(slot.Place) end end) end

	local function Move(key: string)
		local x, y = (ring - 1) % ACROSS, (ring - 1) // ACROSS
		if key == "Left" then x -= 1 elseif key == "Right" then x += 1 elseif key == "Up" then y -= 1 elseif key == "Down" then y += 1 end
		ring = y % (Rules.Shelf // ACROSS) * ACROSS + x % ACROSS + 1
		Ring(true)
	end
	return {
		Key = function(key: string)
			if key == "Go" and shown then Touch(ring) else Move(key) end
		end,
		Flick = Move,
		Step = function(dt: number)
			if shut <= 0 then return end
			shut -= dt
			if shut <= 0 then ui.Finish() end
		end,
		Answer = function(): { any }? return if #touches > 0 then touches else nil end,
	}
end
