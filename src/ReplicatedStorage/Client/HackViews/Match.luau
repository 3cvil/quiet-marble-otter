
return function(ui: any)
	local New, p, s = ui.New, ui.Puzzle, ui.State
	local wide = ui.Size.X / #p.Signal


	local function Bars(parent: Instance, piece: { number }, colour: Color3): { Frame }
		local bars = {}
		for i, tall in piece do
			bars[i] = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((i - 0.5) / #piece, 0.5), Size = UDim2.new(0, 6, tall / 6 * 0.82, 0),
				BackgroundColor3 = colour, BorderSizePixel = 0, Parent = parent })
			ui.Round(bars[i], 3)
		end
		return bars
	end
	local function Paint(bars: { Frame }, colour: Color3) for _, bar in bars do bar.BackgroundColor3 = colour end end

	local parts = {}
	for i, piece in p.Signal do
		local box = New("Frame", { Name = "Part", Position = UDim2.fromOffset((i - 1) * wide + 3, 6), Size = UDim2.fromOffset(wide - 6, 74), BackgroundColor3 = ui.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = ui.Body })
		ui.Round(box, 4)
		parts[i] = { Box = box, Bars = Bars(box, piece, ui.Dim), Line = ui.Line(box, ui.Dim, 1) }
	end

	local tiles = {}
	local function Pick(i: number)
		local at = s.At
		local result = ui.Press(i)
		if not result then return end
		local tile = tiles[i]
		if result == "bad" or result == "lost" then
			Paint(tile.Bars, ui.Red)
			task.delay(0.35, Paint, tile.Bars, ui.White)
			return
		end
		ui.Sound("Click", 0.9)
		ui.Sound("Ping", 0.9 + at * 0.12)
		ui.Buzz("Tap")

		tile.Button.BackgroundTransparency, tile.Line.Transparency = 0.94, 0.8
		for _, bar in tile.Bars do bar.Visible = false end
		local part = parts[at]
		Paint(part.Bars, ui.Accent)
		local fly = New("Frame", { Name = "Fly", Position = tile.Button.Position, Size = tile.Button.Size, BackgroundTransparency = 1, ZIndex = 9, Parent = ui.Body })
		Bars(fly, p.Tiles[i], ui.White)
		ui.Tween(fly, 0.16, { Position = part.Box.Position, Size = part.Box.Size }).Completed:Once(function() fly:Destroy() end)
		part.Box.BackgroundTransparency = 0.4
		ui.Tween(part.Box, 0.5, { BackgroundTransparency = 0.88 })
	end
	local across = math.ceil(#p.Tiles / 2)
	local buttons, tileWide = {}, (ui.Size.X - 6 - (across - 1) * 8) / across
	for i, piece in p.Tiles do
		local x, y = (i - 1) % across, (i - 1) // across
		local button = ui.Button({ Name = "Tile", Position = UDim2.fromOffset(3 + x * (tileWide + 8), 90 + y * 75), Size = UDim2.fromOffset(tileWide, 68), BackgroundColor3 = ui.White, BackgroundTransparency = 0.9, Parent = ui.Body },
			function() Pick(i) end)
		ui.Round(button, 6)
		buttons[i] = button
		tiles[i] = { Button = button, Bars = Bars(button, piece, ui.White), Line = ui.Line(button, ui.Dim, 1) }
	end

	return {
		Key = ui.Grid(buttons, across, 1, Pick),
		Step = function(t: number)
			for i, part in parts do
				if i == s.At then
					local beat = 0.5 + 0.5 * math.sin(t * 7)
					part.Line.Color, part.Line.Thickness = ui.Accent, 2 + beat
					part.Box.BackgroundTransparency = 0.92 - beat * 0.08
					Paint(part.Bars, ui.White)
				else
					part.Line.Color, part.Line.Thickness = if i < s.At then ui.Accent else ui.Dim, 1
				end
			end
		end,
	}
end
