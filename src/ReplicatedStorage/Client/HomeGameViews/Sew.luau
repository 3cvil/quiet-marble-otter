--!strict



local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Sew"))
local GameCanvas = require(script.Parent.Parent:WaitForChild("GameCanvas"))
local NailArt = require(script.Parent.Parent:WaitForChild("NailArt"))
local SneakerArt = require(script.Parent.Parent:WaitForChild("SneakerArt"))

local PULL = 0.35
local TURN = math.rad(560)
local LIFT = 38
local NEAR, TIGHT = 5, 18
local HOME = 9
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local WAYS = { Left = Vector2.new(-1, 0), Right = Vector2.new(1, 0), Up = Vector2.new(0, -1), Down = Vector2.new(0, 1) }
local WORDS = { "Poor", "Good", "Perfect" }

return function(ui: any)
	local Make, Shape, puzzle = ui.Make, NailArt.Shape, ui.Puzzle
	local wide, tall = Rules.Table[1], Rules.Table[2]
	local mat = Make("Frame", { Name = "Mat", Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(34, 56, 54), BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })
	local canvas = GameCanvas.New(wide, tall, 1.2, BLACK)
	SneakerArt.Shoe(canvas, puzzle.Style, puzzle.Look)
	local shoes = {}
	for i = 1, 2 do shoes[i] = Make("ImageLabel", { Name = "Shoe" .. i, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(i - 1, 0), BackgroundTransparency = 1, Parent = mat }) end
	canvas.Show(shoes[1], nil, shoes[2])

	local thread = SneakerArt.Thread(puzzle.Look)
	local sewing: any
	if puzzle.Left then ui.Count(("%d left"):format(puzzle.Left)) end
	local needle, bar = SneakerArt.Needle(ui, mat)
	local lead = Shape(ui, mat, 0, 0, 14, 14, WHITE, nil, { Name = "Lead", BackgroundTransparency = 1, ZIndex = 19, Visible = false })
	ui.Line(lead, WHITE, 2)
	local pips = {}
	for i = 1, #puzzle.Seams do
		pips[i] = Shape(ui, mat, 0, 0, 16, 10, BLACK, nil, { Name = "Pip" .. i, Position = UDim2.new(1, (i - #puzzle.Seams) * 21 - 16 - (if i <= Rules.Each then 9 else 0), 0, 16), BackgroundTransparency = 0.6, ZIndex = 21 })
		ui.Line(pips[i], WHITE, 1.5).Transparency = 0.3
	end
	local said = ui.Label("", 20, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(104, 28), BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 30, Parent = mat })
	ui.Round(said)

	local at, rest, running = 0, 0, false
	local lifted = false
	local answers: { { number } } = {}
	local curve: { number }, chalk: any, start: any = {}, nil, nil
	local spot, way, gone, clock = Vector2.zero, Vector2.new(1, 0), 0, 0
	local nearest = math.huge
	local last, thudded = Vector2.zero, 0
	local lift = Vector2.new(0, if ui.OnTouch then -LIFT else 0)
	local led: Vector2?, push: Vector2? = nil, nil

	local function Point(i: number): Vector2 return Vector2.new(curve[i * 2 - 1], curve[i * 2]) end
	local function Lay(to: Vector2)
		spot = Vector2.new(math.clamp(to.X, -wide / 2, wide / 2), math.clamp(to.Y, -tall / 2, tall / 2))
		needle.Position = UDim2.new(0.5, spot.X, 0.5, spot.Y)
	end

	local function Next()
		at += 1
		said.Visible, running = false, false
		if at > #puzzle.Seams then
			needle.Visible = false
			ui.Finish()
			return
		end
		local shoe = shoes[(at - 1) // Rules.Each + 1]
		if at % Rules.Each == 1 then sewing = Make("Frame", { Name = "Thread", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = shoe }) end
		curve = puzzle.Seams[at]
		pips[at].BackgroundTransparency, pips[at].BackgroundColor3 = 0.2, WHITE
		chalk = Make("Frame", { Name = "Chalk", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = shoe })
		local count = #curve / 2
		for i = 1, count - 1 do
			local a, b = Point(i), Point(i + 1)
			local parts = math.max(math.round((b - a).Magnitude / 11), 1)
			local turn = math.deg(math.atan2(b.Y - a.Y, b.X - a.X))
			for part = 0, parts - 1 do
				local dash = a:Lerp(b, (part + 0.5) / parts)
				Shape(ui, chalk, dash.X, dash.Y, 8, 3.6, BLACK, 1, { Rotation = turn, BackgroundTransparency = 0.5 })
				Shape(ui, chalk, dash.X, dash.Y, 7, 2, WHITE, 1, { Rotation = turn, ZIndex = 2 })
			end
		end
		local ending = Point(count)
		ui.Line(Shape(ui, chalk, ending.X, ending.Y, 12, 12, ui.Green, nil, { Name = "End", ZIndex = 3 }), BLACK, 1.5)
		local first = Point(1)
		way = (Point(2) - first).Unit

		start = Shape(ui, chalk, first.X - lift.X, first.Y - lift.Y, 26, 26, WHITE, nil, { Name = "Start", BackgroundTransparency = 1, ZIndex = 4 })
		ui.Line(start, WHITE, 3)
		if ui.OnTouch then Shape(ui, start, 0, 0, 12, 12, WHITE) end
		for i = 1, 3 do
			local dot = first + way * (14 + i * 7)
			Shape(ui, chalk, dot.X, dot.Y, 9 - i * 2, 9 - i * 2, ui.Amber, nil, { ZIndex = 4 })
		end
		answers[at] = {}
		last, gone, nearest, led, push = first, 0, math.huge, nil, nil
		Lay(first)
		needle.Visible = true
	end

	local function Stitch(to: Vector2)
		local mine = answers[at]
		table.insert(mine, Rules.Pack(to.X, to.Y))
		local off = Rules.Away(curve, to.X, to.Y)
		local colour = if off < Rules.Miss then thread else ui.Red
		if #mine > 1 then
			local by = to - last
			local middle, turn = (to + last) / 2, math.deg(math.atan2(by.Y, by.X))
			Shape(ui, sewing, middle.X + 0.6, middle.Y + 1, 9, 4.4, BLACK, nil, { Rotation = turn, BackgroundTransparency = 0.55 })
			Shape(ui, sewing, middle.X, middle.Y, 8, 3, colour, nil, { Rotation = turn, ZIndex = 2 })
			Shape(ui, sewing, middle.X - 0.3, middle.Y - 0.7, 5, 0.9, WHITE, nil, { Rotation = turn, BackgroundTransparency = 0.45, ZIndex = 3 })
		end
		last = to
		if off >= Rules.Miss and clock - thudded > 0.4 then
			thudded = clock
			ui.Sound("Clunk", 0.5)
			ui.Thud()
		elseif #mine % 2 == 0 then
			ui.Sound("Click", 1.5)
		end
	end

	local function Finished()
		running = false
		local share = Rules.SeamScore(curve, answers[at]) or 0
		local grade = if share >= Rules.Grades.Perfect then 3 elseif share >= Rules.Grades.Good then 2 else 1
		local colour = ({ ui.Red, ui.Amber, ui.Green })[grade]
		pips[at].BackgroundColor3, pips[at].BackgroundTransparency = colour, 0
		said.Text, said.TextColor3, said.Visible = WORDS[grade], colour, true
		chalk:Destroy()
		lead.Visible = false
		ui.Sound("Clunk", 0.7 + grade * 0.15)
		if grade == 3 then ui.Sound("Ping", 1.2 + at * 0.15) end
		ui.Tap()
		rest = Rules.Rest
		if at == Rules.Each then
			needle.Visible = false
			for i, shoe in shoes do
				local to = UDim2.fromScale(i - 2, 0)
				if ui.Calm then shoe.Position = to else ui.Tween(shoe, PULL, { Position = to }, rest - PULL) end
			end
		end
	end

	local function Go()
		if rest > 0 or running or at > #puzzle.Seams then return end
		running = true
		start.Visible = false
		Stitch(Point(1))
	end

	Next()

	local function Led(to: Vector2)
		if rest > 0 then return end
		led, push, lifted = to + lift, nil, false
		lead.Visible, lead.Position = true, UDim2.new(0.5, to.X + lift.X, 0.5, to.Y + lift.Y)
	end
	ui.Drag(mat, function(to: Vector2)
		Led(to)
		Go()
	end, function(_, to: Vector2) Led(to) end, function()
		led, lead.Visible, lifted = nil, false, true
	end)

	local function Move(dt: number)
		if lifted then return end
		local want: Vector2?
		local reach = math.huge
		if led then
			local by = led - spot
			want, reach = if by.Magnitude > NEAR then by.Unit else nil, by.Magnitude
			if want and reach < TIGHT then way = want end
		else
			local keys = Vector2.zero
			for key in ui.Held do if WAYS[key] then keys += WAYS[key] end end
			local stick = ui.Stick()
			if keys.Magnitude > 0 then push = keys.Unit elseif stick.Magnitude > 0 then push = stick.Unit end
			want = push
		end
		if want then
			local turn = math.atan2(way.X * want.Y - way.Y * want.X, way.X * want.X + way.Y * want.Y)
			turn = math.clamp(turn, -TURN * dt, TURN * dt)
			way = Vector2.new(way.X * math.cos(turn) - way.Y * math.sin(turn), way.X * math.sin(turn) + way.Y * math.cos(turn))
		end
		if led and not want then

			if #answers[at] > Rules.Most(curve) * 0.5 and (spot - Point(#curve / 2)).Magnitude <= HOME then
				Stitch(spot)
				Finished()
			end
			return
		end
		local step = math.min(puzzle.Pace * dt, reach)
		while gone + step >= Rules.Stitch and running do
			local part = Rules.Stitch - gone
			Lay(spot + way * part)
			step -= part
			gone = 0
			Stitch(spot)
			local mine = answers[at]
			local most, near = Rules.Most(curve), (spot - Point(#curve / 2)).Magnitude
			if #mine > most * 0.5 then nearest = math.min(nearest, near) end
			if nearest <= HOME or nearest < Rules.Miss * 1.5 and near > nearest or #mine >= most then Finished() end
		end
		if running then
			gone += step
			Lay(spot + way * step)
		end
	end

	return {
		Key = function(key: string)
			if WAYS[key] then led = nil end
			lifted = false
			Go()
		end,
		Flick = Go,
		Step = function(dt: number)
			clock += dt
			if rest > 0 then
				rest -= dt
				if rest <= 0 then Next() end
				return
			end
			if running then
				Move(dt)
				bar.Position = UDim2.new(0.5, 0, 0.5, if ui.Calm then 0 else math.sin(clock * 55) * 3)
			elseif at <= #puzzle.Seams and not ui.Calm then
				local size = 26 + math.sin(clock * 6) * 4
				start.Size = UDim2.fromOffset(size, size)
			end
		end,

		Answer = function(): { any }?
			if at == 1 and #answers[1] == 0 then return nil end
			for i = #answers + 1, #puzzle.Seams do answers[i] = {} end
			return answers
		end,
	}
end
