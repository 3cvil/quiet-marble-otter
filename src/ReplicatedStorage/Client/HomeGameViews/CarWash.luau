--!strict


local DragTool = require(script.Parent.Parent:WaitForChild("DragTool"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("CarWash"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local GamePicture = require(script.Parent.Parent:WaitForChild("GamePicture"))
local Shape = require(script.Parent.Parent:WaitForChild("NailArt")).Shape

local WHITE, BLACK, RGB = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB
local SUDS, WATER = RGB(236, 242, 248), RGB(196, 224, 240)
local LONG, HIGH = 360, 190
local LIFT = 34
local REST = 0.55
local ENOUGH = 0.6
local MOST_FOAM = 60
local DIRTS = { { "Mud1", "Mud2" }, { "Tar1" }, { "Tar2" } }
local PLAIN = { RGB(96, 72, 46), RGB(20, 20, 22), RGB(20, 20, 22) }

local SIDES: { [string]: { number } } = { Car = { -14, -42, 32 }, Sports = { -6, -36, 32 }, Truck = { -24, -48, 30 }, Bike = { -20, -40, 50 } }

return function(ui: any)
	local Make, puzzle = ui.Make, ui.Puzzle
	local hose, count = Rules.Hose, Rules.Dirty
	local desk = Make("Frame", { Name = "Desk", Active = true, Size = UDim2.fromOffset(Rules.Table[1], Rules.Table[2]), BackgroundColor3 = BLACK, BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })



	local picture: GamePicture.Picture, unit, long = nil :: any, 0.06, LONG
	local function Stage()
		local copy = if puzzle.Car then GamePicture.Copy(puzzle.Car) else nil
		local seat = copy and copy:FindFirstChild("DriverSeat", true) :: BasePart?
		local middle, size = CFrame.identity, Vector3.new(9, 6, 21)
		if copy and seat then middle, size = GamePicture.Bounds(copy, GamePicture.Upright(seat.CFrame)) end
		unit = math.max(size.Z / LONG, size.Y / HIGH)
		long = size.Z / unit
		picture = GamePicture.New(ui, desk, { Unit = unit, Wide = Rules.Table[1], Tall = Rules.Table[2] })
		local ground = -Rules.Middle * unit - size.Y / 2
		local far = Rules.Table[1] * unit
		picture.Part({ Name = "Floor", Size = Vector3.new(far * 3, 0.2, far * 1.6), Position = Vector3.new(0, ground - 0.1, 0), Color = RGB(66, 70, 74), Material = Enum.Material.Concrete, Transparency = 0.12 })
		picture.Part({ Name = "Wall", Size = Vector3.new(far * 3, far, 0.4), Position = Vector3.new(0, ground + far / 2, -size.X - far * 0.2), Color = RGB(112, 118, 122), Material = Enum.Material.CeramicTiles })
		picture.Part({ Name = "Stripe", Size = Vector3.new(far * 3, far * 0.035, 0.1), Position = Vector3.new(0, ground + size.Y * 0.86, -size.X - far * 0.2 + 0.25), Color = RGB(24, 66, 104), Material = Enum.Material.SmoothPlastic })
		if not copy or not seat then return end
		copy.PrimaryPart, copy.WorldPivot = nil, middle
		local at = CFrame.new(0, ground + size.Y / 2, -size.X / 2) * CFrame.Angles(0, -math.pi / 2 * puzzle.Nose, 0)
		copy:PivotTo(at)
		copy.Parent = picture.World
		picture.Shade(Vector3.new(0, ground + 0.03, -size.X / 2), Vector3.new(size.Z * 1.25, 0.02, size.X * 1.5), 0.95)
		for _, x in { -0.3, 0.3 } do picture.Shade(Vector3.new(x * size.Z, ground + 0.05, -size.X * 0.12), Vector3.new(size.Z * 0.26, 0.02, size.X * 0.35), 0.9) end
		if ui.OnTouch then return end
		local under = copy:Clone()
		under:PivotTo(CFrame.new(0, ground - size.Y / 2, -size.X / 2) * CFrame.Angles(math.pi, 0, 0) * CFrame.Angles(0, -math.pi / 2 * puzzle.Nose, 0))
		under.Parent = picture.World
	end
	Stage()

	local dirt: { any } = {}
	for patch = 1, count do
		local kind = puzzle.Dirt[patch * 3]
		dirt[patch] = GamePaint.Put(ui, desk, DIRTS[kind][patch % #DIRTS[kind] + 1], puzzle.Dirt[patch * 3 - 2], puzzle.Dirt[patch * 3 - 1], 74, 74, PLAIN[kind], { Name = "Dirt" .. patch, ZIndex = 3 })
	end

	local function Fade(patch: number, left: number)
		dirt[patch].ImageTransparency = 1 - left
	end

	local foam = Make("Frame", { Name = "Foam", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = desk })
	local function Blob(parent: Instance, x: number, y: number, size: number): any
		local blob = GamePaint.Put(ui, parent, "Foam" .. math.random(3), x, y, size, size * 0.88, SUDS, { Rotation = math.random(-25, 25), ImageTransparency = 0.04 })
		return blob
	end



	local word = ui.Label("", 20, { Name = "Step", Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(70, 28), ZIndex = 30, Parent = desk })
	local pips = {}
	for i = 1, #Rules.Steps do
		pips[i] = Shape(ui, desk, 0, 0, 22, 4, WHITE, 0, { Name = "Pip" .. i, Position = UDim2.fromOffset(62 + i * 27, 21), BackgroundTransparency = 0.8, ZIndex = 30 })
		ui.Line(pips[i], WHITE, 1).Transparency = 1
	end
	local said = ui.Label("", 20, { Name = "Word", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(104, 28), BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 31, Parent = desk })
	local done = Make("TextButton", { Name = "Button", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -5), Size = UDim2.fromOffset(84, 46), BackgroundColor3 = WHITE, BorderSizePixel = 0, AutoButtonColor = false, Selectable = false, Visible = false, ZIndex = 30,
		Text = "Done", TextSize = 18, TextColor3 = BLACK, FontFace = Font.new("rbxassetid://16658237174", Enum.FontWeight.Bold), Parent = desk })
	ui.Round(done, UDim.new(0, 4))
	local gush = Make("Sound", { SoundId = "rbxassetid://9120591870", Looped = true, Volume = 0, Parent = ui.Body })
	gush:Play()

	local answers: { { number } } = {}
	local answer: { number } = {}
	local at, rest, played, touched = 0, 0, 0, false
	local function Playing(): boolean return rest <= 0 and at <= #Rules.Steps end
	local drag: DragTool.DragTool = DragTool(ui, desk, Rules.Table, LIFT, Playing)

	local function Finished()
		if not Playing() then return end
		answers[at] = answer
		local share = Rules.StepScore(puzzle, at, answer) or 0
		local grade = if share >= 0.85 then 3 elseif share >= 0.5 then 2 else 1
		local colour = ({ ui.Red, ui.Amber, ui.Green })[grade]
		pips[at].BackgroundColor3, pips[at].BackgroundTransparency = colour, 0
		pips[at]:FindFirstChildOfClass("UIStroke").Transparency = 1
		said.Text, said.TextColor3, said.Visible = ({ "Poor", "Good", "Perfect" })[grade], colour, true
		ui.Sound("Clunk", 0.7 + grade * 0.15)
		if grade == 3 then ui.Sound("Ping", 1.2 + at * 0.15) end
		done.Visible, gush.Volume = false, 0
		rest = if at < #Rules.Steps then REST else math.max(REST, Rules.Least + 0.5 - played)
	end



	local function Path(tool: any, from: Vector2, gap: number, most: number, stroke: (Vector2, Vector2) -> (boolean, boolean), up: () -> ())
		local last: Vector2?, passing = nil, false
		local function Note(to: Vector2)
			local before = last or to
			local did, over = stroke(before, to)
			if did then
				if last == nil or passing then table.insert(answer, Rules.Pack(before.X, before.Y, true)) end
				if before ~= to then table.insert(answer, Rules.Pack(to.X, to.Y, false)) end
			end
			passing = not did
			last = to
			if over or #answer >= most - 1 then Finished() end
		end
		drag.Take(tool, from, {
			Moved = function(to: Vector2, fresh: boolean)
				touched = true
				if fresh then last = nil end
				if last and (to - last).Magnitude < gap then return end
				Note(to)
			end,
			Lifted = function()
				if last and drag.Spot ~= last and Playing() then Note(drag.Spot) end
				up()
			end,
		})
	end




	local lance: { BasePart } = {}
	local function Lance(shown: boolean)
		for _, part in lance do part:Destroy() end
		lance = {}
		if not shown then return end
		for i, bit: any in { { 0.09, 9, 5.1, RGB(196, 200, 206), Enum.Material.Metal }, { 0.17, 1.1, 0.6, RGB(40, 43, 47), Enum.Material.SmoothPlastic }, { 0.2, 5, 9, RGB(34, 37, 41), Enum.Material.SmoothPlastic } } do
			lance[i] = picture.Part({ Name = "Lance", Shape = Enum.PartType.Cylinder, Size = Vector3.new(bit[2], bit[1] * 2, bit[1] * 2) * unit / 0.06, Color = bit[4], Material = bit[5] })
			lance[i]:SetAttribute("Along", bit[3] * unit / 0.06)
		end
	end
	local function Hold(spot: Vector2)
		local way = Vector3.new(0.5, -0.62, 0.6).Unit
		for _, part in lance do
			local at = picture.Place(spot.X, spot.Y, 0.8) + way * (part:GetAttribute("Along") :: number)
			part.CFrame = CFrame.lookAt(at, at + way) * CFrame.Angles(0, math.pi / 2, 0)
		end
	end

	local tool: any = nil
	local Step: ((number) -> ())? = nil
	local tank: any = nil
	local STARTS: { () -> () } = {}

	STARTS[1] = function()
		tool = Make("Frame", { Name = "Gun", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 12, Parent = desk })
		local mist = GamePaint.Put(ui, tool, "Mist", 0, 0, 84, 84, WHITE, { Name = "Mist", ImageTransparency = 1 })
		Lance(true)
		Step = function() Hold(drag.Spot) end
		local dots = Rules.Dots(puzzle)
		local left: { [number]: { number } } = table.clone(dots)
		local togo, blobs = #dots, 0
		Path(tool, Vector2.new(-192, 78), Rules.Foam.Gap, Rules.Foam.Most, function(from, to)
			gush.Volume, gush.PlaybackSpeed, mist.ImageTransparency = 0.22, 1.5, 0.35
			local did = false
			Rules.Along(from.X, from.Y, to.X, to.Y, function(x, y)
				for i, dot in left do
					if (dot[1] - x) ^ 2 + (dot[2] - y) ^ 2 > Rules.Foam.Reach ^ 2 then continue end
					left[i], did = nil, true
					togo -= 1
				end
			end)
			if blobs < MOST_FOAM then
				for _ = 1, 2 do
					blobs += 1
					local size = math.random(34, 56)
					local blob = Blob(foam, to.X + math.random(-16, 16), to.Y + math.random(-14, 14), if ui.Calm then size else 14)
					if not ui.Calm then ui.Tween(blob, 0.25, { Size = UDim2.fromOffset(size, size * 0.88) }) end
				end
			end
			if did then ui.Sound("Click", 0.8 + (1 - togo / #dots) * 0.7) end
			if togo <= #dots * (1 - ENOUGH) then done.Visible = true end
			return did, togo == 0
		end, function() gush.Volume, mist.ImageTransparency = 0, 1 end)
	end

	STARTS[2] = function()
		for _, blob in foam:GetChildren() do blob.ImageTransparency = 0.68 end
		tool = GamePaint.Put(ui, desk, "Sponge", 0, 0, 60, 60, RGB(200, 160, 70), { Name = "Sponge", ZIndex = 12 })
		local rubbed, cleaned, clicked = table.create(count, 0), 0, 0
		Path(tool, Vector2.new(-176, 92), Rules.Rub.Gap, Rules.Rub.Most, function(from, to)
			local did = false
			Rules.Along(from.X, from.Y, to.X, to.Y, function(x, y, far)
				local patch = Rules.Under(puzzle, x, y)
				if not patch or rubbed[patch] >= Rules.RubNeed(puzzle, patch) then return end
				did = true
				rubbed[patch] += far
				local part = math.min(rubbed[patch] / Rules.RubNeed(puzzle, patch), 1)
				Fade(patch, if part < 1 then 1 - part * 0.75 else 0)
				if part < 1 then return end
				cleaned += 1
				ui.Sound("Click", 1.1 + cleaned * 0.1)
				ui.Tap()
				if ui.Calm then return end
				local shine = GamePaint.Put(ui, desk, "Mist", x, y, 20, 20, WHITE, { ImageTransparency = 0.3, ZIndex = 9 })
				shine.Position = dirt[patch].Position
				ui.Tween(shine, 0.45, { Size = UDim2.fromOffset(90, 60), ImageTransparency = 1 })
				task.delay(0.5, function() shine:Destroy() end)
			end)
			if did and os.clock() - clicked > 0.09 then
				clicked = os.clock()
				ui.Sound("Click", 0.55 + #answer % 2 * 0.12)
			end
			if cleaned >= count * ENOUGH then done.Visible = true end
			return did, cleaned == count
		end, function() end)
	end

	STARTS[3] = function()
		foam:ClearAllChildren()
		local wide, parts = hose.Half * 2 / hose.Parts, {}
		local side = SIDES[puzzle.Body]
		for part = 1, hose.Parts do
			parts[part] = Make("Frame", { Name = "Suds" .. part, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (part - 0.5) * wide - hose.Half, 0.5, Rules.Middle), Size = UDim2.fromOffset(wide, 150), BackgroundTransparency = 1, Parent = foam })
			local thick = table.find(puzzle.Thick, part) ~= nil
			local ends = math.clamp((math.abs((part - 0.5) * wide - hose.Half) - 55) / 45, 0, 1)
			local top, bottom = side[2] + (side[1] - side[2]) * ends, side[3]
			local rows = math.ceil((bottom - top) / 22)
			local middle = (part - 0.5) * wide - hose.Half
			local on = math.clamp(middle, 14 - long / 2, long / 2 - 14) - middle
			for row = 1, rows do Blob(parts[part], on + math.random(-8, 8), top + (row - 0.5) * (bottom - top) / rows + math.random(-5, 5), if thick then math.random(48, 64) else math.random(28, 44)) end
		end
		tool = Make("Frame", { Name = "Jet", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 12, Parent = desk })
		local jet = Make("Frame", { Name = "Water", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 180), BackgroundTransparency = 1, Visible = false, Parent = tool })
		local sprays = {}
		for i = 1, 3 do sprays[i] = GamePaint.Put(ui, jet, "Water" .. i, 0, 0, 60, 176, WATER, { Visible = i == 1 }) end
		GamePaint.Put(ui, jet, "Mist", 0, 70, 120, 46, WHITE, { ImageTransparency = 0.35 })
		GamePaint.Put(ui, jet, "Mist", 0, -10, 110, 150, WHITE, { ImageTransparency = 0.72 })
		Lance(true)
		local size = Rules.Tank(puzzle)
		tank = Shape(ui, desk, -62, 102, 250, 8, BLACK, 0, { Name = "Tank", BackgroundTransparency = 0.45, ZIndex = 20 })
		ui.Line(tank, WHITE, 1).Transparency = 0.7
		local level = Make("Frame", { Name = "Level", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = WATER, BorderSizePixel = 0, Parent = tank })

		local ran, used, was, flow = table.create(hose.Parts, 0), 0, 0, 0
		local on = false
		drag.Take(tool, Vector2.new(-200, 0), { Moved = function() touched, on = true, true end, Lifted = function() on = false end })
		was = drag.Spot.X
		answer = table.create(hose.Parts, 0)
		Step = function(dt: number)
			local now = drag.Spot.X
			Hold(drag.Spot)
			local wet = (on or ui.Held.Go ~= nil) and Playing()
			jet.Visible, gush.Volume, gush.PlaybackSpeed = wet, if wet then 0.4 else 0, 1.1
			if not wet then
				was = now
				return
			end
			touched = true
			flow += dt
			jet.Position = UDim2.new(0.5, 0, 0.5, Rules.Middle - drag.Spot.Y)
			if not ui.Calm then
				local frame = math.floor(flow * 24)
				for i, spray in sprays do spray.Visible, spray.Position = i == frame % 3 + 1, UDim2.new(0.5, (frame * 7) % 5 - 2, 0.5, (frame * 5) % 9 - 4) end
			end
			dt = math.min(dt, size - used)
			used += dt
			level.Size = UDim2.fromScale(1 - used / size, 1)
			local shares, clear = math.ceil(math.abs(now - was) / 7) + 1, 0
			for i = 1, shares do
				local x = was + (now - was) * i / shares
				if math.abs(x) <= hose.Half + 12 then ran[Rules.Part(x)] += dt / shares end
			end
			was = now
			for part, seconds in ran do
				local left = math.clamp(1 - seconds / Rules.HoseNeed(puzzle, part) / 0.9, 0, 1)
				if left == 0 then
					clear += 1
					if parts[part].Visible then
						parts[part].Visible = false
						ui.Sound("Click", 1 + clear * 0.05)
						ui.Tap()
					end
				else for _, blob in parts[part]:GetChildren() do blob.ImageTransparency = 1 - left * 0.96 end end
				answer[part] = math.floor(seconds * 100)
			end
			if clear == hose.Parts or used >= size then Finished() end
		end
	end



	local function Next()
		at += 1
		if tool then tool:Destroy() end
		tool, Step, said.Visible = nil, nil, false
		Lance(false)
		if at > #Rules.Steps then return end
		answer = {}
		word.Text = Rules.Steps[at]
		ui.Say(Rules.Steps[at])
		pips[at]:FindFirstChildOfClass("UIStroke").Transparency = 0
		STARTS[at]()
	end
	Next()
	ui.Pressed(done, Finished)

	return {
		Key = function(key: string)
			if not Playing() then return end
			touched = true
			if key ~= "Go" then drag.Key(key) elseif done.Visible then Finished() end
		end,
		Step = function(dt: number)
			played += dt
			if rest <= 0 then
				drag.Step(dt)
				if Step then Step(dt) end
				return
			end
			if Step then Step(dt) end
			rest -= dt
			if rest > 0 then return end
			if at == #Rules.Steps then
				ui.Finish()
				return
			end
			Next()
		end,

		Answer = function(): { any }?
			if not touched then return nil end
			for i = #answers + 1, #Rules.Steps do answers[i] = if i == at then answer else {} end
			return answers
		end,
	}
end
