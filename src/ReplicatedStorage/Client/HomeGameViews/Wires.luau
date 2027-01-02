--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StealArt = require(script.Parent.Parent:WaitForChild("StealArt"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Wires"))
local GamePaint = require(script.Parent.Parent:WaitForChild("GamePaint"))
local GamePicture = require(script.Parent.Parent:WaitForChild("GamePicture"))
local Shape = StealArt.Shape

local GAP, ENDS = 64, 82
local PARTS = 12
local GRAB = 36
local CROSS, CROSS_TOUCH = 7, 14
local GAP_CUT, SPRING = 0.045, 0.1
local FALL = 0.6
local LONG = 7.4
local BITE = Vector3.new(0, 0.42, 0)
local TILT, LEAN = math.rad(42), math.rad(9)
local JAW, HANDLE = Vector3.new(0.052, 0.31, 0), Vector3.new(0.076, 0.201, 0)
local OPEN, SHUT, SQUEEZE = -9, 24, -8
local REST = Vector2.new(172, 56)
local OUT = 0.35
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local COPPER, BRASS, SPENT, GLOW, BLUE = Color3.fromRGB(206, 122, 66), Color3.fromRGB(176, 142, 74), Color3.fromRGB(88, 78, 56), Color3.fromRGB(255, 170, 60), Color3.fromRGB(170, 215, 255)
local LOOKS = { Color3.fromRGB(168, 34, 30), Color3.fromRGB(34, 78, 156), Color3.fromRGB(196, 152, 34), Color3.fromRGB(44, 112, 58), Color3.fromRGB(196, 196, 190), Color3.fromRGB(104, 58, 140) }

type Drawn = { Info: Rules.Wire, Left: number, Rods: { any }, Joints: { any }, Look: Color3, Near: number, Thick: number, Patch: any, Halo: any, Sparks: { any }, Ends: { any }, Sparked: number, Falls: number?, Cut: number?, Tips: { any } }

return function(ui: any)
	local puzzle, now = ui.Puzzle, 0
	local tugs: { { number } } = {}
	local numb, ends = 0, nil :: number?
	local shutAt = -1

	local box = Shape(ui, ui.Body, 0, 0, ui.Size.X, ui.Size.Y, BLACK, 6, { Name = "Box", Active = true, ClipsDescendants = true })
	local picture = GamePicture.New(ui, box, { Unit = 0.05, Wide = ui.Size.X, Tall = ui.Size.Y })
	local Metal, Plastic = Enum.Material.Metal, Enum.Material.SmoothPlastic
	local PAINT, DARK = Color3.fromRGB(104, 110, 106), Color3.fromRGB(30, 32, 35)
	picture.Box(0, 0, -52, 460, 270, 4, { Color = Color3.fromRGB(62, 66, 68), Material = Metal })
	for _, side in { -1, 1 } do
		picture.Box(side * 214, 0, -26, 14, 270, 52, { Color = PAINT, Material = Metal })
		picture.Box(0, side * 119, -26, 460, 10, 52, { Color = PAINT, Material = Metal })
		for _, other in { -1, 1 } do
			picture.Disc(side * 212, other * 104, 1, 9, 3, { Color = Color3.fromRGB(150, 152, 150) })
			picture.Box(side * 212, other * 104, 2.6, 6.5, 1.2, 0.6, { Color = DARK, Orientation = Vector3.new(0, 0, side * other * 35) })
		end
	end
	for i = -3, 3 do picture.Box(i * 54, 0, -49, 3, 150, 2, { Color = Color3.fromRGB(52, 55, 57), Material = Metal }) end
	local inside = Shape(ui, box, 0, 0, 400, 222, BLACK, 0, { Name = "Inside", BackgroundTransparency = 1 })
	local screws: { { [number]: any } } = { {}, {} }
	for row, y in { -ENDS, ENDS } do
		local out = if row == 1 then -8 else 8
		picture.Box(0, y + out, -42, 396, 40, 16, { Color = DARK, Material = Plastic })
		for slot = 1, Rules.Slots do
			local x = (slot - (Rules.Slots + 1) / 2) * GAP
			picture.Box(x, y + out * 0.4, -33, 34, 30, 4, { Color = Color3.fromRGB(120, 124, 128), Material = Metal })
			for _, side in { -1, 1 } do picture.Box(x + side * GAP / 2, y + out, -32, 3, 40, 8, { Color = Color3.fromRGB(44, 46, 50), Material = Plastic }) end
			screws[row][slot] = picture.Disc(x, y, -27, 21, 9, { Color = BRASS })
			picture.Box(x, y, -22.3, 15, 2.6, 1, { Color = Color3.fromRGB(42, 32, 16), Orientation = Vector3.new(0, 0, slot * 47 + row * 20) })
		end
	end


	local function Along(wire: Drawn, u: number): Vector2
		local half = (Rules.Slots + 1) / 2
		local a, b = (wire.Info.From - half) * GAP, (wire.Info.To - half) * GAP
		local v, mid = 1 - u, wire.Info.Mid
		local x = v ^ 3 * a + 3 * v * v * u * (a + mid) + 3 * v * u * u * (b + mid) + u ^ 3 * b
		local y = -ENDS * v ^ 3 - ENDS * 0.35 * 3 * v * v * u + ENDS * 0.35 * 3 * v * u * u + ENDS * u ^ 3
		return Vector2.new(x, y)
	end

	local function Spot(wire: Drawn, u: number, drop: number): Vector3
		local place = Along(wire, u)
		return picture.Place(place.X, place.Y + drop * (0.7 + u * 0.5), (-26 + math.sin(math.pi * math.clamp(u, 0, 1)) ^ 0.6 * wire.Near) * picture.Unit)
	end
	local function Lay(wire: Drawn)
		local cut, since = wire.Cut, if wire.Falls then now - wire.Falls else 0
		local drop, apart = (math.max(since - SPRING, 0) / FALL) ^ 2 * 260, 0
		if wire.Falls then apart = GAP_CUT * (1 - (1 - math.min(since / SPRING, 1)) ^ 2) end

		local function Upper(i: number): number return if cut and wire.Falls then i / PARTS * (1 - apart * PARTS / cut) else i / PARTS end
		local function Lower(i: number): number return if cut and wire.Falls then 1 - (1 - i / PARTS) * (1 - apart / (1 - cut / PARTS)) else i / PARTS end
		local from = Spot(wire, 0, drop)
		for i, rod in wire.Rods do
			local below = cut ~= nil and i > cut
			if cut and i == cut + 1 then from = Spot(wire, Lower(cut), drop) end
			local to = Spot(wire, if below then Lower(i) else Upper(i), drop)
			picture.Rod(rod, from, to, wire.Thick)
			wire.Joints[i].Position = to
			from = to
		end
		if cut then
			for n, tip in wire.Tips do tip.Position = Spot(wire, if n == 1 then Upper(cut) + 0.008 else Lower(cut) - 0.008, drop) end
		end
		local bare = wire.Info.Bare
		if bare then
			for i, joint in wire.Joints do if math.abs(i / PARTS - bare) < 0.06 then joint.Transparency = 1 end end
			picture.Rod(wire.Patch, Spot(wire, bare - 0.05, drop), Spot(wire, bare + 0.05, drop), wire.Thick + 0.6)
			local middle = Along(wire, bare)
			StealArt.Move(wire.Halo, middle.X, middle.Y)
			for _, spark in wire.Sparks do StealArt.Move(spark, middle.X, middle.Y) end
		end
	end

	local wires: { Drawn } = {}
	for i, info in puzzle.Wires do
		local thick, colour = if info.Tugs > 1 then 17 else 11, LOOKS[info.Look]
		local wire: Drawn = { Info = info, Left = info.Tugs, Rods = {}, Joints = {}, Look = colour, Near = 22 + i * 5, Thick = thick, Patch = nil, Halo = nil, Sparks = {}, Ends = { screws[1][info.From], screws[2][info.To] }, Sparked = 0, Falls = nil, Cut = nil, Tips = {} }
		for part = 1, PARTS do
			wire.Rods[part] = picture.Part({ Shape = Enum.PartType.Cylinder, Color = colour, Material = Plastic })
			wire.Joints[part] = picture.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * thick * picture.Unit, Color = colour, Material = Plastic })
		end
		if info.Bare then
			wire.Patch = picture.Part({ Shape = Enum.PartType.Cylinder, Color = COPPER, Material = Metal })
			wire.Halo = GamePaint.Put(ui, inside, "Glow", 0, 0, 74, 74, GLOW, { Name = "Halo" .. i, ZIndex = 20 + i, Visible = false })
			for n = 1, 3 do wire.Sparks[n] = GamePaint.Put(ui, inside, "Spark" .. n, 0, 0, 96, 96, WHITE, { ZIndex = 21 + i, Visible = false }) end
		end
		wires[i] = wire
		Lay(wire)
	end

	local flash = Shape(ui, box, 0, 0, ui.Size.X, ui.Size.Y, BLUE, 10, { Name = "Flash", ZIndex = 40, BackgroundTransparency = 1 })
	local Say = StealArt.Word(ui, 0)


	local ring = Shape(ui, inside, 0, 0, 44, 44, WHITE, nil, { Name = "Ring", BackgroundTransparency = 1, ZIndex = 35, Visible = ui.OnPad() })
	ui.Line(ring, WHITE, 3)
	local order: { number } = {}
	for i in wires do order[i] = i end
	table.sort(order, function(a, b) return Along(wires[a], 0.5).X < Along(wires[b], 0.5).X end)
	local on = math.ceil(#order / 2)
	local aim: number? = nil
	ui.Count(#order .. " left")
	local function Put()
		if wires[order[on]] then
			local at = Along(wires[order[on]], 0.5)
			StealArt.Move(ring, at.X, at.Y)
		else
			ring.Visible = false
		end
		for i, which in order do
			local lit = if ring.Visible then i == on else which == aim
			local wire = wires[which]
			for _, layer in { wire.Rods, wire.Joints } do
				for _, part in layer do part.Color = if lit then wire.Look:Lerp(WHITE, 0.55) else wire.Look end
			end
		end
	end
	Put()


	type Half = { Part: BasePart, At: CFrame, Bolt: CFrame?, Side: number, Turn: number }
	local halves: { Half } = {}
	do
		local models = ReplicatedStorage:FindFirstChild("GameModels")
		local model = typeof(models) == "Instance" and models:FindFirstChild("Cutters")
		if model then
			local copy = model:Clone()
			copy:ScaleTo(copy:GetScale() * LONG)
			for _, bit in copy:GetDescendants() do
				if not bit:IsA("BasePart") then continue end
				local group = (bit.Parent :: Instance).Name
				local jaw, side = group:find("Jaw") ~= nil, if group:find("Right") then 1 else -1
				local bolt = (if jaw then JAW else HANDLE) * Vector3.new(side, 1, 1) * LONG
				table.insert(halves, { Part = bit, At = copy:GetPivot():ToObjectSpace(bit.CFrame), Bolt = if group == "Middle" then nil else CFrame.new(bolt), Side = side, Turn = if jaw then 1 else 0 })
			end
			copy.Parent = picture.World
		end
	end
	local held: CFrame = nil :: any
	do
		local up, face = Vector3.new(0, math.sin(TILT), -math.cos(TILT)), Vector3.new(0, math.cos(TILT), math.sin(TILT))
		held = CFrame.Angles(0, 0, LEAN) * CFrame.fromMatrix(Vector3.zero, up:Cross(-face), up, -face)
	end
	local place, hover = picture.Place(REST.X, REST.Y, 1.6), nil :: Vector2?

	local function Hold(closed: number, back: number)
		if #halves == 0 then return end
		local whole = held + place + Vector3.new(0.3, -0.4, 1) * back - held:VectorToWorldSpace(BITE * LONG)
		for _, half in halves do
			local at = half.At
			if half.Bolt then
				local turn = if half.Turn == 1 then OPEN + (SHUT - OPEN) * closed else SQUEEZE * closed
				at = half.Bolt * CFrame.Angles(0, 0, math.rad(turn) * half.Side) * half.Bolt:Inverse() * at
			end
			half.Part.CFrame = whole * at
		end
	end


	local hold: { Wire: number, At: number, From: number }? = nil

	local function Off(which: number)
		local wire = wires[which]
		wire.Left -= 1
		ui.Sound("Clunk", 1 + #tugs * 0.07)
		ui.Tap()
		wire.Cut, shutAt = math.round((hold :: any).At * PARTS), now
		hold = nil
		if #wire.Tips == 0 then
			for n = 1, 2 do wire.Tips[n] = picture.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (wire.Thick + (if wire.Left > 0 then 1.5 else -1)) * picture.Unit, Color = COPPER, Material = Metal }) end
		end
		Lay(wire)
		if wire.Left > 0 then return end
		wire.Ends[1].Color, wire.Ends[2].Color = SPENT, SPENT
		if wire.Halo then
			wire.Halo.Visible = false
			for _, spark in wire.Sparks do spark.Visible = false end
		end
		wire.Falls = now
		local gone = assert(table.find(order, which))
		table.remove(order, gone)
		if on > gone or on > #order then on = math.max(on - 1, 1) end
		if aim == which then aim = nil end
		ui.Count(#order .. " left")
		Put()
		if #order == 0 then
			ui.Sound("Ping", 1.2)
			ends = now + OUT
		end
	end

	local function Shocked(which: number)
		numb = now + Rules.Numb
		hold = nil
		ui.Slip()
		ui.Sound("Spark", 1.3)
		ui.Thud()
		Say("Shock", ui.Red)
		flash.BackgroundTransparency = if ui.Calm then 0.75 else 0.25
		ui.Tween(flash, 0.35, { BackgroundTransparency = 1 })
		wires[which].Sparked = now + 0.3
	end

	local function Ready(): boolean return not hold and now >= numb and #order > 0 end


	local function Nearest(at: Vector2): (number, number)
		local found: { { Wire: number, Off: number, Where: number } }, near = {}, GRAB
		for _, i in order do
			local best, where = math.huge, 0
			local from = Along(wires[i], 1.5 / PARTS)
			for step = 2, PARTS - 2 do
				local to = Along(wires[i], (step + 0.5) / PARTS)
				local along = math.clamp((at - from):Dot(to - from) / math.max((to - from):Dot(to - from), 0.01), 0, 1)
				local off = (from + (to - from) * along - at).Magnitude
				if off < best then best, where = off, step / PARTS end
				from = to
			end
			if best >= GRAB then continue end
			near = math.min(near, best)
			table.insert(found, { Wire = i, Off = best, Where = where })
		end
		local pick: { Wire: number, Off: number, Where: number }?, most = nil, -1
		table.sort(found, function(a, b) return a.Off < b.Off end)
		for _, one in found do
			if one.Off > near + (if ui.OnTouch then CROSS_TOUCH else CROSS) then break end
			local info = wires[one.Wire].Info
			local good = if #info.Sparks == 0 then 2 elseif not Rules.Shock(info, now, now + Rules.Tug + 0.05) then 1 else 0
			if good > most then pick, most = one, good end
		end
		return if pick then pick.Wire else 0, if pick then pick.Where else 0
	end
	ui.Pointer(box, function(at: Vector2)
		hover = at
		if not Ready() then return end
		local which, where = Nearest(at)
		if which == 0 then return end
		ring.Visible = false
		aim = if ui.OnTouch then nil else which
		Put()
		hold = { Wire = which, At = where, From = now }
		ui.Sound("Click", 0.8)
	end)
	ui.Hover(box, function(at: Vector2?)
		hover = at
		local which = if at then (Nearest(at)) else 0
		local over = if which > 0 then which else nil
		if at then ring.Visible = false end
		if over ~= aim then
			aim = over
			Put()
		end
	end)

	local function Turn(key: string)
		if not ring.Visible then
			ring.Visible = #order > 0
		elseif key == "Left" or key == "Right" then
			on = (on - 1 + (if key == "Left" then -1 else 1)) % #order + 1
		end
		Put()
	end

	return {
		Key = function(key: string)
			if key ~= "Go" and key ~= "Down" then
				Turn(key)
			elseif not ring.Visible then
				Turn("")
			elseif Ready() then
				hold = { Wire = order[on], At = 0.5, From = now }
				ui.Sound("Click", 0.8)
			end
		end,
		Flick = Turn,
		Step = function(dt: number)
			now += dt
			for _, i in order do
				local wire = wires[i]
				if #wire.Info.Sparks == 0 then continue end
				local sparks = Rules.Shock(wire.Info, now, now + 0.001)
				local warns = not sparks and Rules.Shock(wire.Info, now, now + Rules.Warn)
				if sparks and wire.Sparked < now then
					wire.Sparked = now + wire.Info.On
					ui.Sound("Spark", 1.6 + i * 0.08)
				end
				wire.Halo.Visible = sparks or warns
				wire.Halo.ImageColor3 = if sparks then BLUE else GLOW
				wire.Halo.ImageTransparency = if ui.Calm then 0.2 elseif sparks then math.random() * 0.4 else 0.6 - 0.5 * math.abs(math.sin(now * 14))
				if wire.Patch then wire.Patch.Color = if warns then COPPER:Lerp(GLOW, 0.7) elseif sparks then WHITE else COPPER end
				local shows = if ui.Calm then 1 else math.floor(now * 24) % 3 + 1
				for n, spark in wire.Sparks do
					spark.Visible = sparks and n == shows
					if spark.Visible and not ui.Calm then spark.Rotation = math.random(360) end
				end
			end
			for _, wire in wires do
				if not wire.Falls then continue end
				if not ui.Calm and now - wire.Falls < FALL + SPRING then
					Lay(wire)
				elseif wire.Rods[1].Transparency < 1 then
					for _, layer in { wire.Rods, wire.Joints, wire.Tips, { wire.Patch } } do
						for _, part in layer do part.Transparency = 1 end
					end
				end
			end
			if hold then
				local which, from = hold.Wire, hold.From
				if Rules.Shock(wires[which].Info, from, now) then
					table.insert(tugs, { which, from, now })
					Shocked(which)
				elseif now - from >= Rules.Tug then
					table.insert(tugs, { which, from, now })
					Off(which)
				end
			end

			local goal
			if hold then
				goal = Spot(wires[hold.Wire], hold.At, 0)
			elseif ring.Visible and wires[order[on]] then
				goal = Spot(wires[order[on]], 0.5, 0)
			elseif hover then
				goal = picture.Place(hover.X, hover.Y, 0.3)
			else
				goal = picture.Place(REST.X, REST.Y, 1.6)
			end
			if now - shutAt > 0.12 then place = if ui.Calm then goal else place:Lerp(goal, 1 - math.exp(-dt * 26)) end
			local closed = if hold then ((now - hold.From) / Rules.Tug) ^ 2 else 1 - math.clamp((now - shutAt - 0.08) / 0.15, 0, 1)
			Hold(math.clamp(closed, 0, 1), if now < numb and not ui.Calm then 1.6 * (numb - now) / Rules.Numb else 0)
			if ends and now >= ends then ui.Finish() end
		end,
		Answer = function(): { any }? return if #tugs > 0 then tugs else nil end,
	}
end
