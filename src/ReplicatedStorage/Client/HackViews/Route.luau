
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePaint = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GamePaint"))
local HackGames = require(ReplicatedStorage:WaitForChild("HackGames"))

local SIDES = { { 1, 0.5, 0 }, { 2, 1, 0.5 }, { 4, 0.5, 1 }, { 8, 0, 0.5 } }
local THICK = 7
local COPPER = Color3.fromRGB(150, 104, 62)

return function(ui: any)
	local New, p, s = ui.New, ui.Puzzle, ui.State
	local size = math.floor(math.min(ui.Size.Y / p.High, 72))
	local from = Vector2.new((ui.Size.X - size * p.Wide) / 2, (ui.Size.Y - size * p.High) / 2)

	GamePaint.Put(ui, ui.Body, "Board", 0, 0, ui.Size.X, ui.Size.Y, Color3.fromRGB(7, 24, 16), { ZIndex = 0 })

	local function Plug(row: number, right: boolean, colour: Color3): (Frame, any)
		local y = from.Y + (row - 0.5) * size
		local x = if right then ui.Size.X - from.X else 0
		local wire = New("Frame", { Name = "Wire", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(if right then x else 24, y), Size = UDim2.fromOffset(from.X - 24, THICK), BackgroundColor3 = colour, BorderSizePixel = 0, Parent = ui.Body })
		local plug = GamePaint.Put(ui, ui.Body, "Key", 0, 0, 36, 36, colour, { Name = "Plug", ImageColor3 = colour, Position = UDim2.fromOffset(if right then ui.Size.X - 24 else 24, y), ZIndex = 2 })
		ui.Round(plug, 7)
		GamePaint.Put(ui, plug, "Stud", 0, 0, 14, 14, COPPER, { ImageColor3 = Color3.fromRGB(214, 186, 120) })
		return wire, plug
	end
	Plug(p.From, false, ui.Accent)
	local lastWire, lastPlug = Plug(p.To, true, COPPER)
	local goal = ui.Line(lastPlug, ui.White, 2)

	local tiles, buttons = {}, {}
	local lit = 0
	local function Light(quiet: boolean?)
		local reached, across = HackGames.Flow(p, s.Tiles)
		for at, tile in tiles do
			local colour = if table.find(reached, at) then ui.Accent else COPPER
			for _, part in tile.Parts do part.BackgroundColor3 = colour end
		end
		if across then lastWire.BackgroundColor3, lastPlug.ImageColor3 = ui.Accent, ui.Accent end
		if #reached > lit and not quiet then
			ui.Sound("Ping", 0.8 + #reached * 0.07, 0.8)
			ui.Buzz("Tap")
		end
		lit = #reached
	end
	local function Turn(at: number)
		local tile = tiles[at]
		if not ui.Press(at) then return end
		tile.Angle += 90
		ui.Tween(tile.Wires, 0.1, { Rotation = tile.Angle })
		ui.Sound("Click", 1.2, 0.8)
		Light()
	end
	for at, sides in p.Tiles do
		local x, y = (at - 1) % p.Wide, (at - 1) // p.Wide
		local button = ui.Button({ Name = "Tile", Position = UDim2.fromOffset(from.X + x * size + 2, from.Y + y * size + 2), Size = UDim2.fromOffset(size - 4, size - 4), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, Parent = ui.Body },
			function() Turn(at) end)
		ui.Round(button, 3)
		ui.Line(button, ui.White, 1).Transparency = 0.86
		local wires = New("Frame", { Name = "Wires", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = button })
		local parts = {}
		for _, side in SIDES do
			if bit32.band(sides, side[1]) == 0 then continue end
			local upright = side[2] == 0.5
			table.insert(parts, New("Frame", { AnchorPoint = Vector2.new(side[2], side[3]), Position = UDim2.fromScale(side[2], side[3]),
				Size = if upright then UDim2.new(0, THICK, 0.5, 0) else UDim2.new(0.5, 0, 0, THICK), BorderSizePixel = 0, Parent = wires }))
		end
		local hub = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0, Parent = wires })
		ui.Round(hub)
		ui.Round(New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.fromRGB(8, 14, 11), BorderSizePixel = 0, Parent = hub }))
		table.insert(parts, hub)
		buttons[at] = button
		tiles[at] = { Parts = parts, Wires = wires, Angle = 0 }
	end
	Light(true)

	return {
		Key = ui.Grid(buttons, p.Wide, (p.From - 1) * p.Wide + 1, Turn),
		Step = function(t: number) goal.Transparency = 0.5 + 0.5 * math.sin(t * 6) end,
	}
end
