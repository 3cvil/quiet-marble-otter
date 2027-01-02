--!strict


local StealArt = require(script.Parent.Parent:WaitForChild("StealArt"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Lock"))
local GamePicture = require(script.Parent.Parent:WaitForChild("GamePicture"))
local Shape = StealArt.Shape

local MIDDLE, WIDE, TALL, GAP = -58, 312, 220, 60
local LINE, FOOT = -6, 76
local DRIVER = 30
local KEYWAY = 92
local BORE, DEEP = 30, -0.9
local FACE = 160
local OUT = 0.45
local SHAKES = 1.5
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local CASE, BRASS, PLUG, STEEL, GOLD, RUST = Color3.fromRGB(112, 116, 122), Color3.fromRGB(166, 134, 78), Color3.fromRGB(142, 112, 62), Color3.fromRGB(172, 176, 184), Color3.fromRGB(214, 166, 70), Color3.fromRGB(168, 96, 62)

type Drawn = { Info: Rules.Pin, X: number, Key: (number, number) -> (), Bead: any, Bands: { { any } }, Coils: { any }, High: number }

return function(ui: any)
	local puzzle, now = ui.Puzzle, 0
	local lifts: { { number } } = {}
	local set: { [number]: number } = {}
	local rest, ends = 0, nil :: number?



	local door = Shape(ui, ui.Body, 0, 0, ui.Size.X, ui.Size.Y, BLACK, 6, { Name = "Door", ClipsDescendants = true })
	local picture = GamePicture.New(ui, door, { Unit = 0.05, Wide = ui.Size.X, Tall = ui.Size.Y })
	local Metal = Enum.Material.Metal
	picture.Box(0, 0, -70, 520, 300, 20, { Color = Color3.fromRGB(70, 47, 33), Material = Enum.Material.Wood })
	picture.Box(FACE + 2, 0, -56, 104, 226, 8, { Color = Color3.fromRGB(120, 116, 108), Material = Metal })
	for _, y in { -102, 102 } do
		picture.Disc(FACE + 2, y, -51, 9, 4, { Color = Color3.fromRGB(150, 146, 138) })
		picture.Box(FACE + 2, y, -48.5, 7, 1.2, 1, { Color = Color3.fromRGB(40, 38, 36) })
	end


	local body = Shape(ui, door, MIDDLE, 0, WIDE, TALL, BLACK, 0, { Name = "Lock", BackgroundTransparency = 1 })
	local count = #puzzle.Pins
	local top, keyTop, keyFoot = -TALL / 2, KEYWAY - 12, KEYWAY + 12
	picture.Box(MIDDLE, 0, -44, WIDE, TALL, 12, { Color = CASE:Lerp(BLACK, 0.45), Material = Metal })
	picture.Box(MIDDLE, 0, -37.5, WIDE - 10, TALL - 10, 1, { Color = Color3.fromRGB(30, 22, 15) })
	local function Solid(x: number, from: number, to: number, wide: number, colour: Color3) picture.Box(MIDDLE + x, (from + to) / 2, -19, wide, to - from, 38, { Color = colour, Material = Metal }) end
	Solid(0, top, -100, WIDE, CASE)
	Solid(0, keyFoot, TALL / 2, WIDE, CASE)
	for i = 0, count do
		local left = if i == 0 then -WIDE / 2 else (i - (count + 1) / 2) * GAP + BORE / 2
		local right = if i == count then WIDE / 2 else (i + 1 - (count + 1) / 2) * GAP - BORE / 2
		Solid((left + right) / 2, -100, LINE - 1.2, right - left, CASE)
		Solid((left + right) / 2, LINE + 1.2, keyTop, right - left, PLUG)
	end
	picture.Box(MIDDLE, LINE, -30, WIDE - 4, 3, 14, { Color = Color3.fromRGB(24, 18, 12) })


	local function Round(x: number, thick: number, colour: Color3, material: Enum.Material?): (number, number) -> ()
		local part: any = picture.Rod(nil, Vector3.zero, Vector3.yAxis, thick, { Color = colour, Material = material or Metal })
		return function(from: number, to: number) picture.Rod(part, picture.Place(MIDDLE + x, from, DEEP), picture.Place(MIDDLE + x, to, DEEP), thick) end
	end
	local pins: { Drawn } = {}
	for i, info in puzzle.Pins do
		local x, loose = (i - (count + 1) / 2) * GAP, info.Kind == "Loose"
		local bands: { { any } } = {}
		local steel, metal = if loose then RUST else STEEL, if loose then Enum.Material.CorrodedMetal else Metal
		if info.Kind == "Stiff" then
			for n = 0, 4 do
				table.insert(bands, { Round(x, 24, steel), n * 6, n * 6 + 3.6 })
				table.insert(bands, { Round(x, 17, steel:Lerp(BLACK, 0.35)), n * 6 + 3.6, n * 6 + 6 })
			end
		elseif info.Kind == "Catch" then
			bands = { { Round(x, 24, steel), 0, 7 }, { Round(x, 12, steel:Lerp(BLACK, 0.2)), 7, DRIVER - 7 }, { Round(x, 24, steel), DRIVER - 7, DRIVER } }
		else
			bands = { { Round(x, 24, steel, metal), 0, DRIVER } }
		end
		local coils = {}
		for n = 1, if loose then 4 else 7 do coils[n] = picture.Part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(if loose then 1.8 else 2.6, 20, 20) * picture.Unit, Color = if loose then RUST else Color3.fromRGB(176, 180, 186), Material = metal }) end
		pins[i] = { Info = info, X = x, Key = Round(x, 24, GOLD), Bead = picture.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 24 * picture.Unit, Color = GOLD, Material = Metal }), Bands = bands, Coils = coils, High = 0 }
	end
	local line = Shape(ui, body, 0, LINE, WIDE - 4, 1.5, WHITE, 0, { Name = "Line", ZIndex = 7, BackgroundTransparency = 0.45 })
	local marks = {}
	for i, pin in pins do marks[i] = Shape(ui, body, pin.X, LINE, BORE, 3, ui.Green, 0, { Name = "Mark" .. i, ZIndex = 8, Visible = false }) end


	picture.Disc(FACE, -44, -44, 92, 18, { Color = BRASS })
	picture.Disc(FACE, -44, -37, 68, 12, { Color = BRASS:Lerp(BLACK, 0.5) })
	local front, faces = CFrame.new(picture.Place(FACE, -44, -31 * picture.Unit)), {}
	for _, piece in { { 62, 6, 0, 0, 0 }, { 15, 1, 0, -8, 3 } } do
		table.insert(faces, { picture.Disc(FACE, -44, 0, piece[1], piece[2], { Color = if piece[1] > 20 then PLUG else Color3.fromRGB(16, 12, 9) }), CFrame.new(0, -piece[4] * picture.Unit, piece[5] * picture.Unit) * CFrame.Angles(0, math.rad(-90), 0) })
	end
	table.insert(faces, { picture.Box(FACE, -44, 0, 7, 28, 1, { Color = Color3.fromRGB(16, 12, 9) }), CFrame.new(0, -7 * picture.Unit, 3 * picture.Unit) })
	picture.Disc(FACE, 58, -44, 66, 16, { Color = BRASS })
	picture.Disc(FACE, 58, -30, 26, 30, { Color = PLUG })
	picture.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 58 * picture.Unit, Position = picture.Place(FACE, 58, 0), Color = BRASS, Material = Metal })


	local shaft = picture.Rod(nil, Vector3.zero, Vector3.xAxis, 5, { Color = STEEL })
	local tip = picture.Rod(nil, Vector3.zero, Vector3.yAxis, 5, { Color = STEEL })
	local bend = picture.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 5 * picture.Unit, Color = STEEL, Material = Metal })
	local handle = picture.Rod(nil, Vector3.zero, Vector3.xAxis, 12, { Color = Color3.fromRGB(28, 29, 32), Material = Enum.Material.Rubber })



	local on = (count + 1) // 2
	local pickX = pins[on].X
	local hold: { Pin: number, From: number }? = nil
	local ring = Shape(ui, body, 0, -10, 46, 196, WHITE, 10, { Name = "Ring", BackgroundTransparency = 1, ZIndex = 9, Visible = ui.OnPad() })
	ui.Line(ring, WHITE, 3)

	local goal, turn = 0, 0
	local function Draw(i: number)
		local pin = pins[i]
		local shake = 0
		local since = set[i]
		if since and pin.Info.Kind == "Loose" and now - since > Rules.Keep - SHAKES and not ui.Calm then shake = math.sin(now * 60) * 1.5 end
		pin.Key(LINE + pin.Info.Line - pin.High, FOOT - 11 - pin.High)
		pin.Bead.Position = picture.Place(MIDDLE + pin.X, FOOT - 12 - pin.High, DEEP)

		local foot = (if since then LINE - 1 else LINE + pin.Info.Line - pin.High) + shake
		for _, band in pin.Bands do band[1](foot - band[3], foot - band[2]) end
		local high, low = -98, foot - DRIVER
		for n, coil in pin.Coils do
			coil.CFrame = CFrame.new(picture.Place(MIDDLE + pin.X, high + (low - high) * (n - 0.5) / #pin.Coils, DEEP)) * CFrame.Angles(0, 0, math.rad(90 + (if n % 2 == 0 then 9 else -9)))
		end
		marks[i].Visible = since ~= nil
		marks[i].BackgroundColor3 = if shake ~= 0 or since and pin.Info.Kind == "Loose" and now - since > Rules.Keep - SHAKES then ui.Amber else ui.Green
	end
	local function Turned()
		local up = 0
		for _ in set do up += 1 end
		goal = if up == count then 90 else up * 6
	end

	local function Lift(i: number)
		on = i
		if hold or ends or now < rest or set[i] or #lifts >= Rules.Most then return end
		hold = { Pin = i, From = now }
		ui.Sound("Click", 0.8)
	end
	local function Drop()
		if not hold then return end
		local i, from = hold.Pin, hold.From
		hold = nil
		if now - from < Rules.Touch then return end
		table.insert(lifts, { i, from, now })
		Rules.Loosen(puzzle, set, now)
		if Rules.Sets(pins[i].Info, now - from) then
			set[i] = now
			ui.Sound("Clunk", 1.1 + i * 0.07)
			ui.Tap()
			Turned()
			if Rules.Open(puzzle, set) then
				ends = now + OUT
				line.BackgroundColor3 = ui.Green
				ui.Sound("Clunk", 0.55)
				ui.Sound("Ping", 1.2)
			end
		else
			rest = now + Rules.Drop
			ui.Sound("Clunk", 0.5)
			ui.Thud()
		end
	end

	local touching = false
	for i, pin in pins do
		local hit = ui.Make("TextButton", { Name = "Pin" .. i, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, pin.X, 0.5, 0), Size = UDim2.fromOffset(GAP, TALL), BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false, ZIndex = 12, Parent = body })
		ui.Drag(hit, function()
			ring.Visible, touching = false, true
			Lift(i)
		end, function() end, function()
			touching = false
			Drop()
		end)
	end
	local function Turn(key: string)
		if not ring.Visible then
			ring.Visible = true
		elseif not hold and (key == "Left" or key == "Right") then
			on = (on - 1 + (if key == "Left" then -1 else 1)) % count + 1
		end
	end

	return {
		Key = function(key: string)
			if key ~= "Go" and key ~= "Up" then Turn(key) elseif ring.Visible then Lift(on) else ring.Visible = true end
		end,
		Flick = function(key: string) if key ~= "Up" then Turn(key) end end,
		Step = function(dt: number)
			now += dt
			for i, since in table.clone(set) do
				if not ends and pins[i].Info.Kind == "Loose" and now - since >= Rules.Keep then
					Rules.Loosen(puzzle, set, now)
					ui.Sound("Clunk", 0.6)
					Turned()
				end
			end
			if hold and not touching and not ui.Held.Go and not ui.Held.Up then Drop() end
			for i, pin in pins do
				pin.High = if hold and hold.Pin == i then Rules.Height(pin.Info, now - hold.From) else math.max(pin.High - dt * 260, 0)
				Draw(i)
			end
			local at = pins[on]
			pickX += (at.X - pickX) * math.min(dt * 18, 1)
			local x, under = MIDDLE + pickX, FOOT + 4 - (if hold then at.High else 0)
			local right = MIDDLE + WIDE / 2 + 14
			local low, corner = KEYWAY + 2, picture.Place(x, KEYWAY + 2, DEEP)
			picture.Rod(shaft, corner, picture.Place(right, low - 2, 0), 5)
			picture.Rod(handle, picture.Place(right, low - 2, 0), picture.Place(ui.Size.X / 2 + 30, low - 8, 0.6), 12)
			picture.Rod(tip, corner, picture.Place(x - 2, under, DEEP), 5)
			bend.Position = corner
			turn += (goal - turn) * math.min(dt * 14, 1)
			for _, face in faces do face[1].CFrame = front * CFrame.Angles(0, 0, math.rad(-turn)) * face[2] end
			ring.Position = UDim2.new(0.5, at.X, 0.5, -10)
			if ends and now >= ends then ui.Finish() end
		end,
		Answer = function(): { any }? return if #lifts > 0 then lifts else nil end,
	}
end
