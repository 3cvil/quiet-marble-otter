--!strict


local GamePaint = require(script.Parent:WaitForChild("GamePaint"))
local Rules = require(script.Parent:WaitForChild("HomeGameRules"):WaitForChild("Nails"))

local NailArt = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local STEEL = Color3.fromRGB(196, 200, 208)
NailArt.Tip = Color3.fromRGB(226, 208, 196)

function NailArt.Colour(rgb: { number }): Color3 return Color3.fromRGB(rgb[1], rgb[2], rgb[3]) end


function NailArt.Shape(ui: any, parent: Instance, x: number, y: number, wide: number, tall: number, colour: Color3, round: number?, props: { [string]: any }?): any
	local shape = ui.Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = colour, BorderSizePixel = 0 })
	for name, value in props or {} do shape[name] = value end
	ui.Round(shape, if round then UDim.new(0, round) else nil)
	shape.Parent = parent
	return shape
end
local Shape = NailArt.Shape


local function Rounded(ui: any, object: Instance, edge: number)
	local dark = Color3.new(edge, edge, edge)
	ui.Make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, dark), ColorSequenceKeypoint.new(0.35, WHITE), ColorSequenceKeypoint.new(0.6, WHITE), ColorSequenceKeypoint.new(1, dark) }), Parent = object })
end




local PATTERNS: { [string]: (any, Instance, number, number, Color3, Color3) -> () } = {
	Tips = function(ui, parent, wide, tall, base, accent)
		Shape(ui, parent, 0, -tall * 0.3, wide * 1.1, tall * 0.4, accent, 0)
		Shape(ui, parent, 0, tall * 0.28, wide * 1.15, tall, base, wide * 0.57)
	end,
	Dots = function(ui, parent, wide, tall, _, accent)
		for _, at in { { -0.24, -0.27 }, { 0.24, -0.27 }, { 0, 0 }, { -0.24, 0.27 }, { 0.24, 0.27 } } do Shape(ui, parent, at[1] * wide, at[2] * tall, wide * 0.22, wide * 0.22, accent) end
	end,
	Stripes = function(ui, parent, wide, tall, _, accent)
		for i = -1, 1 do Shape(ui, parent, 0, i * tall * 0.31, wide * 1.7, wide * 0.17, accent, 0, { Rotation = -35 }) end
	end,
	Glitter = function(ui, parent, wide, tall, _, accent)
		for i = 1, 46 do
			local size = wide * (0.035 + i * 7 % 5 * 0.013)
			Shape(ui, parent, (i * 0.618 % 1 - 0.5) * wide, (i / 47 - 0.5) * tall, size, size, if i % 3 == 0 then WHITE else accent, 1, { Rotation = i * 40 })
		end
	end,
	Half = function(ui, parent, wide, tall, _, accent)
		Shape(ui, parent, wide * 0.42, tall * 0.3, wide * 2, tall * 0.9, accent, 0, { Rotation = -50 })
	end,
}

export type Nail = { Frame: any, Coat: any, Art: any, Rim: any, Gloss: any, Paint: (Color3, { Pattern: string, Accent: { number } }?, boolean?) -> (), Sweep: () -> () }


function NailArt.Nail(ui: any, parent: Instance, x: number, y: number, turn: number, wide: number, tall: number, round: number): Nail
	local rim = Shape(ui, parent, x, y, wide + math.max(wide * 0.04, 2), tall + math.max(wide * 0.04, 2), Color3.fromRGB(14, 14, 16), round * 1.03, { Rotation = turn })

	local frame = ui.Make("CanvasGroup", { Name = "Nail", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = NailArt.Tip, BorderSizePixel = 0, Parent = rim })
	ui.Round(frame, UDim.new(0, round))
	local coat = ui.Make("Frame", { Name = "Coat", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BorderSizePixel = 0, Parent = frame })
	local art = ui.Make("Frame", { Name = "Art", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = frame })
	GamePaint.Put(ui, frame, "Bend", 0, 0, wide, tall, BLACK, { Name = "Shade", ZIndex = 4 })
	local gloss = GamePaint.Put(ui, frame, "Gloss", 0, 0, wide, tall, WHITE, { Name = "Gloss", ZIndex = 5, ImageTransparency = 0.45 })

	local nail: any = { Frame = frame, Coat = coat, Art = art, Rim = rim, Gloss = gloss }

	function nail.Sweep()
		if ui.Calm then return end
		local band = Shape(ui, frame, -wide, 0, wide * 0.4, tall * 1.5, WHITE, 0, { Rotation = 20, BackgroundTransparency = 0.45, ZIndex = 6 })
		ui.Tween(band, 0.35, { Position = UDim2.new(0.5, wide * 1.2, 0.5, 0) })
		task.delay(0.4, function() band:Destroy() end)
	end

	function nail.Paint(colour: Color3, look: { Pattern: string, Accent: { number } }?, still: boolean?)
		coat.BackgroundColor3, gloss.ImageTransparency = colour, 0
		art:ClearAllChildren()
		if look then PATTERNS[look.Pattern](ui, art, wide, tall, colour, NailArt.Colour(look.Accent)) end
		if still or ui.Calm then
			coat.Size = UDim2.fromScale(1, 1)
			return
		end
		coat.Size, art.Visible = UDim2.fromScale(1, 0), false
		ui.Tween(coat, 0.18, { Size = UDim2.fromScale(1, 1) })
		task.delay(0.16, function()
			if not art.Parent then return end
			art.Visible = true
			nail.Sweep()
		end)
	end
	return nail
end



local DESKS = { Color3.fromRGB(58, 61, 66), Color3.fromRGB(82, 56, 38), Color3.fromRGB(50, 62, 68), Color3.fromRGB(74, 66, 60) }
local BOARD, SLOT = Color3.fromRGB(30, 31, 35), Color3.fromRGB(17, 18, 20)


local function Box(x: number, y: number, wide: number, tall: number, round: number, turn: number?): { { number } }
	local line, angle = {}, math.rad(turn or 0)
	for corner = 0, 3 do
		local cx, cy = (wide / 2 - round) * (if corner == 0 or corner == 3 then 1 else -1), (tall / 2 - round) * (if corner < 2 then 1 else -1)
		for i = 0, 10 do
			local at = (corner + i / 10) * math.pi / 2
			local px, py = cx + math.cos(at) * round, cy + math.sin(at) * round
			table.insert(line, { x + px * math.cos(angle) - py * math.sin(angle), y + px * math.sin(angle) + py * math.cos(angle) })
		end
	end
	return line
end


function NailArt.Ground(canvas: any, kind: string, desk: number)
	local colour, wood = DESKS[desk], desk == 2
	canvas.Cover(colour, { Grain = if wood then 0.12 else 0.3, Pattern = if wood then function(x: number, y: number): Color3?
		local ring = math.noise(x * 0.012, y * 0.09, 3) * 7 + math.noise(x * 0.05, y * 0.7, 9) * 0.6
		return colour:Lerp(BLACK, 0.12 + 0.3 * math.abs(ring % 1 - 0.5))
	end else nil })
	local plate = { Rise = 5, Round = 4, Shade = 14, Dark = 0.6, Grain = 0.05, Shine = 0.25 }
	local cut = { Rise = 0.05, Round = 1, Shade = 0.5, Dark = 0.1, Grain = 0.25 }
	if kind == "Stand" then
		canvas.Shape(Box(-12, 6, 296, 222, 16), BOARD, 0, plate)
		for _, nail in Rules.Hand do canvas.Shape(Box(nail[1], nail[2], nail[4] + 11, nail[5] + 11, nail[4] * 0.5, nail[3]), SLOT, 2.4, cut) end
		for _, x in { -148, 124 } do
			for _, y in { -93, 105 } do canvas.Shape(Box(x, y, 8, 8, 4), Color3.fromRGB(176, 146, 84), 5, { Rise = 1.6, Round = 2.4, Shade = 2, Shine = 0.7 }) end
		end
	elseif kind == "Block" then
		canvas.Shape(Box(0, 0, 178, 232, 22), BOARD, 0, plate)
		canvas.Shape(Box(0, 0, Rules.Big.Wide + 16, Rules.Big.Tall + 16, Rules.Big.Round + 7), SLOT, 2.4, cut)
	else
		canvas.Shape(Box(0, -48, 154, 154, 77), Color3.fromRGB(214, 212, 206), 0, { Rise = 6, Round = 9, Shade = 14, Dark = 0.6, Shine = 0.5 })
	end
end


function NailArt.Set(ui: any, parent: Instance): { Nail }
	local nails = {}
	for i, nail in Rules.Hand do nails[i] = NailArt.Nail(ui, parent, nail[1], nail[2], nail[3], nail[4], nail[5], nail[4] * 0.42) end
	return nails
end

function NailArt.Close(ui: any, parent: Instance): Nail
	local big = Rules.Big
	return NailArt.Nail(ui, parent, 0, 0, 0, big.Wide, big.Tall, big.Round)
end




function NailArt.Tool(ui: any, parent: Instance, kind: string, colour: Color3): any
	local tool = ui.Make("Frame", { Name = "Tool", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 20, Parent = parent })
	local turn = 145
	local along = Vector2.new(math.sin(math.rad(turn)), -math.cos(math.rad(turn)))
	local function Part(from: number, long: number, wide: number, tint: Color3, round: number?): any
		local at = along * (from + long / 2)
		local part = Shape(ui, tool, at.X, at.Y, wide, long, tint, round, { Rotation = turn })
		Rounded(ui, part, 0.6)
		return part
	end
	if kind == "Bud" then
		Part(8, 78, 5, Color3.fromRGB(236, 224, 200), 2)
		Part(-10, 24, 18, Color3.fromRGB(240, 238, 232))
	else
		local thin = kind == "Thin"
		Part(30, 74, if thin then 9 else 15, Color3.fromRGB(38, 34, 44), 5)
		Part(if thin then 16 else 20, 16, if thin then 6 else 10, STEEL, 2)
		Part(-3, if thin then 22 else 28, if thin then 6 else 17, colour, if thin then 3 else 7)
	end
	return tool
end


function NailArt.Bottle(ui: any, parent: Instance, colour: Color3)
	local models = game:GetService("ReplicatedStorage"):FindFirstChild("GameModels")
	local model = models and models:FindFirstChild("Polish")
	if typeof(model) ~= "Instance" then
		Shape(ui, parent, 0, -20, 19, 36, BOARD, 5)
		Shape(ui, parent, 0, 19, 46, 36, colour, 11)
		return
	end
	local picture = ui.Make("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(88, 88), BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(140, 138, 138), LightColor = Color3.fromRGB(255, 248, 236), LightDirection = Vector3.new(0.5, -0.6, -0.8) })
	picture.CurrentCamera = ui.Make("Camera", { FieldOfView = 24, CFrame = CFrame.new(0, 0.35, 2.75) * CFrame.Angles(-0.12, 0, 0), Parent = picture })
	local copy = (model :: Model):Clone()
	for _, part in copy:GetDescendants() do if part:IsA("BasePart") and part.Name == "Colour" then part.Color = colour end end
	copy:PivotTo(CFrame.Angles(0, math.rad(20), 0))
	copy.Parent = picture
	picture.Parent = parent
end


function NailArt.Gem(ui: any, parent: Instance, x: number, y: number, colour: Color3): any
	local gem = GamePaint.Put(ui, parent, "Gem", x, y, 22, 22, colour, { ImageColor3 = colour, ZIndex = 15 })
	GamePaint.Put(ui, gem, "Shade", 2, 3, 30, 30, BLACK, { ImageTransparency = 0.4, ZIndex = 0 })
	return gem
end

return NailArt
