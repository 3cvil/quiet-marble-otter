--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DragTool = require(script.Parent.Parent:WaitForChild("DragTool"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Ironing"))
local GameCanvas = require(script.Parent.Parent:WaitForChild("GameCanvas"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local ShirtArt = require(script.Parent.Parent:WaitForChild("ShirtArt"))
local Shape = require(script.Parent.Parent:WaitForChild("NailArt")).Shape

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local LIFT = 42
local HOME = Vector2.new(-178, 78)
local REST = 0.7
local WARM = 0.45
local ENOUGH = 0.65
return function(ui: any)
	local Make, shirt = ui.Make, ui.Puzzle
	local cloth, trim = ShirtArt.Cloths[shirt.Colour][1], ShirtArt.Cloths[shirt.Colour][2]
	local shade = cloth:Lerp(BLACK, 0.3)
	local top = -Rules.Body[4] / 2
	local sleeve = (Rules.Sleeves :: any)[shirt.Sleeve]
	local body = Rules.Body
	local state = Rules.New(shirt)



	local desk = Make("ImageLabel", { Name = "Desk", Active = true, Size = UDim2.fromOffset(Rules.Table[1], Rules.Table[2]), BackgroundColor3 = Color3.fromRGB(80, 89, 98), BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })
	local canvas = GameCanvas.New(Rules.Table[1], Rules.Table[2], 1.2, WHITE)
	ShirtArt.Shirt(canvas, shirt, cloth, trim)
	canvas.Show(desk, function(ok: boolean)
		if ok then return end
		for _, side in { -1, 1 } do
			local x, y = Rules.OnSleeve(sleeve, side, 0, 0)
			Shape(ui, desk, x, y, sleeve.Wide, sleeve.Long, cloth, 6, { Rotation = -side * sleeve.Turn, ZIndex = 0 })
		end
		Shape(ui, desk, body[1], body[2], body[3], body[4], cloth, 14, { ZIndex = 0 })
		for _, box in shirt.Keep do Shape(ui, desk, box[1], box[2], box[3] - 6, box[4] - 6, trim, 6, { ZIndex = 0 }) end
	end)

	local keeps: { any } = {}
	for i, box in shirt.Keep do
		local pocket = i == #shirt.Keep and shirt.Pocket ~= 0
		keeps[i] = Shape(ui, desk, box[1], box[2], if pocket then box[3] else 13, if pocket then box[4] else 13, WHITE, if pocket then 4 else nil, { Name = if pocket then "Pocket" else "Button" .. i, BackgroundTransparency = 1, ZIndex = 6 })
		ui.Line(keeps[i], shade, 1.4).Transparency = 1
	end


	local folds: { any } = {}
	for i, crease in state.Creases do
		folds[i] = GameCanvas.Crease(ui, desk, crease.Dots)
		if not folds[i] then
			local marks = {}
			for n, dot in crease.Dots do marks[n] = Shape(ui, desk, dot[1], dot[2], 9, 5, shade, nil, { ZIndex = 5 }) end
			folds[i] = function(flat: { boolean }, _: boolean) for n, mark in marks do mark.Visible = not flat[n] end end
		end
		folds[i](crease.Flat, crease.Turns == 2)
	end



	local iron = Make("Frame", { Name = "Iron", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(44, 80), BackgroundTransparency = 1, ZIndex = 12, Parent = desk })
	local shadow = GamePaint.Put(ui, iron, "Shade", 6, 10, 74, 108, BLACK, { Name = "Shadow", ImageTransparency = 1 })
	local glow = GamePaint.Put(ui, iron, "Glow", 0, 0, 110, 140, ui.Red, { Name = "Glow", ImageColor3 = ui.Red, ImageTransparency = 1, ZIndex = 2 })
	local models = ReplicatedStorage:FindFirstChild("GameModels")
	local model = models and models:FindFirstChild("Iron")
	if typeof(model) == "Instance" then
		local picture = Make("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 8), Size = UDim2.fromOffset(116, 116), BackgroundTransparency = 1, ZIndex = 3,
			Ambient = Color3.fromRGB(120, 120, 122), LightColor = Color3.fromRGB(255, 246, 232), LightDirection = Vector3.new(0.4, -0.45, -0.75) })
		picture.CurrentCamera = Make("Camera", { FieldOfView = 24, CFrame = CFrame.new(0, 0, 2.75), Parent = picture })
		picture.Parent = iron
		local copy = (model :: Model):Clone()
		copy:PivotTo(CFrame.Angles(math.rad(80), 0, 0))
		copy.Parent = picture
	else
		Shape(ui, iron, 0, 0, 38, 76, Color3.fromRGB(38, 120, 128), 16, { ZIndex = 3 })
	end
	local lamp = Shape(ui, iron, 0, -26, 5, 5, ui.Green, nil, { Name = "Lamp", ZIndex = 5 })
	local function Heat(hot: number)
		glow.ImageTransparency = 1 - hot
		lamp.BackgroundColor3 = if hot > 0.5 then ui.Red elseif hot > 0 then ui.Amber else ui.Green
	end
	Heat(0)


	local rub = Make("Sound", { SoundId = "rbxassetid://9120205039", Looped = true, Volume = 0, PlaybackSpeed = 0.8, Parent = ui.Body })
	local steam = Make("Sound", { SoundId = "rbxassetid://9112906396", Looped = true, Volume = 0, PlaybackSpeed = 0.9, Parent = ui.Body })
	rub:Play()
	steam:Play()
	local ironAt: Vector2? = nil



	local done = Make("TextButton", { Name = "Button", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -6), Size = UDim2.fromOffset(84, 46), BackgroundColor3 = WHITE, BorderSizePixel = 0, AutoButtonColor = false, Selectable = false, Visible = false, ZIndex = 14,
		Text = "Done", TextSize = 18, TextColor3 = BLACK, FontFace = Font.new("rbxassetid://16658237174", Enum.FontWeight.Bold), Parent = desk })
	ui.Round(done, UDim.new(0, 6))
	local said = ui.Label("", 20, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(104, 28), BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 30, Parent = desk })
	ui.Round(said)

	local played, rest = 0, nil :: number?
	local function Playing(): boolean return rest == nil end
	local function Finished()
		if rest then return end
		rest = math.max(REST, Rules.Least + 0.5 - played)
		rub.Volume, steam.Volume, done.Visible = 0, 0, false
		local share = Rules.Share(state)
		local grade = if share >= 0.85 then 3 elseif share >= 0.5 then 2 else 1
		said.Text, said.TextColor3, said.Visible = ({ "Poor", "Good", "Perfect" })[grade], ({ ui.Red, ui.Amber, ui.Green })[grade], true
		ui.Sound("Cloth", 1)
		if grade == 1 or ui.Calm then return end
		for i = -1, 1 do
			local band = Shape(ui, desk, body[1] + i * 46, top, 34, 16, WHITE, nil, { BackgroundTransparency = 0.45, ZIndex = 11 })
			ui.Tween(band, 0.5, { Position = UDim2.new(0.5, body[1] + i * 46, 0.5, body[2] - top), BackgroundTransparency = 1 })
		end
	end

	ui.Pressed(done, Finished)

	local puffed = 0
	local function Steam(count: number)
		if ui.Calm or os.clock() - puffed < 0.07 then return end
		puffed = os.clock()
		local at = iron.Position
		for _ = 1, count do
			local puff = GamePaint.Put(ui, desk, "Mist", 0, 0, 20, 20, WHITE, { Position = at + UDim2.fromOffset(math.random(-20, 20), math.random(-24, 10)), ImageTransparency = 0.35, ZIndex = 11 })
			ui.Tween(puff, 0.55, { Position = puff.Position + UDim2.fromOffset(math.random(-10, 10), -26), Size = UDim2.fromOffset(52, 52), ImageTransparency = 1 })
			task.delay(0.6, function() puff:Destroy() end)
		end
	end
	local function Wince(keep: any)
		ui.Sound("Clunk", 0.5)
		ui.Thud()
		local line = keep:FindFirstChildOfClass("UIStroke")
		line.Color, line.Transparency, line.Thickness = ui.Red, 0, 3
		ui.Tween(line, 0.8, { Transparency = 1, Thickness = 1.4 })
	end



	local answer: { number } = {}
	local last: Vector2?, passing = nil, false
	local still, scorch = 0, nil :: any


	local turns: { number }, left: { number } = {}, {}
	for i, crease in state.Creases do turns[i], left[i] = crease.Turns, crease.Left end
	local gone = 0
	local function Flatten()
		for i, crease in state.Creases do
			if crease.Turns == turns[i] then
				if left[i] ~= crease.Left then
					left[i] = crease.Left
					folds[i](crease.Flat, crease.Turns == 2)
				end
				continue
			end
			turns[i], left[i] = crease.Turns, crease.Left
			folds[i](if crease.Turns == 0 then table.create(#crease.Dots, true) else crease.Flat, crease.Turns == 2)
			ui.Tap()
			if crease.Turns == 0 then
				gone += 1
				steam.Volume = 0.3
				Steam(4)
			end
		end
		if state.Done >= state.All * ENOUGH and Playing() then done.Visible = true end
	end
	local function Note(to: Vector2)
		local before = last
		last = to
		if not before then
			table.insert(answer, Rules.Pack(to.X, to.Y, true, 0))
			local _, hit = Rules.Go(state, answer[#answer])
			if hit then Wince(keeps[hit]) end
			passing = false
		else
			local point = Rules.Pack(to.X, to.Y, false, 0)
			local did, hit = Rules.Go(state, point)
			if hit then Wince(keeps[hit]) end
			if not did and not state.On then
				passing = true
				return
			end
			if passing then table.insert(answer, Rules.Pack(before.X, before.Y, true, 0)) end
			passing = false
			table.insert(answer, point)
			if did then Steam(1) end
		end
		Flatten()
		if state.Done >= state.All or #answer >= Rules.MostPoints - 2 then Finished() end
	end
	local function Cool()
		still = 0
		Heat(0)
		if scorch then
			scorch:Destroy()
			scorch = nil
		end
	end

	local drag: DragTool.DragTool
	drag = DragTool(ui, desk, Rules.Table, LIFT, Playing)
	drag.Take(iron, HOME, {
		Moved = function(to: Vector2, fresh: boolean)
			if fresh then
				last = nil
				shadow.ImageTransparency = 0.35
			end
			if last and (to - last).Magnitude < Rules.Gap then return end
			Cool()
			Note(to)
		end,
		Lifted = function()
			if last and drag.Spot ~= last and Playing() then Note(drag.Spot) end
			shadow.ImageTransparency = 1
			Cool()
		end,
	})

	return {
		Key = function(key: string)
			if not Playing() then return end
			if key ~= "Go" then drag.Key(key) elseif done.Visible then Finished() end
		end,
		Step = function(dt: number)
			played += dt
			if rest then
				rest -= dt
				if rest <= 0 then ui.Finish() end
				return
			end
			drag.Step(dt)
			local spot = Vector2.new(iron.Position.X.Offset, iron.Position.Y.Offset)
			local pace = if drag.Finger and ironAt and dt > 0 then (spot - ironAt).Magnitude / dt else 0
			ironAt = spot
			rub.Volume += (math.clamp(pace / 350, 0, 1) * 1.1 - rub.Volume) * math.min(dt * 12, 1)
			steam.Volume = math.max(steam.Volume - dt * 0.6, 0)
			local at = last
			if not drag.Finger or not at or not Rules.OnCloth(shirt, at.X, at.Y) then return end
			still += dt
			local hot = math.clamp((still - WARM) / (Rules.Burn - WARM), 0, 1)
			if hot <= 0 then return end
			if not scorch then
				scorch = GamePaint.Put(ui, desk, "Scorch", at.X, at.Y - 2, 42, 82, Color3.fromRGB(96, 52, 18), { Name = "Scorch", ZIndex = 7 })
				steam.Volume = 0.25
			end
			scorch.ImageTransparency = 1 - hot * 0.7
			Heat(hot)
			Steam(1)
			if hot < 1 then return end

			local point = Rules.Pack(at.X, at.Y, true, math.ceil(Rules.Burn * 10))
			table.insert(answer, point)
			Rules.Go(state, point)
			Flatten()
			passing = false
			scorch.ImageTransparency = 0
			scorch, still = nil, 0
			ui.Sound("Clunk", 0.45)
			ui.Thud()
			if #answer >= Rules.MostPoints - 2 then Finished() end
		end,
		Answer = function(): { any }? return if #answer > 0 then { answer } else nil end,
	}
end
