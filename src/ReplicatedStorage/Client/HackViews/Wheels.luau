
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePaint = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GamePaint"))
local HackGames = require(ReplicatedStorage:WaitForChild("HackGames"))

local OUTER, APART, THICK = 106, 20, 12
local STEEL, DARK = Color3.fromRGB(116, 118, 126), Color3.fromRGB(20, 21, 24)

return function(ui: any)
	local New, p, s = ui.New, ui.Puzzle, ui.State
	GamePaint.Put(ui, ui.Body, "Steel", 0, 0, ui.Size.X, ui.Size.Y, DARK, { ZIndex = 0 })
	GamePaint.Put(ui, ui.Body, "Shade", 6, 14, OUTER * 2.5, OUTER * 2.5, Color3.new(), { ZIndex = 0 })
	local middle = New("Frame", { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ui.Size.X / 2, ui.Size.Y / 2 + 6), Size = UDim2.fromOffset(OUTER * 2, OUTER * 2), BackgroundTransparency = 1, Parent = ui.Body })


	for _, side in { -1, 1 } do
		local arm = New("Frame", { Name = "Gate", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = side * HackGames.Gate * 360, ZIndex = 11, Parent = middle })
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -8), Size = UDim2.fromOffset(3, OUTER - 6), BackgroundColor3 = ui.Accent, BorderSizePixel = 0, Parent = arm })
	end
	local bar = New("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -10), Size = UDim2.fromOffset(8, 0), BackgroundColor3 = ui.Accent, BorderSizePixel = 0, ZIndex = 9, Parent = middle })
	ui.Round(bar, 3)

	local wheels = {}
	for i in p.Wheels do
		local edge = OUTER - (i - 1) * APART
		local ring = GamePaint.Put(ui, middle, "Disc", 0, 0, edge * 2, edge * 2, STEEL, { Name = "Wheel", ZIndex = i })
		local hole = New("Frame", { Name = "Hole", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset((edge - THICK) * 2, (edge - THICK) * 2), BackgroundColor3 = DARK, BorderSizePixel = 0, ZIndex = i, Parent = middle })
		ui.Round(hole)
		local radius = edge - THICK / 2
		local turn = New("Frame", { Name = "Turn", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(radius * 2, radius * 2), BackgroundTransparency = 1, ZIndex = 10, Parent = middle })
		local dot = GamePaint.Put(ui, turn, "Stud", 0, 0, 18, 18, ui.White, { Name = "Mark", Position = UDim2.fromScale(0.5, 0) })
		for k = 1, 7 do
			local arm = New("Frame", { Name = "Arm", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = k * 45, ZIndex = 0, Parent = turn })
			New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(3, THICK - 4), BackgroundColor3 = DARK, BorderSizePixel = 0, Parent = arm })
		end
		wheels[i] = { Ring = ring, Turn = turn, Dot = dot }
	end

	local red, seen = 0, 0
	local function Lock()
		local at = s.At
		local result = ui.Press(1, seen)
		if not result then return end
		if result == "bad" or result == "lost" then
			red = os.clock() + 0.35
			return
		end
		ui.Tween(wheels[at].Turn, 0.12, { Rotation = 0 })
		ui.Tween(bar, 0.15, { Size = UDim2.fromOffset(8, 12 + at * APART) })
		ui.Sound("Clunk", 0.9 + at * 0.06)
		ui.Sound("Ping", 0.8 + at * 0.14, 0.6)
		ui.Buzz("Thud")
	end

	ui.Button({ Name = "Anywhere", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9, Parent = ui.Body }, Lock)
	local key = ui.GoKey()
	ui.Label(if key then "Lock (" .. key .. ")" else "Tap", 16, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -26, 1, -12), Size = UDim2.fromOffset(100, 20), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = ui.Grey, Parent = ui.Body })

	return {
		Key = function(pressed: string) if pressed == "Go" then Lock() end end,
		Step = function(t: number)
			seen = t
			for i, wheel in wheels do
				if i < s.At then
					wheel.Ring.ImageColor3, wheel.Dot.ImageColor3 = ui.Accent:Lerp(DARK, 0.45), ui.Accent
					continue
				end
				local at = HackGames.WheelAt(p.Wheels[i], t)
				wheel.Turn.Rotation = (at * 360 + 180) % 360 - 180
				local mine = i == s.At
				wheel.Ring.ImageColor3 = if mine and os.clock() < red then ui.Red elseif mine then STEEL:Lerp(ui.White, 0.55) else STEEL:Lerp(DARK, 0.6)
				wheel.Dot.ImageColor3 = if not mine then STEEL elseif HackGames.InGate(at) then ui.Accent else ui.White
				wheel.Dot.Size = if mine then UDim2.fromOffset(20, 20) else UDim2.fromOffset(12, 12)
			end
		end,
	}
end
