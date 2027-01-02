
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePaint = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GamePaint"))
local HackGames = require(ReplicatedStorage:WaitForChild("HackGames"))

local PAD, GAP = 72, 8
local STEEL = Color3.fromRGB(96, 99, 105)
local NOTES = { 0.75, 0.84, 0.94, 1, 1.12, 1.26, 1.33, 1.5, 1.68 }

return function(ui: any)
	local New, p, s = ui.New, ui.Puzzle, ui.State
	local left = (ui.Size.X - PAD * 3 - GAP * 2) / 2
	local top = (ui.Size.Y - PAD * 3 - GAP * 2) / 2

	GamePaint.Put(ui, ui.Body, "Steel", 0, 0, ui.Size.X, ui.Size.Y, Color3.fromRGB(48, 49, 54), { ZIndex = 0 })

	local dots = {}
	for _, x in { left / 2, ui.Size.X - left / 2 } do
		for i in p.Pads do
			local dot = GamePaint.Put(ui, ui.Body, "Stud", 0, 0, 13, 13, ui.Dim, { Name = "Dot", Position = UDim2.fromOffset(x, ui.Size.Y / 2 + ((#p.Pads + 1) / 2 - i) * 28) })
			table.insert(dots, { At = i, Dot = dot })
		end
	end

	local pads, buttons = {}, {}
	local red = 0
	local function Tap(i: number)
		local result = ui.Press(i)
		if not result then return end
		if result == "bad" or result == "lost" then
			red = os.clock() + 0.5
			return
		end
		pads[i].Glow = 1
		ui.Sound("Ping", NOTES[i])
		ui.Sound("Click", 1.3, 0.6)
		ui.Buzz("Tap")
		if result == "round" then task.delay(0.12, ui.Sound, "Ping", 2, 0.7) end
	end
	for i = 1, 9 do
		local x, y = (i - 1) % 3, (i - 1) // 3
		local button = ui.Button({ Name = "Pad", Position = UDim2.fromOffset(left + x * (PAD + GAP), top + y * (PAD + GAP)), Size = UDim2.fromOffset(PAD, PAD), BackgroundTransparency = 1, Parent = ui.Body }, function() Tap(i) end)
		GamePaint.Put(ui, button, "Shade", 2, 5, PAD * 1.35, PAD * 1.35, Color3.new(), { ZIndex = -1 })
		local glow = GamePaint.Put(ui, button, "Glow", 0, 0, PAD * 1.9, PAD * 1.9, ui.Accent, { ImageColor3 = ui.Accent, ImageTransparency = 1, ZIndex = 0 })
		local cap = GamePaint.Put(ui, button, "Key", 0, 0, PAD, PAD, STEEL, { ImageColor3 = STEEL })
		ui.Round(cap, 9)
		buttons[i] = button
		pads[i] = { Button = button, Top = cap, Shine = glow, Line = ui.Line(cap, ui.Dim, 1.5), Glow = 0 }
	end

	local shown: number? = nil
	return {
		Key = ui.Grid(buttons, 3, 5, Tap),
		Step = function(t: number, dt: number)
			local now, open = HackGames.Showing(s, t)
			if now ~= shown then
				shown = now
				if now then ui.Sound("Ping", NOTES[now]) end
			end
			local wrong = os.clock() < red
			for i, pad in pads do
				pad.Glow = if i == now then 1 else math.max(0, pad.Glow - dt * 5)
				pad.Top.ImageColor3 = if wrong then ui.Red else (if open then STEEL:Lerp(ui.White, 0.2) else STEEL):Lerp(ui.Accent, pad.Glow)
				pad.Shine.ImageTransparency = 1 - pad.Glow * 0.7
				pad.Line.Color = if wrong then ui.Red elseif open then ui.Accent else ui.Dim
			end
			for _, dot in dots do
				dot.Dot.ImageColor3 = if dot.At <= s.At then ui.Accent else ui.Dim
				dot.Dot.ImageTransparency = if dot.At <= s.Long then 0 else 0.75
			end
		end,
	}
end
