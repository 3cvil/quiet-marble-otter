--!strict



local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Swipe"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local GamePicture = require(script.Parent.Parent:WaitForChild("GamePicture"))
local NailArt = require(script.Parent.Parent:WaitForChild("NailArt"))

local START, MARK, STOP = -158, 100, 158
local FASTEST = 620
local PUSH, EASE = 520, 1300
local LIGHTS = 11
local SIGHT = 0.2
local STILL = 0.12
local PAUSE = 0.45
local READ = 0.45
local FIRST, ON, OFF = 0.3, 0.42, 0.08
local KEYS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "?" }
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local DIM, GLASS, BEZEL, KEY = Color3.fromRGB(34, 38, 40), Color3.fromRGB(8, 20, 26), Color3.fromRGB(20, 21, 24), Color3.fromRGB(116, 121, 128)
local CARDS = { Color3.fromRGB(206, 164, 84), Color3.fromRGB(58, 92, 168), Color3.fromRGB(72, 74, 84), Color3.fromRGB(158, 40, 52), Color3.fromRGB(40, 128, 108) }

return function(ui: any)
	local Make, Shape, puzzle = ui.Make, NailArt.Shape, ui.Puzzle
	local way: number = puzzle.Way
	local face = Make("Frame", { Name = "Machine", Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })
	local picture = GamePicture.New(ui, face, { Unit = 0.05, Wide = ui.Size.X, Tall = ui.Size.Y, Ambient = Color3.fromRGB(92, 98, 108) })
	local Metal, Plastic = Enum.Material.Metal, Enum.Material.SmoothPlastic
	picture.Box(0, 0, -20, 500, 300, 20, { Color = Color3.fromRGB(112, 117, 124), Material = Metal })

	local swiping, typing = Make("Folder", { Parent = picture.World }), Make("Folder", { Parent = nil })
	local function Box(where: Instance, x: number, y: number, near: number, wide: number, tall: number, deep: number, colour: Color3, material: Enum.Material?): any
		return picture.Box(x, y, near, wide, tall, deep, { Color = colour, Material = material or Plastic, Parent = where })
	end

	local function Glass(where: Instance, parent: Instance, x: number, y: number, wide: number, tall: number): (any, TextLabel)
		Box(where, x, y, -8, wide + 18, tall + 18, 10, BEZEL)
		local glass = Shape(ui, parent, x, y, wide, tall, WHITE, 2, { Name = "Glass" })
		Make("UIGradient", { Rotation = 70, Color = ColorSequence.new(Color3.fromRGB(22, 44, 54), GLASS), Parent = glass })
		local words = ui.Label("", 24, { Name = "Word", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2, Parent = glass })
		return glass, words
	end


	local reader = Make("Frame", { Name = "Reader", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = face })
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			picture.Disc(x * 207, y * 109, -9, 9, 3, { Color = Color3.fromRGB(150, 154, 160) })
			picture.Box(x * 207, y * 109, -7.3, 6.5, 1.2, 0.6, { Color = BEZEL, Orientation = Vector3.new(0, 0, x * y * 40) })
		end
	end
	local _, word = Glass(swiping, reader, 0, -84, 190, 40)
	Box(swiping, 0, -36, -9, 2 * MARK + 40, 20, 4, BEZEL)
	local lights, glows = {}, {}
	for i = 1, LIGHTS do
		local x = way * MARK * (2 * (i - 1) / (LIGHTS - 1) - 1)
		glows[i] = GamePaint.Put(ui, reader, "Glow", x, -36, 32, 32, ui.Green, { ImageTransparency = 1 })
		lights[i] = Shape(ui, reader, x, -36, 9, 9, DIM, nil, { Name = "Light" .. i, ZIndex = 2 })
	end
	local function Light(i: number, colour: Color3?)
		lights[i].BackgroundColor3, glows[i].ImageColor3, glows[i].ImageTransparency = if colour then colour:Lerp(WHITE, 0.25) else DIM, colour or WHITE, if colour then 0.35 else 1
	end

	Box(swiping, 0, 50, -10, 428, 96, 4, BEZEL)
	Box(swiping, 0, 6, -2, 428, 14, 20, Color3.fromRGB(52, 55, 61))
	Box(swiping, 0, 90, 5, 428, 42, 22, Color3.fromRGB(128, 133, 140), Metal)
	Box(swiping, 0, 69.5, 6, 428, 2, 24, Color3.fromRGB(168, 172, 178), Metal)
	local plastic = Box(swiping, 0, 44, -5, 104, 66, 1.4, CARDS[puzzle.Look])
	plastic.Transparency = 1
	GamePaint.Stick(ui, plastic, "Card", Enum.NormalId.Back, { Color3 = CARDS[puzzle.Look]:Lerp(WHITE, 0.25) })
	local bits = { plastic, Box(swiping, 0, 0, -4, 16, 12, 1, Color3.fromRGB(198, 164, 92), Metal), Box(swiping, 0, 0, -3.4, 16, 0.6, 0.4, Color3.fromRGB(96, 74, 32)), Box(swiping, 0, 0, -3.4, 0.6, 12, 0.4, Color3.fromRGB(96, 74, 32)) }
	local card = Shape(ui, reader, way * START, 44, 104, 66, WHITE, 0, { Name = "Card", BackgroundTransparency = 1 })
	local function Follow()
		local x = card.Position.X.Offset
		for i, bit in bits do bit.Position = picture.Place(x - (if i == 1 then 0 else 32), if i == 1 then 44 else 38, ({ -5, -4, -3.4, -3.4 })[i] * picture.Unit) end
	end
	Follow()
	local marks = {}
	for i, x in { -MARK * way, MARK * way } do marks[i] = Shape(ui, reader, x, 78, 4, 12, ui.Amber, 1, { ZIndex = 2 }) end
	for i = -1, 1 do
		for _, side in { -1, 1 } do
			for n, colour in { WHITE, Color3.fromRGB(28, 30, 34) } do Shape(ui, reader, way * i * 24, 95 + side * 4 - n + 2, 13, 3, colour, nil, { Rotation = side * way * -45, BackgroundTransparency = if n == 1 then 0.6 else 0, ZIndex = n }) end
		end
	end


	local pad = Make("Frame", { Name = "Pad", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = face })
	local glass, number = Glass(typing, pad, -110, -32, 172, 128)
	number.TextSize = 76
	local dots = {}
	for i = 1, Rules.Long do
		dots[i] = Shape(ui, glass, (i - (Rules.Long + 1) / 2) * 34, 0, 14, 14, WHITE, nil, { Name = "Typed" .. i, BackgroundTransparency = 0.75, ZIndex = 2, Visible = false })
	end
	Box(typing, -110, 80, -6, 190, 38, 10, Color3.fromRGB(128, 133, 140), Metal)
	Box(typing, -110, 78, -1.5, 160, 9, 2, BLACK)
	local tray = Make("Folder", { Name = "Cash", Parent = nil })
	local notes = {}
	for i = 1, 3 do
		local note = picture.Box(-110, 0, 0, 132, 56, 0.5, { Color = WHITE, Transparency = 1, Parent = tray })
		GamePaint.Stick(ui, note, "Note", Enum.NormalId.Back, { Color3 = WHITE:Lerp(BLACK, (3 - i) * 0.14) })
		notes[i] = note
	end

	local function Out(i: number, out: number): CFrame return CFrame.new(picture.Place(-110 + (i - 2) * 5, 80 + out * 16, (out * 14 + i * 1.5) * picture.Unit)) * CFrame.Angles(math.rad(-62), 0, math.rad((i - 2) * 1.5)) end
	Box(typing, 118, 0, -9, 206, 234, 4, Color3.fromRGB(44, 47, 52))
	local buttons = {}
	for i, text in KEYS do
		local x, y = (i - 1) % 3, (i - 1) // 3
		local colour = if text == "C" then Color3.fromRGB(158, 106, 26) elseif text == "?" then Color3.fromRGB(38, 102, 72) else KEY
		local cap = Box(typing, x * 66 + 44, y * 57 - 86.5, -2, 58, 49, 12, colour, Metal)
		local button = Make("TextButton", { Name = "Key" .. text, Text = text, TextSize = 24, FontFace = word.FontFace, TextColor3 = if colour == KEY then Color3.fromRGB(16, 17, 20) else WHITE, AutoButtonColor = false, Selectable = false, Position = UDim2.fromOffset(232 + x * 66, 8 + y * 57), Size = UDim2.fromOffset(60, 51), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = pad })
		ui.Round(button, UDim.new(0, 3))
		buttons[i] = { Button = button, Line = ui.Line(button, WHITE, 3), Cap = cap, Colour = colour, Place = cap.Position }
		buttons[i].Line.Transparency = 1
	end
	local function Push(i: number, down: boolean)
		local key = buttons[i]
		key.Cap.Color = if down then key.Colour:Lerp(WHITE, 0.3) else key.Colour
		key.Cap.Position = if down then key.Place - Vector3.new(0, 0, 6 * picture.Unit) else key.Place
	end

	local at, speed, moved = START, 0, 0
	local begun: number?, grip, tried = nil, false, false
	local took, through = 0, 0
	local lit, typed = os.clock(), {} :: { number }
	local seeing: number?, ring, shown = nil, 5, false
	local pressed: { [number]: number } = {}

	local function Lay(to: number)
		at = math.clamp(to, START, STOP)
		card.Position = UDim2.new(0.5, way * at, 0.5, 44)
		for i, mark in marks do mark.BackgroundColor3 = if at >= (if i == 1 then -MARK else MARK) then ui.Green else ui.Amber end
	end
	local function Say(text: string, colour: Color3) word.Text, word.TextColor3 = text, colour end

	local function Return(text: string)
		Say(text, ui.Amber)
		ui.Sound("Clunk", 0.6)
		ui.Thud()
		begun, grip, speed, lit = nil, false, 0, os.clock()
		at = START
		for _, mark in marks do mark.BackgroundColor3 = ui.Amber end
		ui.Tween(card, 0.2, { Position = UDim2.new(0.5, way * START, 0.5, 44) })
	end
	local function Through(seconds: number)
		took = math.round(seconds * 1000)
		local off = Rules.Pull(puzzle, took)
		if off ~= 0 then
			Return(if off < 0 then "Too fast" else "Too slow")
			return
		end
		Say("OK", ui.Green)
		through, grip = os.clock(), false
		ui.Sound("Ping", 1.2)
		ui.Tap()
		ui.Tween(card, 0.15, { Position = UDim2.new(0.5, way * STOP, 0.5, 44) })
	end

	local function Slide(to: number)
		if through > 0 then return end
		local now, from = os.clock(), at
		local before = math.max(moved, now - STILL)
		Lay(to)
		moved, tried = now, true
		local function When(mark: number): number return before + (now - before) * (mark - from) / (at - from) end
		if at < -MARK then
			begun = nil
		elseif from < -MARK then
			begun = When(-MARK)
			lit = begun :: number
			ui.Sound("Click", 1.2)
		end
		if begun and from < MARK and at >= MARK then Through(When(MARK) - begun) end
	end

	ui.Drag(face, function()
		if through > 0 then return end
		grip, moved, speed = true, os.clock(), 0
		Lay(START)
		Say("", WHITE)
		begun = nil
	end, function(by: Vector2) if grip then Slide(START + by.X * way) end end, function()
		if grip and begun then Return("Too slow") elseif grip then
			grip = false
			Lay(START)
		end
	end)

	local function Dots(colour: Color3)
		for i, dot in dots do
			dot.Visible = seeing == nil
			dot.BackgroundColor3, dot.BackgroundTransparency = colour, if typed[i] then 0 else 0.75
		end
	end
	local function See()
		table.clear(typed)
		seeing = os.clock()
		number.Text, number.TextColor3 = "", WHITE
		Dots(WHITE)
	end
	local function Ring()
		shown = true
		for i, key in buttons do
			local on = i == ring
			key.Line.Transparency = if on then 0 else 1
		end
	end
	local function Type(i: number)
		if not pad.Visible or #typed >= Rules.Long then return end
		local text = KEYS[i]
		pressed[i] = os.clock()
		Push(i, true)
		ui.Tap()
		if text == "?" or text == "C" then
			ui.Sound("Click", 0.9)
			if text == "?" then See() elseif not seeing then
				table.clear(typed)
				Dots(WHITE)
			end
			return
		end
		if seeing then return end
		table.insert(typed, tonumber(text) :: number)
		ui.Sound("Click", 1 + #typed * 0.12)
		Dots(WHITE)
		if #typed < Rules.Long then return end
		for n, right in puzzle.Code do
			if typed[n] == right then continue end
			Dots(ui.Red)
			ui.Sound("Clunk", 0.5)
			ui.Thud()
			seeing = os.clock() + 0.35
			return
		end
		Dots(ui.Green)
		ui.Finish()
	end
	for i, key in buttons do ui.Pressed(key.Button, function() Type(i) end) end

	local function Move(key: string)
		if not pad.Visible then return end
		local x, y = (ring - 1) % 3, (ring - 1) // 3
		if key == "Left" then x -= 1 elseif key == "Right" then x += 1 elseif key == "Up" then y -= 1 elseif key == "Down" then y += 1 end
		ring = y % 4 * 3 + x % 3 + 1
		Ring()
	end

	local function Reading(now: number)
		if through > 0 then
			for i in lights do Light(i, ui.Green) end
			if now - through < READ then return end
			reader.Visible, pad.Visible = false, true
			ui.Say("Type")
			swiping.Parent, typing.Parent = nil, picture.World
			if ui.OnPad() then Ring() end
			See()
			return
		end
		local pace = puzzle.Pace / 1000
		if begun and now - begun > pace * (1 + Rules.Off) + SIGHT then
			Return("Too slow")
		elseif not grip then
			local stick, push = ui.Stick().X * way, ui.Held.Go or ui.Held[if way == 1 then "Right" else "Left"]
			local dt = math.min(now - moved, 0.1)
			if stick > 0 then speed = stick * FASTEST elseif push then speed += PUSH * dt else speed = math.max(speed - EASE * dt, 0) end
			if speed > 0 then
				Slide(at + speed * dt)
			else
				moved = now
				if at > START and not begun then Lay(math.max(at - 400 * dt, START)) end
			end
		end
		local run = (now - lit) / pace
		if run > 1 + PAUSE / pace and not begun then lit = now end
		for i in lights do Light(i, if run * (LIGHTS - 1) + 1 >= i then (if word.Text == "" then ui.Green else ui.Amber) else nil) end
	end

	return {
		Key = function(key: string)
			if key == "Go" and shown then Type(ring) else Move(key) end
		end,
		Flick = Move,
		Digit = function(n: number) Type(if n == 0 then 11 else n) end,

		Back = function(): boolean
			if #typed == 0 then return false end
			if not seeing then Type(10) end
			return true
		end,
		Step = function()
			local now = os.clock()
			for i, since in pressed do
				if now - since > 0.12 then
					Push(i, false)
					pressed[i] = nil
				end
			end
			if reader.Visible then
				Reading(now)
				Follow()
			elseif seeing then
				local since = now - seeing - FIRST
				if since < -FIRST then return end
				if #typed > 0 then See() end
				local i = since // (ON + OFF) + 1
				number.Text = if since >= 0 and since % (ON + OFF) < ON and puzzle.Code[i] then tostring(puzzle.Code[i]) else ""
				if i > Rules.Long then
					seeing = nil
					Dots(WHITE)
				end
			end
		end,

		Result = function(grade: number)
			if grade < 3 then
				glass.BackgroundColor3 = ui.Red
				return
			end
			tray.Parent = typing
			for i, note in notes do
				note.CFrame = Out(i, if ui.Calm then 1 else -0.6)
				if not ui.Calm then ui.Tween(note, 0.35, { CFrame = Out(i, 1) }, (3 - i) * 0.12) end
			end
		end,
		Answer = function(): { any }?
			if not tried then return nil end
			local answer = { took }
			for i = 1, Rules.Long do answer[i + 1] = typed[i] or Rules.None end
			return answer
		end,
	}
end
