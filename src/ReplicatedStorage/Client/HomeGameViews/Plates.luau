--!strict

local GameCanvas = require(script.Parent.Parent:WaitForChild("GameCanvas"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Plates"))

local TALL = 188
local INKS = { Color3.fromRGB(44, 104, 76), Color3.fromRGB(158, 70, 48), Color3.fromRGB(38, 44, 66) }
local MARK = Color3.fromRGB(96, 94, 88)
local SETTLE, SLOW, GAIN, FAST = 0.15, 40, 260, 190
local STICK_FAST = 210
local WORDS = { "Off", "Good", "Perfect" }

return function(ui: any)
	local Make, puzzle = ui.Make, ui.Puzzle
	local sheet = Make("ImageLabel", { Name = "Sheet", Active = true, Size = UDim2.fromOffset(ui.Size.X, TALL), BackgroundColor3 = Color3.fromRGB(222, 217, 201), BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })
	local canvas = GameCanvas.New(ui.Size.X, TALL, 1, Color3.new())
	canvas.Cover(Color3.fromRGB(70, 73, 78), { Grain = 0.12, Shine = 0.1 })
	local x, y = ui.Size.X / 2 - 7, TALL / 2 - 6
	canvas.Shape({ { -x, -y }, { x, -y }, { x, y }, { -x, y } }, Color3.fromRGB(228, 223, 208), 0, { Rise = 0.5, Round = 0.8, Shade = 7, Dark = 0.6, Grain = 0.16, Weave = 0.12 })
	canvas.Show(sheet)


	local function Draw(ink: number, parent: Instance, colour: Color3, faint: number)
		GamePaint.Put(ui, parent, "Ink" .. ink, 0, 0, 330, 132, colour, { ImageColor3 = colour, ImageTransparency = faint })
		if ink < Rules.Inks then return end
		local function Words(text: string, size: number, at: number, down: number)
			Make("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(at, down), Size = UDim2.fromOffset(120, size + 4), Text = text, TextSize = size,
				TextColor3 = colour, TextTransparency = faint, FontFace = Font.fromEnum(Enum.Font.Bodoni), ZIndex = 2, Parent = parent })
		end
		Words("50", 22, -80, 0)
		Words("50", 22, 80, 0)
		Words("BRIMSDON", 11, 0, 41)
	end
	local function Layer(name: string, x: number, y: number, z: number): Frame
		return Make("Frame", { Name = name, Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = z, Parent = sheet })
	end

	local at, spot, moved = 1, Vector2.new(puzzle.Starts[1], puzzle.Starts[2]), false
	local answer: { number } = table.clone(puzzle.Starts)
	local played = 0
	local ghost: any, plate: any = nil, nil
	local lock = Make("TextButton", { Name = "Lock", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AutoButtonColor = false, Selectable = false,
		Text = "Lock", TextSize = 18, TextColor3 = Color3.new(), FontFace = Font.new("rbxassetid://16658237174", Enum.FontWeight.Bold), Parent = ui.Body })
	ui.Round(lock, UDim.new(0, 6))
	local word = ui.Label("", 18, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(96, 26), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 9, Parent = sheet })
	word.TextOutline.Transparency = 1
	ui.Round(word)

	local function Move(to: Vector2)
		local x, y = Rules.Edge[1], Rules.Edge[2]
		spot = Vector2.new(math.clamp(to.X, -x, x), math.clamp(to.Y, -y, y))
		answer[at * 2 - 1], answer[at * 2] = spot.X, spot.Y
		plate.Position = UDim2.new(0.5, spot.X, 0.5, spot.Y)
		moved = true
		lock.BackgroundTransparency = 0
	end
	local function Next()
		ghost, plate = Layer("Marks", puzzle.X, puzzle.Y, 2), Layer("Ink" .. at, 0, 0, 2 + at)
		Draw(at, ghost, MARK, 0.55)
		Draw(at, plate, INKS[at], 0.08)
		Move(Vector2.new(puzzle.Starts[at * 2 - 1], puzzle.Starts[at * 2]))
		moved, lock.BackgroundTransparency = false, 0.6
	end
	Next()

	local function Lock()
		if not moved or at > Rules.Inks then return end
		local fits = Rules.Fit(puzzle, spot.X, spot.Y)
		local grade = if fits >= 1 then 3 elseif fits >= 0.5 then 2 else 1
		word.Text, word.TextColor3, word.TextTransparency, word.TextOutline.Transparency, word.BackgroundTransparency = WORDS[grade], ({ ui.Red, ui.Amber, ui.Green })[grade], 0, 0, 0.15
		if at < Rules.Inks then
			ui.Tween(word, 0.3, { TextTransparency = 1, BackgroundTransparency = 1 }, 0.6)
			ui.Tween(word.TextOutline, 0.3, { Transparency = 1 }, 0.6)
		else
			word.Visible = false
		end
		ui.Sound("Clunk", 0.8 + at * 0.1)
		ui.Tap()
		ghost:Destroy()
		at += 1
		if at <= Rules.Inks then Next() end
	end
	ui.Pressed(lock, Lock)

	local from = spot
	ui.Drag(sheet, function() from = spot end, function(by: Vector2) if at <= Rules.Inks then Move(from + by) end end)

	local WAYS = { Left = Vector2.new(-1, 0), Right = Vector2.new(1, 0), Up = Vector2.new(0, -1), Down = Vector2.new(0, 1) }
	return {
		Key = function(key: string)
			if key == "Go" then Lock() elseif at <= Rules.Inks then Move(spot + WAYS[key]) end
		end,
		Step = function(dt: number)
			played += dt
			if at > Rules.Inks then
				if played >= Rules.Least + 0.5 then ui.Finish() end
				return
			end
			local by = Vector2.zero
			for key, since in ui.Held do
				local held = os.clock() - since - SETTLE
				if WAYS[key] and held > 0 then by += WAYS[key] * math.min(SLOW + held * GAIN, FAST) end
			end
			local stick = ui.Stick()
			by += stick * stick.Magnitude * STICK_FAST
			if by.Magnitude > 0 then Move(spot + by * dt) end
		end,

		Answer = function(): { number }?
			return if moved or at > 1 then answer else nil
		end,
	}
end
