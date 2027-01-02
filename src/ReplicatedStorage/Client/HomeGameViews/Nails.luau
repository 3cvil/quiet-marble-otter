--!strict


local GameCanvas = require(script.Parent.Parent:WaitForChild("GameCanvas"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local NailArt = require(script.Parent.Parent:WaitForChild("NailArt"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Nails"))

local SIDE = 100
local REST, PAUSE = 0.6, 0.22
local HELD_SPEED, STICK_SPEED, SETTLE = 170, 220, 0.12
local FAINT = 0.85
local LIFT = 34
local WHITE, BLACK, DARK = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB(24, 25, 28)
local WAYS = { Left = Vector2.new(-1, 0), Right = Vector2.new(1, 0), Up = Vector2.new(0, -1), Down = Vector2.new(0, 1) }
local UNDER: { [string]: string } = { Mix = "Dish", Paint = "Block", Line = "Block", Gems = "Block" }
local WORDS = { "Poor", "Good", "Perfect" }


type Play = { Answer: () -> { number }, Step: ((number) -> ())?, Key: ((string) -> ())?, Press: (() -> ())?, Down: ((Vector2) -> ())?, Drag: ((Vector2, Vector2) -> ())?, Up: (() -> ())? }

return function(ui: any)
	local Make, Shape, puzzle = ui.Make, NailArt.Shape, ui.Puzzle
	local look = puzzle.Look
	local base, accent = NailArt.Colour(look.Base), NailArt.Colour(look.Accent)



	local desk = Make("Frame", { Name = "Desk", Active = true, Size = UDim2.fromOffset(Rules.Table[1], Rules.Table[2]), BackgroundColor3 = Color3.fromRGB(50, 52, 56), BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })

	local grounds: { [string]: any } = {}
	local function Under(step: any): string return if step then UNDER[step.Kind] or "Stand" else "Stand" end
	local function Ground(kind: string) for name, ground in grounds do ground.Visible = name == kind end end
	local function Prepare(i: number)
		local step = puzzle.Steps[i]
		local kind = Under(step)
		if not grounds[kind] then
			local ground = Make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = i == 1, ZIndex = 0, Parent = desk })
			grounds[kind] = ground
			local canvas = GameCanvas.New(Rules.Table[1], Rules.Table[2], 1.2, BLACK)
			NailArt.Ground(canvas, kind, puzzle.Desk)
			canvas.Show(ground, function() if step then Prepare(i + 1) end end)
		elseif step then
			Prepare(i + 1)
		end
	end
	Prepare(1)
	local card = Make("Frame", { Name = "Card", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(SIDE, 122), BackgroundColor3 = Color3.fromRGB(38, 40, 44), BorderSizePixel = 0, Parent = ui.Body })
	ui.Round(card, UDim.new(0, 8))
	local wanted = NailArt.Nail(ui, card, 0, 0, 0, 58, 90, 25)
	local word = ui.Label("", 20, { Name = "Step", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 128), Size = UDim2.fromOffset(SIDE, 28), TextXAlignment = Enum.TextXAlignment.Center, Parent = ui.Body })
	local pips = {}
	for i = 1, #puzzle.Steps do
		pips[i] = Shape(ui, ui.Body, 0, 0, 14, 20, WHITE, 6, { Name = "Pip" .. i, Position = UDim2.new(1, (i - 2) * 22 - SIDE / 2, 0, 172), BackgroundTransparency = 0.8 })
		ui.Line(pips[i], WHITE, 1.5).Transparency = 1
	end
	local button = Make("TextButton", { Name = "Button", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(SIDE, 48), BackgroundColor3 = WHITE, BorderSizePixel = 0, AutoButtonColor = false, Selectable = false, Visible = false,
		Text = "", TextSize = 18, TextColor3 = BLACK, FontFace = Font.new("rbxassetid://16658237174", Enum.FontWeight.Bold), Parent = ui.Body })
	ui.Round(button, UDim.new(0, 6))
	local said = ui.Label("", 20, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(104, 28), BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 30, Parent = desk })
	ui.Round(said)

	local answers: { { number } } = {}
	local at, rest, touched = 0, 0, false
	local scene: any, play: Play = nil, nil :: any
	local Finished: () -> ()
	local function Playing(): boolean return rest <= 0 and at <= #puzzle.Steps end

	local function Set(painted: boolean): { NailArt.Nail }
		local nails = NailArt.Set(ui, scene)
		if painted then for _, nail in nails do nail.Paint(base, look, true) end end
		return nails
	end

	local function Ring(): (number) -> ()
		local ring = Shape(ui, scene, 0, 0, 10, 10, WHITE, 20, { Name = "Turn", BackgroundTransparency = 1, ZIndex = 12 })
		ui.Line(ring, WHITE, 2)
		return function(i: number)
			local nail = Rules.Hand[i]
			ring.Visible = nail ~= nil
			if nail then ring.Position, ring.Size, ring.Rotation = UDim2.new(0.5, nail[1], 0.5, nail[2]), UDim2.fromOffset(nail[4] + 12, nail[5] + 12), nail[3] end
		end
	end

	local function Good(pitch: number)
		ui.Sound("Click", pitch)
		ui.Tap()
	end
	local function Bad()
		ui.Sound("Clunk", 0.5)
		ui.Thud()
	end

	local function Button(text: string?) button.Text, button.Visible = text or "", text ~= nil end

	local function Steer(dt: number): Vector2
		local by = Vector2.zero
		for key, since in ui.Held do
			if WAYS[key] and os.clock() - since > SETTLE then by += WAYS[key] * HELD_SPEED end
		end
		local stick = ui.Stick()
		return (by + stick * stick.Magnitude * STICK_SPEED) * dt
	end
	local function OnTable(to: Vector2): Vector2
		local x, y = Rules.Table[1] / 2, Rules.Table[2] / 2
		return Vector2.new(math.round(math.clamp(to.X, -x, x)), math.round(math.clamp(to.Y, -y, y)))
	end




	local function Strip(step: any): ((number) -> (), any)
		local long = 296
		local strip = Shape(ui, scene, 0, 98, long + 14, 30, DARK, nil, { Name = "Strip", BackgroundTransparency = 0.1, ZIndex = 10 })
		ui.Line(strip, WHITE, 1.2).Transparency = 0.7
		local edge = Shape(ui, strip, 0, 0, 10, 22, ui.Amber, 6, { BackgroundTransparency = 0.45 })
		local right = Shape(ui, strip, 0, 0, 10, 22, ui.Green, 6)
		return function(i: number)
			local x = (step.Spots[i] - 0.5) * long
			edge.Position, edge.Size = UDim2.new(0.5, x, 0.5, 0), UDim2.fromOffset(step.Wide * 3.4 * long, 22)
			right.Position, right.Size = UDim2.new(0.5, x, 0.5, 0), UDim2.fromOffset(step.Wide * 2 * long, 22)
		end, strip
	end

	local function Stops(step: any, back: boolean, move: (number, number) -> (), stopped: (number, number) -> (), ready: (number) -> ()): Play
		local answer: { number }, along, pause, i = {}, 0, 0, 1
		ready(1)
		local function Place(): number return if back then math.clamp(1 - math.abs(along % 2 - 1), 0, 1) else math.min(along, 1) end
		local function Press()
			if pause > 0 or i > #step.Spots then return end
			local place = Place()
			answer[i] = place
			local fits = math.clamp((step.Wide * 2.6 - math.abs(place - step.Spots[i])) / (step.Wide * 1.6), 0, 1)
			if fits > 0 then Good(1 + i * 0.08 + (if fits >= 1 then 0.2 else 0)) else Bad() end
			stopped(i, fits)
			i += 1
			pause = PAUSE
			if i > #step.Spots then Finished() end
		end
		return {
			Press = Press,
			Step = function(dt: number)
				if pause > 0 then
					pause -= dt
					if pause > 0 or i > #step.Spots then return end
					along = 0
					ready(i)
				end
				along += dt * step.Paces[i]
				move(i, Place())
				if not back and along >= 1 then Press() end
			end,
			Answer = function(): { number } return answer end,
		}
	end

	local STEPS: { [string]: (any) -> Play } = {}

	function STEPS.File(step: any): Play
		local nails, Turn = Set(false), Ring()
		local rough = {}
		for i, nail in nails do
			rough[i] = {}
			for bit = 1, 4 do
				rough[i][bit] = Shape(ui, nail.Rim, (bit - 2.5) * 6.4, -Rules.Hand[i][5] / 2 + (if bit % 2 == 0 then 0 else 1.6), 6.6, 6.6, NailArt.Tip:Lerp(BLACK, 0.12), 1, { Rotation = 45 + bit * 11, ZIndex = 0 })
			end
		end
		local Zone, strip = Strip(step)
		local file = Shape(ui, strip, 0, 0, 17, 42, Color3.fromRGB(92, 94, 100), 8, { Name = "File", ZIndex = 3 })
		Shape(ui, file, 2, 3, 19, 44, BLACK, 9, { BackgroundTransparency = 0.6, ZIndex = 0 })
		Shape(ui, file, 0, 0, 3, 42, Color3.fromRGB(206, 206, 200), 0)
		Button("Stop")
		return Stops(step, true, function(_, place: number)
			file.Position = UDim2.new(0.5, (place - 0.5) * 296, 0.5, 0)
		end, function(i: number, fits: number)
			for bit, part in rough[i] do
				if fits >= 1 or (fits > 0 and bit % 2 == 0) then
					if ui.Calm then part.Visible = false else ui.Tween(part, 0.3, { Position = part.Position + UDim2.fromOffset((bit - 2.5) * 9, -22), BackgroundTransparency = 1 }) end
				end
			end
			if fits > 0 then nails[i].Sweep() end
		end, function(i: number)
			Zone(i)
			Turn(i)
		end)
	end

	function STEPS.Dry(step: any): Play
		local nails = Set(true)
		local glow = Shape(ui, scene, 0, -58, 330, 126, Color3.fromRGB(112, 84, 255), 0, { Name = "Glow", ZIndex = 8 })
		Make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }), Parent = glow })
		local lamp = Shape(ui, scene, 0, -112, 300, 34, Color3.fromRGB(44, 46, 51), 10, { Name = "Lamp", ZIndex = 9 })
		Make("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(110, 110, 116)), Parent = lamp })
		for i = -4, 4 do
			Shape(ui, lamp, i * 30, 11, 7, 5, Color3.fromRGB(214, 200, 255), 2, { ZIndex = 3 })
			GamePaint.Put(ui, lamp, "Glow", i * 30, 12, 34, 26, Color3.fromRGB(128, 96, 255), { ImageColor3 = Color3.fromRGB(128, 96, 255), ZIndex = 2 })
		end
		local Zone, strip = Strip(step)
		local mark = Shape(ui, strip, 0, 0, 8, 38, WHITE, 4, { Name = "Mark", ZIndex = 3 })
		ui.Line(mark, BLACK, 1.5)
		Button("Out")
		return Stops(step, false, function(_, place: number)
			mark.Position = UDim2.new(0.5, (place - 0.5) * 296, 0.5, 0)
			glow.BackgroundTransparency = 0.5 - place * 0.4
		end, function(_, fits: number)
			glow.BackgroundTransparency = 0.8
			if fits > 0 then for _, nail in nails do nail.Sweep() end end
		end, Zone)
	end




	local function Row(count: number, wide: number, tall: number, draw: (any, number) -> (), pick: (number) -> ()): (string) -> ()
		local on, used = 1, ui.OnPad()
		local edges = {}
		local function Picked(i: number)
			if not Playing() then return end
			touched = true
			pick(i)
		end
		local function Mark() for i, edge in edges do edge.Transparency = if used and i == on then 0 else 1 end end
		for i = 1, count do
			local tile = Make("TextButton", { Name = "Tile" .. i, Text = "", AutoButtonColor = false, Selectable = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (i - (count + 1) / 2) * (wide + 8), 1, -6), Size = UDim2.fromOffset(wide, tall),
				BackgroundColor3 = DARK, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 10, Parent = scene })
			ui.Round(tile, UDim.new(0, 6))
			edges[i] = ui.Line(tile, WHITE, 2)
			draw(tile, i)
			ui.Pressed(tile, function() Picked(i) end)
		end
		Mark()
		return function(key: string)
			if key == "Go" and used then Picked(on) elseif used and (key == "Left" or key == "Right") then on = (on - 1 + (if key == "Left" then -1 else 1)) % count + 1 end
			used = true
			Mark()
		end
	end

	function STEPS.Match(step: any): Play
		local nails, Turn, answer = Set(false), Ring(), {} :: { number }
		local function Ask()
			local want = step.Looks[step.Want[#answer + 1]]
			Turn(#answer + 1)
			if want then wanted.Paint(NailArt.Colour(want.Base), want) end
		end
		Ask()
		local Key = Row(#step.Looks, 66, 66, function(tile, i: number)
			local one = step.Looks[i]
			NailArt.Nail(ui, tile, 0, 0, 0, 36, 50, 16).Paint(NailArt.Colour(one.Base), one, true)
		end, function(i: number)
			if #answer >= #step.Want then return end
			table.insert(answer, i)
			local nail, one, right = nails[#answer], step.Looks[i], step.Want[#answer] == i
			nail.Paint(NailArt.Colour(one.Base), one)
			if right then Good(1 + #answer * 0.1) else
				ui.Line(nail.Rim, ui.Red, 2)
				Bad()
			end
			if #answer < #step.Want then Ask() else Finished() end
		end)
		return { Key = Key, Answer = function(): { number } return answer end }
	end

	function STEPS.Mix(step: any): Play
		local answer: { number } = {}
		local rim = Shape(ui, scene, 0, -48, 134, 134, NailArt.Colour(step.Want), nil, { Name = "Wanted" })
		local EMPTY = Color3.fromRGB(206, 204, 198)
		local bowl = Shape(ui, rim, 0, 0, 86, 86, EMPTY, nil, { Name = "Bowl" })
		GamePaint.Put(ui, rim, "Wet", 0, 0, 134, 134, WHITE, { ImageTransparency = 0.25, ZIndex = 0 })
		GamePaint.Put(ui, bowl, "Wet", 0, 0, 86, 86, WHITE, { ZIndex = 3 })
		local drops = {}
		for i = 1, step.Drops do
			drops[i] = Shape(ui, scene, 104, -48 + (i - (step.Drops + 1) / 2) * 24, 16, 16, WHITE, nil, { Name = "Drop" .. i, BackgroundTransparency = 0.8 })
			GamePaint.Put(ui, drops[i], "Wet", 0, 0, 16, 16, WHITE, { ZIndex = 2 })
		end
		local function Show()
			local mix = {}
			for i, pot in answer do mix[i] = Rules.Colours[step.Pots[pot]] end
			ui.Tween(bowl, 0.15, { BackgroundColor3 = if #mix > 0 then NailArt.Colour(Rules.Mix(mix)) else EMPTY })
			for i, drop in drops do
				drop.BackgroundTransparency = if answer[i] then 0 else 0.8
				drop.BackgroundColor3 = if mix[i] then NailArt.Colour(mix[i]) else WHITE
			end
			Button(if #answer > 0 and #answer < step.Drops then "Rinse" else nil)
		end
		local function Rinse()
			if #answer == 0 or #answer >= step.Drops then return end
			table.clear(answer)
			ui.Sound("Clunk", 1.2)
			Show()
		end
		local Key = Row(#step.Pots, 66, 88, function(tile, i: number) NailArt.Bottle(ui, tile, NailArt.Colour(Rules.Colours[step.Pots[i]])) end, function(i: number)
			if #answer >= step.Drops then return end
			table.insert(answer, i)
			Good(0.9 + #answer * 0.12)
			if not ui.Calm then
				local drop = Shape(ui, scene, (i - 2.5) * 74, 30, 14, 14, NailArt.Colour(Rules.Colours[step.Pots[i]]), nil, { ZIndex = 14 })
				ui.Tween(drop, 0.16, { Position = UDim2.new(0.5, 0, 0.5, -48) })
				task.delay(0.16, function() drop:Destroy() end)
			end
			Show()
			if #answer == step.Drops then Finished() end
		end)
		return { Press = Rinse, Key = function(key: string) if key == "Up" or key == "Down" then Rinse() else Key(key) end end, Answer = function(): { number } return answer end }
	end




	local function Brushed(step: any, tool: any, from: Vector2, mark: (Vector2, Vector2, number?) -> (), reached: (number) -> ()): Play
		local rule, dots, left: { [number]: any } = Rules.Brushes[step.Kind], Rules.Dots(step), {}
		for i, dot in dots do left[i] = dot end
		local answer: { any }, spot, last: Vector2?, togo, slipped = {}, from, nil, #dots, 0
		local done, off = false, false
		local function Lay(to: Vector2)
			spot = to
			tool.Position = UDim2.new(0.5, to.X, 0.5, to.Y)
		end
		Lay(from)
		local function Note(to: Vector2)
			local before, fresh = last or to, last == nil or off
			local slip = Rules.Slips(step, to.X, to.Y)
			last = to

			off = step.Kind == "Wipe" and not slip
			for i, dot in dots do off = off and Rules.Away(before.X, before.Y, to.X, to.Y, dot[1], dot[2]) > rule.Reach end
			if off then return end
			if fresh then table.insert(answer, Rules.Pack(before.X, before.Y, true)) end
			if not fresh or before ~= to then table.insert(answer, Rules.Pack(to.X, to.Y, false)) end
			if slip and os.clock() - slipped > 0.25 then
				slipped = os.clock()
				Bad()
			end
			mark(before, to, slip)
			for i, dot in left do
				if Rules.Away(before.X, before.Y, to.X, to.Y, dot[1], dot[2]) > rule.Reach then continue end
				left[i] = nil
				togo -= 1
				reached(i)
			end
			local share = 1 - togo / #dots
			if share > 0.5 and not button.Visible then Button("Done") end
			if share >= 0.97 or #answer >= Rules.MostPoints - 1 then
				done = true
				Finished()
			elseif #answer % 5 == 0 then
				ui.Sound("Click", 0.7 + share * 0.8)
			end
		end
		local function Move(to: Vector2)
			if done then return end
			to = OnTable(to)
			Lay(to)
			if not last or (to - last).Magnitude >= rule.Gap then Note(to) end
		end
		local lift = Vector2.new(0, if ui.OnTouch then -LIFT else 0)
		local slide = Vector2.zero
		return {
			Down = function(to: Vector2)
				last = nil
				Move(to + lift)
			end,
			Drag = function(_, to: Vector2) Move(to + lift) end,
			Key = function(key: string)
				if key == "Go" then
					if button.Visible then Finished() end
				else Move(spot + WAYS[key] * 3) end
			end,
			Step = function(dt: number)
				slide += Steer(dt)
				if slide.Magnitude < 1 then return end
				Move(spot + slide)
				slide = Vector2.zero
			end,
			Answer = function(): { number } return answer end,
		}
	end

	local function Stroke(parent: Instance, from: Vector2, to: Vector2, wide: number, colour: Color3)
		local by, middle = to - from, (from + to) / 2
		if by.Magnitude > 1 then Shape(ui, parent, middle.X, middle.Y, by.Magnitude, wide, colour, 0, { Rotation = math.deg(math.atan2(by.Y, by.X)) }) end
		Shape(ui, parent, to.X, to.Y, wide, wide, colour)
	end

	function STEPS.Paint(step: any): Play
		local wide = Rules.Brushes.Paint.Reach * 2
		local nail, under = NailArt.Close(ui, scene), Make("Frame", { Name = "Spill", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = scene })
		nail.Rim.ZIndex, nail.Coat.BackgroundColor3 = 2, base
		return Brushed(step, NailArt.Tool(ui, scene, "Brush", base), Vector2.new(0, 60), function(from, to, slip)
			Stroke(nail.Art, from, to, wide, base)
			if slip then Stroke(under, to, to, wide, base:Lerp(BLACK, 0.12)) end
		end, function() end)
	end

	function STEPS.Line(step: any): Play
		local curve = step.Curve
		local nail = NailArt.Close(ui, scene)
		nail.Paint(base, nil, true)
		nail.Gloss.ImageTransparency = FAINT
		for _, dot in Rules.Dots(step) do Shape(ui, nail.Frame, dot[1], dot[2], 6, 6, accent, nil, { BackgroundTransparency = 0.1 }) end
		local first = Vector2.new(curve[1], curve[2])
		local start = Shape(ui, nail.Frame, first.X, first.Y, 20, 20, accent, nil, { Name = "Start", BackgroundTransparency = 1 })
		ui.Line(start, accent, 2.5)
		return Brushed(step, NailArt.Tool(ui, scene, "Thin", accent), first, function(from, to)
			start.Visible = false
			Stroke(nail.Art, from, to, 11, accent)
		end, function() end)
	end

	function STEPS.Wipe(step: any): Play
		local nails, blots, togo = Set(true), {}, {}
		for i, place in step.Spots do
			local at_ = Rules.Places[place]
			blots[i] = Make("Frame", { Name = "Smudge" .. i, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = scene })
			local side, up = if i % 2 == 0 then 1 else -1, if i % 3 == 0 then -1 else 1
			GamePaint.Put(ui, blots[i], "Blot" .. (i - 1) % 3 + 1, at_[1], at_[2], 50 * side, 42 * up, base, { ImageColor3 = base })
			togo[i] = 5
		end
		return Brushed(step, NailArt.Tool(ui, scene, "Bud", WHITE), Vector2.new(-150, 104), function(_, to, slip)
			if not slip then return end
			local nail = Rules.Hand[slip]

			local off, turn = to - Vector2.new(nail[1], nail[2]), -math.rad(nail[3])
			Shape(ui, nails[slip].Art, off.X * math.cos(turn) - off.Y * math.sin(turn), off.X * math.sin(turn) + off.Y * math.cos(turn), 13, 9, NailArt.Tip, nil, { BackgroundTransparency = 0.25 })
		end, function(dot: number)
			local i = (dot - 1) // 5 + 1
			togo[i] -= 1
			for _, blob in blots[i]:GetChildren() do blob.ImageTransparency = 1 - togo[i] / 5 end
			if togo[i] == 0 then Good(1.2 + i * 0.1) end
		end)
	end



	function STEPS.Gems(step: any): Play
		local count, answer = #step.Marks / 2, {} :: { number }
		local nail = NailArt.Close(ui, scene)
		nail.Paint(base, nil, true)
		nail.Gloss.ImageTransparency = FAINT
		local marks = {}
		for i = 1, count do
			marks[i] = Shape(ui, scene, step.Marks[i * 2 - 1], step.Marks[i * 2], 22, 22, accent, nil, { Name = "Mark" .. i, BackgroundTransparency = 1, ZIndex = 6 })
			ui.Line(marks[i], accent, 1.5)
		end
		local HOME = Vector2.new(-128, 70)
		Shape(ui, scene, HOME.X, HOME.Y, 48, 48, DARK, 6, { BackgroundTransparency = 0.25, ZIndex = 3 })
		local gem: any, spot, from = nil, HOME, HOME
		local function Lay(to: Vector2)
			spot = OnTable(to)
			gem.Position = UDim2.new(0.5, spot.X, 0.5, spot.Y)
		end
		local function Next()
			local i = #answer / 2 + 1
			if i > count then return end
			gem = NailArt.Gem(ui, scene, 0, 0, if i % 2 == 1 then Color3.fromRGB(150, 226, 255) else Color3.fromRGB(255, 170, 214))
			gem.Name = "Gem" .. i
			Lay(HOME)
		end
		Next()
		local function Place()
			local i = #answer / 2 + 1
			if i > count or spot == HOME then return end
			table.insert(answer, spot.X)
			table.insert(answer, spot.Y)
			local mark = Rules.Taken(step.Marks, answer)[i]
			local off = (spot - Vector2.new(step.Marks[mark * 2 - 1], step.Marks[mark * 2])).Magnitude
			marks[mark].Visible = off > 6
			marks[mark]:FindFirstChildOfClass("UIStroke").Transparency = 0.65
			if off < 20 then Good(1.1 + i * 0.12) else Bad() end
			if off <= 6 then nail.Sweep() end
			Next()
			if i == count then Finished() end
		end
		local slide, moved, landed = Vector2.zero, 0, HOME
		return {

			Down = function(to: Vector2) from, moved, landed = spot, 0, to end,
			Drag = function(by: Vector2)
				moved = math.max(moved, by.Magnitude)
				if moved >= 8 then Lay(from + by) end
			end,
			Up = function()
				if moved < 8 then Lay(landed) end
				if (spot - HOME).Magnitude > 30 then Place() end
			end,
			Key = function(key: string) if key == "Go" then Place() else Lay(spot + WAYS[key]) end end,
			Step = function(dt: number)
				slide += Steer(dt)
				if slide.Magnitude < 1 then return end
				Lay(spot + slide)
				slide = Vector2.zero
			end,
			Answer = function(): { number } return answer end,
		}
	end



	local function Next()
		at += 1
		if scene then scene:Destroy() end
		scene = Make("Frame", { Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = desk })
		Button(nil)
		said.Visible = false
		local step = puzzle.Steps[at]
		Ground(Under(step))
		if not step then return end
		word.Text = step.Kind
		ui.Say(step.Kind)
		pips[at]:FindFirstChildOfClass("UIStroke").Transparency = 0
		wanted.Paint(base, look, true)
		play = STEPS[step.Kind](step)
	end
	function Finished()
		if rest > 0 then return end
		answers[at] = play.Answer()
		local share = Rules.StepScore(puzzle.Steps[at], answers[at]) or 0
		local grade = if share >= 0.85 then 3 elseif share >= 0.5 then 2 else 1
		local colour = ({ ui.Red, ui.Amber, ui.Green })[grade]
		pips[at].BackgroundColor3, pips[at].BackgroundTransparency = colour, 0
		pips[at]:FindFirstChildOfClass("UIStroke").Transparency = 1
		said.Text, said.TextColor3, said.Visible = WORDS[grade], colour, true
		ui.Sound("Clunk", 0.7 + grade * 0.15)
		if grade == 3 then ui.Sound("Ping", 1.2 + at * 0.15) end
		Button(nil)
		rest = REST
	end
	Next()

	local function Press()
		if not Playing() then return end
		touched = true
		if play.Press then play.Press() end
	end
	ui.Pressed(button, function()
		if Playing() and button.Text == "Done" then Finished() else Press() end
	end)


	local whose, begun = 0, false
	local function Began(to: Vector2): boolean
		local down = play.Down
		if not down then return false end
		begun, touched = true, true
		down(to)
		return true
	end
	ui.Drag(desk, function(to: Vector2)
		whose, begun = if rest > 0 then at + 1 else at, false
		if not Playing() then return end
		if not Began(to) and puzzle.Steps[at].Kind ~= "Mix" then Press() end
	end, function(by: Vector2, to: Vector2)
		local drag = play.Drag
		if not Playing() or whose ~= at or not drag then return end
		if not begun then Began(to) end
		drag(by, to)
	end, function() if Playing() and whose == at and begun and play.Up then play.Up() end end)

	return {
		Key = function(key: string)
			if not Playing() then return end
			touched = true
			if play.Key then play.Key(key) elseif key == "Go" then Press() end
		end,
		Flick = function(key: string) if Playing() and (puzzle.Steps[at].Kind == "Match" or puzzle.Steps[at].Kind == "Mix") and play.Key then play.Key(key) end end,
		Step = function(dt: number)
			if rest <= 0 then
				if play.Step and at <= #puzzle.Steps then play.Step(dt) end
				return
			end
			rest -= dt
			if rest > 0 then return end
			Next()
			if at <= #puzzle.Steps then return end
			for _, nail in Set(false) do nail.Paint(base, look) end
			ui.Finish()
		end,

		Answer = function(): { any }?
			if not touched then return nil end
			for i = #answers + 1, #puzzle.Steps do answers[i] = if i == at then play.Answer() else {} end
			return answers
		end,
	}
end
