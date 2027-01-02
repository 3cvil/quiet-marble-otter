--!strict


local StealArt = require(script.Parent.Parent:WaitForChild("StealArt"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Lift"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local GamePicture = require(script.Parent.Parent:WaitForChild("GamePicture"))
local Shape = StealArt.Shape

local PORCH = 312
local GAUGE, NOISE, LONG = 176, 124, 184
local HIGH = 74
local OUT = 0.3
local LIT = 1.6
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local WARM, NIGHT, MOON = Color3.fromRGB(255, 196, 120), Color3.fromRGB(82, 90, 110), Color3.fromRGB(150, 170, 208)
local DOORS = { Color3.fromRGB(96, 28, 28), Color3.fromRGB(30, 62, 58), Color3.fromRGB(38, 50, 82), Color3.fromRGB(84, 56, 34) }
local SIZES = { Small = { 58, 46 }, Heavy = { 88, 66 }, Long = { 124, 38 } } :: { [string]: { number } }

return function(ui: any)
	local puzzle = ui.Puzzle
	local s, holding, held = Rules.New(), false, {} :: { string }
	local spare, lit, ends = 0, 0, nil :: number?



	local back = Shape(ui, ui.Body, 0, 0, ui.Size.X, ui.Size.Y, Color3.fromRGB(16, 18, 22), 0, { Name = "Back", Active = true })
	local porch = Shape(ui, back, (PORCH - ui.Size.X) / 2, 0, PORCH, ui.Size.Y, BLACK, 0, { Name = "Porch", ClipsDescendants = true })
	local picture = GamePicture.New(ui, porch, { Unit = 0.05, Wide = PORCH, Tall = ui.Size.Y, Ambient = NIGHT, Light = MOON })
	local Plastic, Metal, Wood = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Wood
	local side = if puzzle.From == 1 then -1 else 1
	local TRIM, IRON = Color3.fromRGB(172, 170, 164), Color3.fromRGB(26, 27, 30)
	picture.Box(0, -20, -66, 420, 260, 8, { Color = Color3.fromRGB(112, 66, 54), Material = Enum.Material.Brick })

	local x0 = side * -58
	for _, way in { -1, 1 } do picture.Box(x0 + way * 56, -22, -57, 12, 180, 12, { Color = TRIM, Material = Wood }) end
	picture.Box(x0, -112, -57, 124, 14, 14, { Color = TRIM, Material = Wood })
	local paint = DOORS[puzzle.Look]
	picture.Box(x0, -18, -62, 102, 176, 4, { Color = paint:Lerp(BLACK, 0.35), Material = Wood })
	for _, way in { -1, 0, 1 } do picture.Box(x0 + way * 43, -18, -58, if way == 0 then 14 else 16, 176, 6, { Color = paint, Material = Wood }) end
	for _, y in { -96, -8, 62 } do picture.Box(x0, y, -58, 102, if y < 0 then 20 else 18, 6, { Color = paint, Material = Wood }) end
	for _, way in { -1, 1 } do
		for _, at in { { -52, 54 }, { 28, 40 } } do picture.Box(x0 + way * 21, at[1], -59, 18, at[2], 4, { Color = paint:Lerp(WHITE, 0.05), Material = Wood }) end
	end
	picture.Disc(x0 + side * 42, 2, -53, 16, 3, { Color = Color3.fromRGB(168, 138, 80) })
	picture.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 12 * picture.Unit, Position = picture.Place(x0 + side * 42, 2, -46 * picture.Unit), Color = Color3.fromRGB(190, 156, 90), Material = Metal })
	picture.Disc(x0 + side * 42, -22, -53, 10, 5, { Color = Color3.fromRGB(168, 138, 80) })
	picture.Box(x0, 66, -53, 100, 14, 2, { Color = Color3.fromRGB(150, 124, 74), Material = Metal })

	picture.Part({ Size = Vector3.new(420, 8, 130) * picture.Unit, Position = Vector3.new(0, -80, 0) * picture.Unit, Color = Color3.fromRGB(116, 84, 60), Material = Enum.Material.WoodPlanks })
	picture.Part({ Size = Vector3.new(420, 60, 110) * picture.Unit, Position = Vector3.new(0, -114, 2) * picture.Unit, Color = Color3.fromRGB(70, 68, 66), Material = Enum.Material.Concrete })
	picture.Part({ Size = Vector3.new(150, 2, 62) * picture.Unit, Position = Vector3.new(side * -44, -75, 14) * picture.Unit, Color = Color3.fromRGB(72, 60, 46), Material = Enum.Material.Fabric })

	local lampX, lampY = side * 34, -66
	picture.Box(lampX, lampY - 4, -58, 14, 40, 6, { Color = IRON, Material = Metal })
	picture.Box(lampX, lampY - 21, -44, 26, 5, 26, { Color = IRON, Material = Metal })
	picture.Box(lampX, lampY + 17, -44, 20, 4, 20, { Color = IRON, Material = Metal })
	for _, way in { -1, 1 } do picture.Box(lampX + way * 10, lampY - 2, -34, 2, 36, 2, { Color = IRON, Material = Metal }) end
	local lamp = picture.Box(lampX, lampY - 2, -44, 17, 34, 17, { Color = Color3.fromRGB(96, 96, 92), Material = Plastic })
	local glow = {}
	for i, size in { 330, 150, 60 } do glow[i] = GamePaint.Put(ui, porch, "Glow", lampX, lampY, size, size, WARM, { Name = "Glow" .. i, ImageColor3 = if i == 3 then WHITE else WARM, ImageTransparency = 1, ZIndex = 3 }) end


	local beam = GamePaint.Put(ui, porch, "Glow", 0, 0, 230, 420, WHITE, { Name = "Beam", Rotation = 14, ImageColor3 = Color3.fromRGB(226, 236, 255), ImageTransparency = 1, ZIndex = 9 })



	local size = SIZES[puzzle.Size]
	local parcelX, wide, tall = side * -40, size[1], size[2]
	local parcel: { { any } } = {}
	local function Piece(x: number, y: number, near: number, w: number, t: number, deep: number, colour: Color3, material: Enum.Material?): any
		local piece = picture.Box(0, 0, 0, w, t, deep, { Color = colour, Material = material or Plastic })
		table.insert(parcel, { piece, CFrame.new(Vector3.new(x, -y, near) * picture.Unit) })
		return piece
	end
	local DEEP = 44
	local box = Piece(0, 0, 0, wide, tall, DEEP, Color3.fromRGB(158, 118, 76), Enum.Material.Cardboard)
	GamePaint.Stick(ui, box, "Kraft", Enum.NormalId.Back, { Color3 = Color3.fromRGB(255, 246, 236) })
	Piece(0, 0, 0, 10, tall + 0.6, DEEP + 0.8, Color3.fromRGB(196, 168, 122))
	Piece(wide * 0.28, -tall * 0.06, DEEP / 2 + 0.5, 25, 19, 0.6, Color3.fromRGB(222, 220, 214))
	for i = 0, 6 do Piece(wide * 0.28 - 9 + i * 2.9, -tall * 0.06 + 4, DEEP / 2 + 1, if i % 3 == 0 then 1.8 else 1, 7, 0.4, IRON) end
	for i = 0, 1 do Piece(wide * 0.28 - 3, -tall * 0.06 - 6 + i * 4, DEEP / 2 + 1, 13, 1.3, 0.4, Color3.fromRGB(90, 90, 92)) end
	local ground = picture.Part({ Name = "Shade", Transparency = 1, Size = Vector3.new(wide + 26, 1, DEEP + 34) * picture.Unit, Position = Vector3.new(parcelX, -73.4, 16) * picture.Unit })
	local under = GamePaint.Stick(ui, ground, "Shade", Enum.NormalId.Top, {})



	local function Gauge(x: number, wide: number): any
		local gauge = Shape(ui, back, x, -10, wide, LONG + 12, Color3.fromRGB(30, 33, 39), 4)
		ui.Line(gauge, WHITE, 1).Transparency = 0.85
		return gauge
	end
	local grip, kind = Gauge(GAUGE, 56), Rules.Kinds[puzzle.Size]
	local band = Shape(ui, grip, 0, 0, 48, kind.Half * 2 * LONG, ui.Green, 3, { Name = "Band", BackgroundTransparency = 0.35 })
	local bar = Shape(ui, grip, 0, 0, 62, 6, WHITE, 2, { Name = "Bar", ZIndex = 4 })
	ui.Line(bar, BLACK, 1.5).Transparency = 0.4
	local noise = Gauge(NOISE, 22)
	local loud = Shape(ui, noise, 0, 0, 14, 10, ui.Green, 2, { Name = "Loud", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4) })
	for text, x in { Noise = NOISE, Grip = GAUGE } :: { [string]: number } do
		ui.Label(text, 14, { Name = text, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, 106), Size = UDim2.fromOffset(52, 18), TextXAlignment = Enum.TextXAlignment.Center, Parent = back })
	end
	local Say = StealArt.Word(ui, (PORCH - ui.Size.X) / 2)

	local function Up(share: number): number return LONG / 2 - share * LONG end
	local function Draw()
		local middle = Rules.Middle(puzzle, s.Tick)
		StealArt.Move(band, 0, Up(middle))
		StealArt.Move(bar, 0, Up(s.Grip))
		band.BackgroundColor3 = if s.Inside then ui.Green else ui.Amber
		loud.Size = UDim2.fromOffset(14, math.max(s.Noise * (LONG + 4), 1))
		loud.BackgroundColor3 = if s.Noise > 0.7 then ui.Red elseif s.Noise > 0.35 then ui.Amber else ui.Green
		local car = Rules.Passing(puzzle, s.Tick)
		loud.BackgroundTransparency = if car then 0.6 else 0
		beam.ImageTransparency = if car then 0.5 else 1
		if car then StealArt.Move(beam, if ui.Calm then 0 else (car - 0.5) * 460 * side, 0) end
		local turn = if ui.Calm or not s.Began then 0 else math.clamp((s.Grip - middle) * 26, -9, 9) * math.min((s.Tick - s.Began) / 12, 1)
		local at = CFrame.new(Vector3.new(parcelX, tall / 2 - 74 + s.Done * HIGH, 16) * picture.Unit) * CFrame.Angles(0, math.rad(side * -14), math.rad(-turn))
		for _, piece in parcel do piece[1].CFrame = at * piece[2] end
		under.Transparency = 0.15 + s.Done * 0.5
		local on = math.clamp(lit / 0.5, 0, 1)
		for i, ball in glow do ball.ImageTransparency = 1 - on * (if i == 1 then 0.35 elseif i == 2 then 0.6 else 0.95) end
		lamp.Color = if on > 0 then Color3.fromRGB(255, 232, 190) else Color3.fromRGB(96, 96, 92)
		picture.Frame.Ambient = NIGHT:Lerp(Color3.fromRGB(150, 122, 92), on * 0.8)
		picture.Frame.LightColor = MOON:Lerp(WARM, on * 0.8):Lerp(Color3.fromRGB(230, 238, 255), if car then math.sin(car * math.pi) * 0.5 else 0)
	end
	Draw()

	local pressed = false
	ui.Drag(back, function() pressed = true end, function() end, function() pressed = false end)

	return {
		Key = function() end,
		Step = function(dt: number)
			lit = math.max(lit - dt, 0)
			if ends then
				ends -= dt
				if ends <= 0 then ui.Finish() end
				Draw()
				return
			end
			spare += dt
			while spare >= 1 / Rules.Rate and not Rules.Over(s) do
				spare -= 1 / Rules.Rate
				local want = pressed or ui.Held.Go ~= nil or ui.Held.Up ~= nil
				if want ~= holding then
					holding = want
					ui.Sound("Click", if want then 1.1 else 0.8)
				end
				table.insert(held, if holding then "1" else "0")
				Rules.Step(puzzle, s, holding)
				if s.Loud then
					lit = LIT
					ui.Slip()
					ui.Thud()
					Say("Loud", ui.Red)
				end
			end
			if s.Done >= 1 then
				ends = OUT
				ui.Sound("Ping", 1.2)
				ui.Tap()
			end
			Draw()
		end,
		Answer = function(): { any }? return if s.Began then { table.concat(held) } else nil end,
	}
end
