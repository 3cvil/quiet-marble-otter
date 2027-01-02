--!strict

local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Trim"))

local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local GamePicture = require(script.Parent.Parent:WaitForChild("GamePicture"))

local REACH = 60
local WHITE, BLACK, STEM = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB(78, 104, 46)
local LONG, WIDE = 94, 58

return function(ui: any)
	local Make, puzzle = ui.Make, ui.Puzzle
	local bed = Make("Frame", { Name = "Bed", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(40, 28, 20), BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })

	local picture = GamePicture.New(ui, bed, { Unit = 0.05, Wide = ui.Size.X, Tall = ui.Size.Y, Ambient = Color3.fromRGB(104, 100, 108), From = Vector3.new(0.45, -0.62, -0.64) })
	picture.Box(0, 0, -20, 470, 270, 10, { Color = Color3.fromRGB(92, 66, 46), Material = Enum.Material.Ground })
	for _, side in { -1, 1 } do
		picture.Box(side * 215, 0, -6, 10, 250, 24, { Color = Color3.fromRGB(28, 29, 31) })
		picture.Box(0, side * 117, -6, 440, 10, 24, { Color = Color3.fromRGB(28, 29, 31) })
	end
	for i = 1, 26 do
		local wide = 5 + i * 37 % 9
		picture.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * wide * picture.Unit, Position = picture.Place(i * 251 % 391 - 195, i * 89 % 205 - 102, -15 * picture.Unit), Color = if i % 3 == 0 then Color3.fromRGB(118, 108, 96) else Color3.fromRGB(58, 41, 29), Material = if i % 3 == 0 then Enum.Material.Slate else Enum.Material.Ground })
	end
	picture.Disc(0, 0, 0, 13, 30, { Color = STEM, Material = Enum.Material.SmoothPlastic })

	local dead: { [number]: boolean }, togo = {}, #puzzle.Dead
	for _, leaf in puzzle.Dead do dead[leaf] = true end
	local cut: { number } = {}
	local leaves: { [number]: any }, shades: { [number]: any } = {}, {}

	local function Cut(leaf: number)
		local shape = leaves[leaf]
		if not shape then return end
		leaves[leaf] = nil
		table.insert(cut, leaf)
		if dead[leaf] then
			togo -= 1
			ui.Sound("Click", 1.3 + #cut * 0.06)
			ui.Tap()
		else
			shape.ImageColor3 = Color3.new(1, 0.45, 0.4)
			ui.Sound("Clunk", 0.5)
			ui.Thud()
		end
		if ui.Calm then
			shape.Visible, shades[leaf].Visible = false, false
		else
			shape.ZIndex = 6
			ui.Tween(shape, 0.35, { Position = shape.Position + UDim2.fromOffset(0, 46), Rotation = shape.Rotation + 50, ImageTransparency = 1 })
			ui.Tween(shades[leaf], 0.2, { ImageTransparency = 1 })
		end
		if togo == 0 then ui.Finish() end
	end

	for i, place in Rules.Leaves do
		local brown = dead[i] == true
		local x, y, high = place[1], place[2], i > 8
		local turn = place[3] + (if brown then 12 else i * 37 % 13 - 6)

		local foot = Vector2.new(x, y) - Vector2.new(math.cos(math.rad(turn)), math.sin(math.rad(turn))) * LONG * 0.36
		picture.Rod(nil, picture.Place(0, 0, 0.2), picture.Place(foot.X, foot.Y, if high then 0.5 else 0), 3.2, { Color = if brown then Color3.fromRGB(120, 98, 48) else STEM, Material = Enum.Material.SmoothPlastic })
		local kind, z = "Leaf" .. (if brown then 3 else 1) + i % 2, if high then 4 else 2
		shades[i] = GamePaint.Put(ui, bed, kind, x + 5, y + 7, LONG, WIDE, BLACK, { Rotation = turn, ImageColor3 = BLACK, ImageTransparency = 0.5, ZIndex = z })
		local shape = GamePaint.Put(ui, bed, kind, x, y, LONG, WIDE, if brown then Color3.fromRGB(176, 136, 50) else Color3.fromRGB(60, 116, 46), { Name = "Leaf" .. i, Rotation = turn, ImageColor3 = WHITE:Lerp(BLACK, if high then 0 else 0.12), ZIndex = z + 1 })
		leaves[i] = shape
		local hit = Make("TextButton", { Name = "Hit" .. i, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, place[1], 0.5, place[2]), Size = UDim2.fromOffset(REACH, REACH), BackgroundTransparency = 1,
			AutoButtonColor = false, Selectable = false, ZIndex = 7, Parent = bed })
		ui.Pressed(hit, function() Cut(i) end)
	end


	local on = 9
	local ring = Make("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(REACH, REACH), BackgroundTransparency = 1, ZIndex = 8, Visible = ui.OnPad(), Parent = bed })
	ui.Round(ring)
	ui.Line(ring, Color3.new(1, 1, 1), 3)
	local function Put(leaf: number)
		on = leaf
		ring.Position = UDim2.new(0.5, Rules.Leaves[leaf][1], 0.5, Rules.Leaves[leaf][2])
	end
	Put(on)
	local WAYS = { Left = { -1, 0 }, Right = { 1, 0 }, Up = { 0, -1 }, Down = { 0, 1 } }
	local function Go(key: string)
		if ring.Visible then Put(Rules.Next(on, WAYS[key][1], WAYS[key][2])) else ring.Visible = true end
	end

	return {
		Key = function(key: string)
			if key ~= "Go" then Go(key) elseif ring.Visible then Cut(on) else ring.Visible = true end
		end,
		Flick = Go,
		Step = function() end,
		Answer = function(): { number }? return if #cut > 0 then cut else nil end,
	}
end
