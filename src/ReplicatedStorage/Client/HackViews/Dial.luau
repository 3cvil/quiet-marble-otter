
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePaint = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GamePaint"))
local HackGames = require(ReplicatedStorage:WaitForChild("HackGames"))

local RADIUS, HUB = 104, 34
local TICKS = HackGames.Ticks
local EACH = 360 / TICKS
local STEEL, DARK, BLACK = Color3.fromRGB(150, 153, 162), Color3.fromRGB(26, 27, 31), Color3.new()

return function(ui: any)
	local New, p, s = ui.New, ui.Puzzle, ui.State
	local gap = HackGames.Gap.Dial
	local middle = ui.Size / 2
	local function Round(name: string, radius: number, colour: Color3, parent: Instance, order: number): Frame
		local disc = New("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(radius * 2, radius * 2), BackgroundColor3 = colour, BorderSizePixel = 0, ZIndex = order, Parent = parent })
		ui.Round(disc)
		return disc
	end
	GamePaint.Put(ui, ui.Body, "Steel", 0, 0, ui.Size.X, ui.Size.Y, DARK, { ZIndex = 0 })
	local whole = New("Frame", { Name = "Whole", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(middle.X, middle.Y + 4), Size = UDim2.fromOffset(RADIUS * 2, RADIUS * 2), BackgroundTransparency = 1, Active = true, Parent = ui.Body })
	local ring = Round("Ring", RADIUS + 3, ui.Dim, whole, 0)
	GamePaint.Put(ui, whole, "Shade", 5, 9, RADIUS * 2.5, RADIUS * 2.5, BLACK, { ZIndex = -1 })
	GamePaint.Put(ui, whole, "Disc", 0, 0, RADIUS * 2, RADIUS * 2, DARK, { Name = "Plate", ImageColor3 = Color3.fromRGB(48, 49, 54) })
	local face = New("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = whole })
	for i = 0, TICKS - 1 do
		local arm = New("Frame", { Name = "Arm", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = i * EACH, Parent = face })
		local big = i % 5 == 0
		New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(if big then 3 else 2, if big then 15 else 8), BackgroundColor3 = if big then ui.White else STEEL, BorderSizePixel = 0, Parent = arm })
		if big then ui.Label(tostring(i), 14, { Position = UDim2.new(0.5, -14, 0, 22), Size = UDim2.fromOffset(28, 18), TextXAlignment = Enum.TextXAlignment.Center, Parent = arm }) end
	end
	GamePaint.Put(ui, whole, "Shade", 3, 6, 142, 142, BLACK, { ZIndex = 2 })
	GamePaint.Put(ui, face, "Knurl", 0, 0, 116, 116, STEEL, { Name = "Grip", ImageColor3 = STEEL, ZIndex = 3 })
	GamePaint.Put(ui, whole, "Disc", 0, 0, 94, 94, STEEL, { Name = "Knob", ImageColor3 = STEEL, ZIndex = 4 })
	local mark = New("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -1), Size = UDim2.fromOffset(13, 13), Rotation = 45, BackgroundColor3 = ui.Accent, BorderSizePixel = 0, ZIndex = 6, Parent = whole })


	local bolts = {}
	for i in p.Numbers do
		local slot = New("Frame", { Name = "Slot", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(10, middle.Y + (i - (#p.Numbers + 1) / 2) * 54), Size = UDim2.fromOffset(78, 30), BackgroundColor3 = DARK, BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })
		ui.Round(slot, 5)
		bolts[i] = { Line = ui.Line(slot, ui.Dim, 1.5), Bolt = GamePaint.Put(ui, slot, "Bar", 0, 0, 78, 30, STEEL, { Name = "Bolt", ImageColor3 = STEEL }) }
	end
	local lamps = {}
	for i = 1, 9 do
		lamps[i] = New("Frame", { Name = "Lamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ui.Size.X - 49, middle.Y + (5 - i) * 20), Size = UDim2.fromOffset(20 + i * 5, 11), BackgroundColor3 = ui.Dim, BorderSizePixel = 0, Parent = ui.Body })
		ui.Round(lamps[i], 3)
	end


	local turned, want, seen = 0, 0, 0
	local wasOn, felt = false, 0
	local function Set()
		local result = ui.Press(HackGames.Set)
		if not result then return end
		if result == "bad" or result == "lost" then return end
		want = turned
		local bolt = bolts[s.Done]
		bolt.Bolt.ImageColor3 = ui.Accent
		ui.Tween(bolt.Bolt, 0.18, { Position = UDim2.fromScale(1.22, 0.5) })
		ui.Sound("Clunk", 0.8)
		ui.Sound("Ping", 0.9 + s.Done * 0.2, 0.7)
		ui.Buzz("Thud")
	end
	local key = ui.GoKey()
	local hub = ui.Button({ Name = "Set", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(HUB * 2, HUB * 2), BackgroundTransparency = 1, ZIndex = 7, Parent = whole }, Set)
	GamePaint.Put(ui, hub, "Shade", 2, 3, HUB * 2.5, HUB * 2.5, BLACK, { ZIndex = -1 })
	GamePaint.Put(ui, hub, "Disc", 0, 0, HUB * 2, HUB * 2, ui.Accent, { ImageColor3 = ui.Accent:Lerp(ui.White, 0.15), ZIndex = 0 })
	ui.Label(if key then "Set (" .. key .. ")" else "Set", 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = DARK, Parent = hub })
	for _, child in hub:GetDescendants() do if child.Name == "TextOutline" then child:Destroy() end end

	local last: number? = nil
	ui.Drag(whole, function(at)
		if not at then
			last, want = nil, turned
			return
		end
		local out = Vector2.new(at.X, at.Y) - whole.AbsolutePosition - whole.AbsoluteSize / 2
		if out.Magnitude < HUB * whole.AbsoluteSize.X / (RADIUS * 2) then
			last = nil
			return
		end
		local angle = math.deg(math.atan2(out.Y, out.X))
		if last then want -= ((angle - last + 180) % 360 - 180) / EACH end
		last = angle
	end)

	return {
		Key = function(pressed: string)
			if pressed == "Go" then Set()
			elseif pressed == "Left" or pressed == "Down" then want = math.round(math.min(want, turned)) - 1
			else want = math.round(math.max(want, turned)) + 1 end
		end,
		Step = function(t: number, dt: number)
			want = math.clamp(want, turned - TICKS, turned + TICKS)
			while math.abs(want - turned) >= 0.6 and not s.Over do
				local at = math.max(s.Last + gap + 1e-4, t - dt)
				if at > t then break end
				local way = math.sign(want - turned)
				if not ui.Press((turned + way) % TICKS, at) then break end
				turned += way
				local feel = HackGames.Feel(s)
				ui.Sound("Click", 1.7 - feel * 0.9, 0.35 + feel * 0.9)
				ui.Buzz("Tick")
				local on = feel > 0.99
				if on and not wasOn then
					ui.Sound("Clunk", 1.1, 0.7)
					ui.Buzz("Tap")
				end
				wasOn = on
			end
			felt += (HackGames.Feel(s) - felt) * math.min(1, dt * 16)
			seen += (turned - seen) * math.min(1, dt * 24)
			local tremble = if felt > 0.4 and not ui.Calm then (felt - 0.4) * 2.2 else 0
			face.Rotation = -seen * EACH + math.sin(t * 90) * tremble * 0.4
			whole.Position = UDim2.fromOffset(middle.X + math.sin(t * 83) * tremble, middle.Y + 4)
			ring.BackgroundColor3 = ui.Dim:Lerp(if felt > 0.93 then ui.White else ui.Accent, felt)
			local across = (RADIUS + 3 + felt * 5) * 2
			ring.Size = UDim2.fromOffset(across, across)
			for i, bolt in bolts do bolt.Line.Color = if i <= s.Done then ui.Accent elseif i == s.Done + 1 then ui.White else ui.Dim end
			mark.BackgroundColor3 = ui.Accent:Lerp(ui.White, felt)
			local level = felt * #lamps + (if felt > 0.05 then math.sin(t * 21) * 0.4 else 0)
			for i, lamp in lamps do lamp.BackgroundColor3 = if i <= level + 0.5 then (if i == #lamps then ui.White else ui.Accent) else DARK end
		end,
	}
end
