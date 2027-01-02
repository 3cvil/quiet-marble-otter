
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePaint = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GamePaint"))
local HackGames = require(ReplicatedStorage:WaitForChild("HackGames"))

local POINTS = 45
local SCOPE = 128
local NAMES = { "Height", "Width", "Shift" }
local TOP = HackGames.Notches

return function(ui: any)
	local New, p, s = ui.New, ui.Puzzle, ui.State
	local count = #p.From
	local gap = HackGames.Gap.Tune

	local scope = New("Frame", { Name = "Scope", Size = UDim2.new(1, 0, 0, SCOPE), BackgroundTransparency = 1, Parent = ui.Body })
	for i = 1, 7 do New("Frame", { BackgroundColor3 = ui.Dim, BackgroundTransparency = 0.6, BorderSizePixel = 0, Position = UDim2.fromScale(i / 8, 0), Size = UDim2.new(0, 1, 1, 0), Parent = scope }) end
	for i = 1, 3 do New("Frame", { BackgroundColor3 = ui.Dim, BackgroundTransparency = 0.6, BorderSizePixel = 0, Position = UDim2.fromScale(0, i / 4), Size = UDim2.new(1, 0, 0, 1), Parent = scope }) end
	local goal = New("Path2D", { Name = "Goal", Thickness = 9, Color3 = ui.Dim:Lerp(ui.White, 0.35), Parent = scope })
	local mine = New("Path2D", { Name = "Mine", Thickness = 3, ZIndex = 2, Parent = scope })
	local function Draw(path: Path2D, dials: { number }, t: number)
		local points = {}
		local tall, turns, shift = 0.1 + 0.34 * dials[1] / TOP, 1 + 2 * dials[2] / TOP, (dials[3] or 0) / (TOP + 1)
		for i = 0, POINTS - 1 do
			local x = i / (POINTS - 1)
			points[i + 1] = Path2DControlPoint.new(UDim2.fromScale(x, 0.5 - tall * math.sin((x * turns + shift + t * 0.25) * 2 * math.pi)))
		end
		path:SetControlPoints(points)
	end

	local dials, picked = {}, 1
	local shown, aim = table.clone(s.Dials), table.clone(s.Goal)
	local function Off(): number
		local off = 0
		for i, to in s.Goal do off += math.abs(to - s.Dials[i]) end
		return off
	end
	local furthest = Off()
	local lamps, flash = {}, 0
	for i in p.Goals do
		lamps[i] = New("Frame", { Name = "Lamp", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8 - (#p.Goals - i) * 20, 0, 8), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = ui.Dim, BorderSizePixel = 0, ZIndex = 3, Parent = scope })
		ui.Round(lamps[i])
	end


	local function Slide(i: number, to: number, t: number, dt: number)
		while s.Dials[i] ~= to and not s.Over do
			local at = math.max(s.Last + gap + 1e-4, t - dt)
			if at > t then return end
			local before = Off()
			local result = ui.Press(i * 100 + s.Dials[i] + math.sign(to - s.Dials[i]), at)
			if not result then return end
			if result == "round" or result == "won" then
				lamps[if result == "won" then #lamps else s.Round - 1].BackgroundColor3 = ui.Accent
				flash = 1
			end
			if result == "round" then
				ui.Sound("Clunk", 1)
				ui.Sound("Ping", 1.5)
				ui.Buzz("Thud")
				furthest = Off()
				for _, dial in dials do dial.To, dial.Nudge = nil, nil end
				return
			end
			ui.Sound("Click", 1 + s.Dials[i] * 0.08, 0.7)
			ui.Buzz("Tick")
			if Off() < before then ui.Sound("Ping", 1.9 - Off() / math.max(furthest, 1), 0.3) end
		end
	end

	local wide = (ui.Size.X - 6 - (count - 1) * 14) / count
	for i = 1, count do
		local box = ui.Button({ Name = NAMES[i], Position = UDim2.fromOffset(3 + (i - 1) * (wide + 14), SCOPE + 8), Size = UDim2.fromOffset(wide, ui.Size.Y - SCOPE - 11), BackgroundColor3 = ui.White, BackgroundTransparency = 0.93, Parent = ui.Body }, function() picked = i end)
		ui.Round(box, 6)
		ui.Label(NAMES[i], 14, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = ui.Grey, Parent = box })
		local track = New("Frame", { Name = "Track", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.new(1, -44, 0, 4), BackgroundColor3 = ui.Dim, BorderSizePixel = 0, Parent = box })
		for notch = 0, TOP do New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(notch / TOP, 0.5), Size = UDim2.fromOffset(2, 14), BackgroundColor3 = ui.Dim, BorderSizePixel = 0, Parent = track }) end
		local knob = GamePaint.Put(ui, track, "Key", 0, 0, 22, 44, ui.White, { Name = "Knob", ZIndex = 3 })
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2, 1, -8), BackgroundColor3 = Color3.fromRGB(30, 32, 34), BorderSizePixel = 0, Parent = knob })
		local dial = { Line = ui.Line(box, ui.Dim, 1), Knob = knob, To = nil :: number?, Nudge = nil :: number? }
		dials[i] = dial
		ui.Drag(box, function(at)
			if not at then
				dial.Nudge, dial.To = dial.To, nil
				return
			end
			dial.To = math.clamp(math.round((at.X - track.AbsolutePosition.X) / track.AbsoluteSize.X * TOP), 0, TOP)
			picked = i
		end)
	end

	return {
		Key = function(key: string)
			if key == "Up" then picked = (picked - 2) % count + 1
			elseif key == "Down" or key == "Go" then picked = picked % count + 1
			else
				dials[picked].Nudge = math.clamp(s.Dials[picked] + (if key == "Right" then 1 else -1), 0, TOP)
			end
			ui.Sound("Click", 1.6, 0.3)
		end,
		Step = function(t: number, dt: number)
			for i, dial in dials do
				local to = dial.To or dial.Nudge
				if to then Slide(i, to, t, dt) end
				if s.Dials[i] == dial.Nudge or dial.To then dial.Nudge = nil end
				shown[i] += (s.Dials[i] - shown[i]) * math.min(1, dt * 18)
				dial.Knob.Position = UDim2.fromScale(shown[i] / TOP, 0.5)
				dial.Line.Color, dial.Line.Thickness = if i == picked then ui.Accent else ui.Dim, if i == picked then 2 else 1
			end
			flash = math.max(0, flash - dt * 2.5)
			for i, to in s.Goal do aim[i] += (to - aim[i]) * math.min(1, dt * 8) end
			mine.Color3 = ui.Amber:Lerp(ui.Accent, math.clamp(1 - Off() / math.max(furthest, 1), 0, 1)):Lerp(ui.White, flash)
			Draw(goal, aim, t)
			Draw(mine, shown, t)
		end,
	}
end
