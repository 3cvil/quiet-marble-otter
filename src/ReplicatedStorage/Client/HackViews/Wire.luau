

local THICK, BITS, LONG = 11, 14, 170
local BAND = 17
local CARD = 138
local LOOSE, BLOCK, HOLE = 84, 166, 176
local SPLIT = 128


local COLOURS = { Color3.fromRGB(178, 44, 38), Color3.fromRGB(52, 104, 186), Color3.fromRGB(222, 178, 50), Color3.fromRGB(220, 218, 210) }
local PALE, BLACK = Color3.fromRGB(238, 236, 228), Color3.fromRGB(26, 26, 30)
local BANDED, STRIPED = 2, 3
local COPPER = { Color3.fromRGB(236, 170, 112), Color3.fromRGB(196, 116, 62), Color3.fromRGB(104, 54, 28) }
local PAPER, INK, DONE = Color3.fromRGB(214, 206, 184), Color3.fromRGB(46, 44, 42), Color3.fromRGB(20, 122, 62)
local STEEL, SHADE = Color3.fromRGB(43, 46, 51), Color3.fromRGB(12, 13, 15)

return function(ui: any)
	local New, p, s = ui.New, ui.Puzzle, ui.State
	local wide = ui.Size.X - CARD - 6
	local count, ends = #p.Wires, #p.Wants
	local each, module = wide / count, wide / ends

	local function Box(parent: Instance, name: string, x: number, y: number, w: number, h: number, colour: Color3, corner: number?): Frame
		local box = New("Frame", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = colour, BorderSizePixel = 0, Parent = parent })
		if corner then ui.Round(box, corner) end
		return box
	end

	local function Rounded(parent: Instance, light: Color3, colour: Color3, dark: Color3, stripe: Color3?)
		local points = { ColorSequenceKeypoint.new(0, colour:Lerp(SHADE, 0.35)), ColorSequenceKeypoint.new(0.22, light) }
		if stripe then
			for _, point in { { 0.33, colour }, { 0.35, stripe }, { 0.64, stripe }, { 0.66, colour } } do table.insert(points, ColorSequenceKeypoint.new(point[1], point[2])) end
		else
			table.insert(points, ColorSequenceKeypoint.new(0.5, colour))
		end
		table.insert(points, ColorSequenceKeypoint.new(1, dark))
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(points), Parent = parent })
	end
	local function Mark(look: { number }): Color3 return if look[1] <= 2 then PALE else BLACK end

	local function Piece(parent: Instance, look: { number }, band: boolean?): Frame
		local piece = New("Frame", { Name = if band then "Band" else "Piece", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = ui.White, BorderSizePixel = 0, ZIndex = if band then 3 else 2, Parent = parent })
		local colour = if band then Mark(look) else COLOURS[look[1]]
		Rounded(piece, colour:Lerp(ui.White, 0.3), colour, colour:Lerp(SHADE, 0.72), if look[2] == STRIPED then Mark(look) else nil)
		if not band then ui.Round(piece, 3) end
		return piece
	end

	local function Lay(pieces: { Frame }, points: { Vector2 }, thick: number)
		for i, piece in pieces do
			local a, b = points[i], points[i + 1]
			local along = b - a
			piece.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
			piece.Size = UDim2.fromOffset(along.Magnitude + thick * 0.6, thick)
			piece.Rotation = math.deg(math.atan2(along.Y, along.X))
		end
	end



	local panel = Box(ui.Body, "Service", 0, 0, wide, ui.Size.Y, ui.White, 5)
	New("UIGradient", { Rotation = 78, Color = ColorSequence.new(STEEL:Lerp(ui.White, 0.06), STEEL:Lerp(SHADE, 0.45)), Parent = panel })
	for _, x in { 9, wide - 9 } do
		local rivet = Box(panel, "Rivet", x - 4, SPLIT + 16, 8, 8, Color3.fromRGB(98, 101, 108), 4)
		New("UIGradient", { Rotation = 60, Color = ColorSequence.new(ui.White, Color3.fromRGB(90, 90, 95)), Parent = rivet })
	end
	local rail = Box(panel, "Rail", 0, 0, wide, 19, ui.White)
	rail.ZIndex = 28
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(96, 99, 106), Color3.fromRGB(48, 50, 56)), Parent = rail })
	for i = 1, count do Box(rail, "Slot", (i - 0.5) * each - 8, 15, 16, 4, SHADE) end

	local stops = {}
	local block = Box(panel, "Block", 0, BLOCK, wide, ui.Size.Y - BLOCK, SHADE)
	for i = 1, ends do
		local stop = Box(block, "Terminal", (i - 1) * module + 1.5, 2, module - 3, ui.Size.Y - BLOCK - 4, ui.White, 3)
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 152, 150), Color3.fromRGB(98, 100, 100)), Parent = stop })
		local middle = (module - 3) / 2
		Box(stop, "Hole", middle - 9, 4, 18, 16, SHADE, 4)
		local screw = Box(stop, "Screw", middle - 10, 24, 20, 20, ui.White, 10)
		New("UIGradient", { Rotation = 55, Color = ColorSequence.new(Color3.fromRGB(232, 232, 228), Color3.fromRGB(112, 112, 116)), Parent = screw })
		ui.Line(screw, Color3.fromRGB(58, 58, 62), 1.5)
		local slot = Box(screw, "Slot", 10, 10, 15, 3, Color3.fromRGB(44, 44, 48))
		slot.AnchorPoint, slot.Rotation = Vector2.new(0.5, 0.5), (i * 47 + p.Wants[i] * 31) % 180
		local lamp = Box(stop, "Lamp", module - 14, 5, 6, 6, Color3.fromRGB(46, 52, 48), 3)
		local tag = Box(stop, "Tag", 4, 47, module - 11, 18, PAPER, 2)
		local code = ui.Label(p.Codes[i], 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = INK, Parent = tag })
		stops[i] = { X = (i - 0.5) * module, Slot = slot, Lamp = lamp, Tag = tag, Code = code, Red = 0 }
	end



	local card = Box(ui.Body, "Card", ui.Size.X - CARD, 2, CARD - 2, ui.Size.Y - 4, ui.White, 2)
	New("UIGradient", { Rotation = 70, Color = ColorSequence.new(PAPER:Lerp(ui.White, 0.25), PAPER:Lerp(INK, 0.12)), Parent = card })
	local edge = Box(card, "Edge", 5, 5, CARD - 12, ui.Size.Y - 14, PAPER)
	edge.BackgroundTransparency = 1
	ui.Line(edge, INK:Lerp(PAPER, 0.5), 1)
	local rows = {}
	local step = (ui.Size.Y - 18) / ends
	for from, stop in p.Left do
		local to = table.find(p.Right, stop) :: number
		local a, b = Vector2.new(50, 7 + (from - 0.5) * step), Vector2.new(CARD - 42, 7 + (to - 0.5) * step)
		local look = p.Wires[p.Wants[stop]]
		local sample = Piece(card, look)
		sample.Position, sample.Size = UDim2.fromOffset(28, a.Y), UDim2.fromOffset(34, THICK + 1)
		if look[2] == BANDED then
			for i = -1, 1 do
				local band = Piece(card, look, true)
				band.Position, band.Size = UDim2.fromOffset(28 + i * 10, a.Y), UDim2.fromOffset(4, THICK + 1)
			end
		end
		local points, line = {}, {}
		for i = 0, 10 do
			local x = i / 10
			points[i + 1] = a:Lerp(Vector2.new(b.X, a.Y), x) + Vector2.new(0, (b.Y - a.Y) * x * x * (3 - 2 * x))
			if i > 0 then
				line[i] = New("Frame", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 2, Parent = card })
			end
		end
		Lay(line, points, 2)
		for _, at in { a, b } do table.insert(line, Box(card, "Dot", at.X - 3, at.Y - 3, 6, 6, INK, 3)) end
		rows[stop] = { Line = line, Points = points, Code = ui.Label(p.Codes[stop], 16, { Position = UDim2.fromOffset(CARD - 38, b.Y - 10), Size = UDim2.fromOffset(32, 20), TextColor3 = INK, ZIndex = 3, Parent = card }) }
	end

	for _, part in { block, card } do
		for _, child in part:GetDescendants() do
			if child.Name == "TextOutline" then child:Destroy() end
		end
	end



	local cables = {}
	for i, look in p.Wires do
		local holder = New("Frame", { Name = "Cable", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10 + i, Parent = panel })
		local copper = New("Frame", { Name = "Copper", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(15, 5), BackgroundColor3 = ui.White, BorderSizePixel = 0, Parent = holder })
		Rounded(copper, COPPER[1], COPPER[2], COPPER[3])
		ui.Round(copper, 2)
		local pieces, bands = {}, {}
		for n = 1, BITS do pieces[n] = Piece(holder, look) end
		if look[2] == BANDED then
			for n = 1, LONG // BAND do bands[n] = Piece(holder, look, true) end
		end

		local lean, from = ((i * 5 + look[1] * 3) % 7 - 3) * 2.2, (i - 0.5) * each
		local rest = Vector2.new(from + lean, LOOSE + (i * 11 + look[1] * 7) % 17 - 8)
		cables[i] = { From = from, Rest = rest, At = rest, Speed = Vector2.zero, Holder = holder, Copper = copper, Pieces = pieces, Bands = bands, Still = false }
	end
	local function Draw(cable: any)
		local top, tip = Vector2.new(cable.From, 6), cable.At
		local pull = math.clamp((tip.Y - top.Y) * 0.5, 16, 90)

		local down = Vector2.new(math.clamp((tip.X - top.X) * 0.02, -0.5, 0.5) * math.clamp((BLOCK - tip.Y) / 60, 0, 1), 1).Unit
		local b, c = top + Vector2.new(0, pull), tip - down * pull
		local points = {}
		for i = 0, BITS do
			local x = i / BITS
			local y = 1 - x
			points[i + 1] = top * (y * y * y) + b * (3 * y * y * x) + c * (3 * y * x * x) + tip * (x * x * x)
		end
		Lay(cable.Pieces, points, THICK)
		local turn = math.deg(math.atan2(down.Y, down.X))
		cable.Copper.Position, cable.Copper.Rotation = UDim2.fromOffset(tip.X + down.X * 6, tip.Y + down.Y * 6), turn

		local n, due, gone = 1, 10, 0
		for i = BITS, 1, -1 do
			local along = points[i] - points[i + 1]
			local long = along.Magnitude
			while cable.Bands[n] and due <= gone + long do
				local at = points[i + 1] + along * ((due - gone) / long)
				local band = cable.Bands[n]
				band.Position, band.Rotation = UDim2.fromOffset(at.X, at.Y), cable.Pieces[i].Rotation
				band.Size, band.Visible = UDim2.fromOffset(5, THICK), true
				n += 1
				due += BAND
			end
			gone += long
		end
		for i = n, #cable.Bands do cable.Bands[i].Visible = false end
	end

	local ring = New("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Visible = false, ZIndex = 27, Parent = panel })
	ui.Round(ring)
	ui.Line(ring, ui.White, 2)



	local picked: number? = nil
	local pull: Vector2? = nil
	local over: number? = nil
	local low, at = false, 1

	local function Taken(i: number, below: boolean): boolean
		return (if below then s.Into[i] else s.Used[i]) ~= nil
	end
	local function Drop()
		if picked then cables[picked].Holder.ZIndex = 10 + picked end
		picked, pull, over, low = nil, nil, nil, false
	end
	local function Pick(i: number)
		Drop()
		picked = i
		cables[i].Holder.ZIndex = 26
		ui.Sound("Click", 1.2, 0.8)
		ui.Buzz("Tick")
	end
	local function Spark(stop: any)
		local function Bit(size: Vector2, colour: Color3, turn: number): Frame
			local bit = New("Frame", { Name = "Spark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(stop.X, HOLE), Size = UDim2.fromOffset(size.X, size.Y), Rotation = turn, BackgroundColor3 = colour, BorderSizePixel = 0, ZIndex = 29, Parent = panel })
			ui.Round(bit)
			return bit
		end
		local flash = Bit(Vector2.new(20, 20), ui.White, 0)
		ui.Tween(flash, 0.2, { Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1 }).Completed:Once(function() flash:Destroy() end)
		if ui.Calm then return end
		for i = 1, 9 do
			local turn = -165 + i * 15 + math.random(-8, 8)
			local way = Vector2.new(math.cos(math.rad(turn)), math.sin(math.rad(turn))) * math.random(26, 58)
			local bit = Bit(Vector2.new(math.random(7, 13), 2), if i % 2 == 0 then ui.White else ui.Amber, turn)
			ui.Tween(bit, 0.2 + math.random() * 0.2, { Position = UDim2.fromOffset(stop.X + way.X, HOLE + way.Y), BackgroundTransparency = 1 }).Completed:Once(function() bit:Destroy() end)
		end
	end
	local function Join(i: number, into: number)
		Drop()
		local cable, stop = cables[i], stops[into]
		local result = ui.Press(i * 10 + into)
		if not result then return end
		if result == "bad" or result == "lost" then
			Spark(stop)
			stop.Red = os.clock() + 0.5
			ui.Sound("Click", 0.5)
			cable.At, cable.Speed = Vector2.new(stop.X, HOLE - 12), Vector2.new(0, -300)
			return
		end
		cable.Into, cable.Holder.ZIndex = stop, 1 + s.Done
		stop.Lamp.BackgroundColor3 = ui.Accent
		ui.Tween(stop.Slot, 0.35, { Rotation = stop.Slot.Rotation + 200 }, nil, 0.08)
		local row = rows[into]
		for _, part in row.Line do part.BackgroundColor3 = DONE end
		row.Code.TextColor3 = DONE
		ui.Sound("Clunk", 1.15)
		ui.Sound("Ping", 0.8 + s.Done * 0.13, 0.7)
		ui.Buzz("Thud")
	end


	local function Next(from: number, way: number, below: boolean): number
		local most = if below then ends else count
		for i = 0, most - 1 do
			local try = (from + i * way - 1) % most + 1
			if not Taken(try, below) then return try end
		end
		return from
	end
	local box = New("Frame", { Name = "Pick", BackgroundTransparency = 1, Visible = ui.GoKey() == "A", ZIndex = 30, Parent = panel })
	ui.Line(box, ui.White, 3)
	ui.Round(box, 6)



	local upper = New("Frame", { Name = "Upper", Size = UDim2.fromOffset(wide, SPLIT), BackgroundTransparency = 1, Active = true, ZIndex = 31, Parent = panel })
	local lower = New("Frame", { Name = "Lower", Position = UDim2.fromOffset(0, SPLIT), Size = UDim2.fromOffset(wide, ui.Size.Y - SPLIT), BackgroundTransparency = 1, Active = true, ZIndex = 31, Parent = panel })
	local finger: InputObject? = nil
	local start: Vector2? = nil
	local held, again, below = false, false, false
	local function Place(position: Vector3): Vector2
		return (Vector2.new(position.X, position.Y) - panel.AbsolutePosition) / panel.AbsoluteSize * Vector2.new(wide, ui.Size.Y)
	end
	local function Column(x: number, across: number, most: number): number return math.clamp(math.ceil(x / across), 1, most) end
	upper.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if not finger or finger.UserInputState == Enum.UserInputState.End or finger.UserInputState == Enum.UserInputState.Cancel then finger = input end
	end)
	lower.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if held and input == finger or not picked then return end
		start, box.Visible, low = nil, false, false
		local into = Column(Place(input.Position).X, module, ends)
		if not Taken(into, true) then Join(picked, into) end
	end)
	ui.Drag(upper, function(position)
		if not position then
			held = false
			if not start then return end
			start = nil
			if pull and over then
				Join(picked :: number, over)
			elseif below or again then
				Drop()
			end
			pull = nil
			return
		end
		local to = Place(position)
		if not held then
			held, again, below, box.Visible, low = true, false, false, false, false
			local i = Column(to.X, each, count)
			start = if Taken(i, false) then nil else to
			if not start then return end
			again = picked == i
			if not again then Pick(i) end
			return
		end
		if not start or not picked then return end
		if not pull and (to - start).Magnitude < 10 then return end
		again, below = false, to.Y > SPLIT

		pull = Vector2.new(math.clamp(to.X, 6, wide - 6), math.clamp(to.Y - (if finger and finger.UserInputType == Enum.UserInputType.Touch then 34 else 14), 34, BLOCK - 14))
		local into = Column(to.X, module, ends)
		local was = over
		over = if below and not Taken(into, true) then into else nil
		if over and over ~= was then
			ui.Sound("Click", 1.7, 0.4)
			ui.Buzz("Tick")
		end
	end)

	for _, cable in cables do Draw(cable) end
	return {
		Key = function(key: string)
			if held then return end
			if not picked then low = false end
			if not box.Visible then
				box.Visible = true
				at = if picked then picked else Next(at, 1, false)
				return
			end
			if key == "Go" and low then
				local wire, into = picked :: number, at
				Join(wire, into)
				at = Next(wire, 1, false)
			elseif not low and (key == "Go" or key == "Down") then
				at = Next(at, 1, false)
				if picked ~= at then Pick(at) end
				at, low = Next(Column(cables[at].From, module, ends), 1, true), true
			elseif low and key == "Up" then
				at = picked :: number
				Drop()
			elseif key == "Left" or key == "Right" then
				local way = if key == "Right" then 1 else -1
				at = Next(at + way, way, low)
				ui.Sound("Click", 1.6, 0.4)
			end
		end,
		Step = function(t: number, dt: number)
			local aimed = if low and picked then at else over
			for i, cable in cables do
				local goal = cable.Rest
				if cable.Into then goal = Vector2.new(cable.Into.X, HOLE - 5)
				elseif i == picked then
					goal = if aimed then Vector2.new(stops[aimed].X, BLOCK - 14) elseif pull then pull else cable.Rest + Vector2.new(0, 10)
				end
				local off = goal - cable.At
				if off.Magnitude < 0.3 and cable.Speed.Magnitude < 4 then
					if cable.Still then continue end
					cable.At, cable.Speed, cable.Still = goal, Vector2.zero, true
				else
					cable.Still = false
					if i == picked or cable.Into or ui.Calm then
						cable.At += off * math.min(1, dt * 26)
						cable.Speed = Vector2.zero
					else
						local tick = math.min(dt, 1 / 30)
						cable.Speed += (off * 240 - cable.Speed * 13) * tick
						cable.At += cable.Speed * tick
					end
				end
				Draw(cable)
			end
			ring.Visible = picked ~= nil
			if picked then
				local tip = cables[picked].At
				ring.Position = UDim2.fromOffset(tip.X, tip.Y + 5)
			end
			local now = os.clock()
			for i, stop in stops do
				stop.Tag.BackgroundColor3 = if now < stop.Red then ui.Red elseif i == aimed then ui.Accent else PAPER
			end
			if box.Visible then
				local across = if low then module else each
				box.Position = UDim2.fromOffset((at - 1) * across + 2, if low then BLOCK - 1 else 22)
				box.Size = UDim2.fromOffset(across - 4, if low then ui.Size.Y - BLOCK - 1 else 98)
			end
		end,
	}
end
