--!strict






local TuneShots = {}

export type Box = { Low: Vector3, High: Vector3 }
export type Window = { Left: number, Right: number, Bottom: number, Top: number }
export type Shape = {
	Whole: Box,
	Front: Box?, Rear: Box?,
	Glass: Box?, Bars: Box?,
	Lamp: Vector3?,
	Tip: Vector3?,
	Bike: boolean,
}


export type Pose = { Focus: Vector3, Turn: number, Up: number, Far: number, X: number, Y: number }

export type Clear = (from: Vector3, to: Vector3) -> (number, number)

local NEAREST = 4.5
local LOW, STEEP = 0.7, math.rad(75)
local BODY = 0.8
local WALL, ROOF = 1.4, 2.6

local function Of(low: Vector3, high: Vector3): Box return { Low = low, High = high } end
local function Middle(box: Box): Vector3 return (box.Low + box.High) / 2 end
local function Corner(box: Box, i: number): Vector3
	return Vector3.new(if i % 2 == 0 then box.Low.X else box.High.X, if i // 2 % 2 == 0 then box.Low.Y else box.High.Y, if i // 4 == 0 then box.Low.Z else box.High.Z)
end


local function Part(shape: Shape, from: number, to: number, low: number, high: number): Box
	local a, b = shape.Whole.Low, shape.Whole.High
	local size = b - a
	return Of(Vector3.new(a.X, a.Y + size.Y * low, a.Z + size.Z * from), Vector3.new(b.X, a.Y + size.Y * high, a.Z + size.Z * to))
end


local function Body(shape: Shape, _side: number, strip: boolean): Box
	return if strip and not shape.Bike then Part(shape, 0, 0.62, 0, 1) else shape.Whole
end

local function Wheel(shape: Shape, name: string, side: number, more: Vector3): Box
	local box = (if name == "Front" then shape.Front else shape.Rear) or Part(shape, if name == "Front" then 0 else 0.7, if name == "Front" then 0.3 else 1, 0, 0.5)
	if side < 0 then box = Of(Vector3.new(-box.High.X, box.Low.Y, box.Low.Z), Vector3.new(-box.Low.X, box.High.Y, box.High.Z)) end
	return Of(Vector3.new(box.Low.X, box.Low.Y, box.Low.Z - more.Z), Vector3.new(box.High.X, box.High.Y + more.Y, box.High.Z + more.Z))
end



type Shot = { Turn: number, Up: number, Fill: number, Look: (shape: Shape, side: number, strip: boolean) -> Box, One: ((shape: Shape) -> number)? }
local SHOTS: { [string]: Shot } = {
	Whole = { Turn = 40, Up = 13, Fill = 0.86, Look = Body },
	Paint = { Turn = 40, Up = 13, Fill = 0.86, Look = Body },
	Finish = { Turn = 52, Up = 17, Fill = 0.9, Look = Body },
	Rims = { Turn = 68, Up = 3, Fill = 0.55, Look = function(shape, side) return Wheel(shape, "Front", side, Vector3.zero) end },
	Tyres = { Turn = 46, Up = 5, Fill = 0.55, Look = function(shape, side) return Wheel(shape, "Front", side, Vector3.zero) end },
	Brakes = { Turn = 86, Up = 2, Fill = 0.72, Look = function(shape, side) return Wheel(shape, "Front", side, Vector3.zero) end },
	RunFlats = { Turn = 118, Up = 4, Fill = 0.55, Look = function(shape, side) return Wheel(shape, "Rear", side, Vector3.zero) end },
	TyreSmoke = { Turn = 138, Up = 9, Fill = 0.7, Look = function(shape, side) return Wheel(shape, "Rear", side, Vector3.new(0, 0.5, 1.2)) end },
	Suspension = { Turn = 60, Up = 4, Fill = 0.75, Look = function(shape, side) return Wheel(shape, "Front", side, Vector3.new(0, 1.2, 1)) end },
	Height = { Turn = 82, Up = 3, Fill = 0.92, Look = Body },
	Tint = { Turn = 70, Up = 5, Fill = 0.88, Look = function(shape) return shape.Glass or Part(shape, 0.25, 0.85, 0.5, 1) end },
	Spoiler = { Turn = 146, Up = 24, Fill = 0.8, Look = function(shape) return Part(shape, 0.72, 1, 0.4, 0.95) end },
	Exhaust = { Turn = 156, Up = 5, Fill = 0.62, One = function(shape) return if shape.Tip and math.abs(shape.Tip.X) > 0.3 then math.sign(shape.Tip.X) else 0 end,
		Look = function(shape)
			local tip = shape.Tip or Middle(Part(shape, 1, 1, 0.1, 0.3))
			return Of(Vector3.new(tip.X - 1.4, shape.Whole.Low.Y, tip.Z - 0.8), Vector3.new(tip.X + 1.4, tip.Y + 1, tip.Z + 0.3))
		end },
	Headlights = { Turn = 24, Up = 3, Fill = 0.75, Look = function(shape)
		local lamp = shape.Lamp or Middle(Part(shape, 0, 0.05, 0.4, 0.6))
		local wide = math.abs(lamp.X) + 0.7
		return Of(Vector3.new(-wide, lamp.Y - 0.7, lamp.Z - 0.3), Vector3.new(wide, lamp.Y + 0.7, lamp.Z + 0.6))
	end },
	Underglow = { Turn = 50, Up = 7, Fill = 0.86, Look = Body },
	Armour = { Turn = 62, Up = 7, Fill = 0.9, Look = function(shape, _, strip) return Part(shape, 0, if strip then 0.62 else 0.8, 0, 1) end },
	Engine = { Turn = 34, Up = 25, Fill = 0.86, Look = function(shape) return if shape.Bike then shape.Whole else Part(shape, 0, 0.55, 0, 0.8) end },
	Turbo = { Turn = 20, Up = 16, Fill = 0.86, Look = function(shape) return if shape.Bike then shape.Whole else Part(shape, 0, 0.4, 0, 0.7) end },
	Bars = { Turn = 38, Up = 24, Fill = 0.6, Look = function(shape) return shape.Bars or Part(shape, 0, 0.45, 0.5, 1) end },
}
local BIKE_SIDE = { Engine = 74, Turbo = 74 }
local LOOK_ROUND = { 0, 12, -12, 24, -24, 38, -38, 54 }
local LIFT = { 0, 9, -9, -17 }
local POOR = 0.45
local STREET, YARDS = 0.45, 0.01

function TuneShots.Has(key: string): boolean return SHOTS[key] ~= nil end


local function Way(turn: number, up: number): Vector3
	return Vector3.new(math.sin(turn) * math.cos(up), math.sin(up), -math.cos(turn) * math.cos(up))
end
local function Wrap(angle: number): number return math.atan2(math.sin(angle), math.cos(angle)) end


local function Aim(way: Vector3, x: number, y: number): CFrame
	local tall = math.sqrt(1 + y * y)
	local pitch = math.asin(math.clamp(-way.Y * math.sqrt(1 + x * x + y * y) / tall, -1, 1)) - math.atan(y)
	local ahead = math.cos(pitch) - y * math.sin(pitch)
	return CFrame.Angles(0, math.atan2(way.X, way.Z) - math.atan2(-x, ahead), 0) * CFrame.Angles(pitch, 0, 0)
end


function TuneShots.Place(pose: Pose): CFrame
	local way = Way(pose.Turn, pose.Up)
	return Aim(way, pose.X, pose.Y) + pose.Focus + way * pose.Far
end


function TuneShots.Read(view: CFrame, focus: Vector3): Pose
	local off = view.Position - focus
	local far = math.max(off.Magnitude, 0.01)
	local at = view:PointToObjectSpace(focus)
	local ahead = -at.Z
	local seen = ahead > far * 0.2
	return { Focus = focus, Turn = math.atan2(off.X, -off.Z), Up = math.asin(math.clamp(off.Y / far, -1, 1)), Far = far,
		X = if seen then at.X / ahead else 0, Y = if seen then at.Y / ahead else 0 }
end


local function Fit(box: Box, turn: number, up: number, window: Window, fill: number): Pose
	local middle = Middle(box)
	local x, y = (window.Left + window.Right) / 2, (window.Bottom + window.Top) / 2
	local wide, tall = (window.Right - window.Left) / 2 * fill, (window.Top - window.Bottom) / 2 * fill
	local left, right, bottom, top = x - wide, x + wide, y - tall, y + tall
	local aim = Aim(Way(turn, up), x, y)

	local lowX: number, highX: number, lowY: number, highY: number, front: number = math.huge, -math.huge, math.huge, -math.huge, -math.huge
	for corner = 0, 7 do
		local at = aim:VectorToObjectSpace(Corner(box, corner) - middle)
		lowX = math.min(lowX, at.X + left * at.Z)
		highX = math.max(highX, at.X + right * at.Z)
		lowY = math.min(lowY, at.Y + bottom * at.Z)
		highY = math.max(highY, at.Y + top * at.Z)
		front = math.max(front, at.Z)
	end
	local back = math.max((highX - lowX) / (right - left), (highY - lowY) / (top - bottom), front + 1, NEAREST)
	local at = aim * Vector3.new((lowX - left * back + highX - right * back) / 2, (lowY - bottom * back + highY - top * back) / 2, back)
	return TuneShots.Read(aim + at + middle, middle)
end


function TuneShots.Shown(pose: Pose, box: Box, window: Window): number
	local view = TuneShots.Place(pose)
	local left: number, right: number, bottom: number, top: number = math.huge, -math.huge, math.huge, -math.huge
	for corner = 0, 7 do
		local at = view:PointToObjectSpace(Corner(box, corner))
		local ahead = math.max(-at.Z, 0.05)
		local x, y = at.X / ahead, at.Y / ahead
		left = math.min(left, x)
		right = math.max(right, x)
		bottom = math.min(bottom, y)
		top = math.max(top, y)
	end
	local wide, tall = math.min(right, window.Right) - math.max(left, window.Left), math.min(top, window.Top) - math.max(bottom, window.Bottom)
	return math.max(wide, 0) / (right - left) * math.max(tall, 0) / (top - bottom)
end


local function Out(whole: Box, from: Vector3, way: Vector3): number
	local low, high = whole.Low - Vector3.one * BODY, whole.High + Vector3.one * BODY
	local far = math.huge
	for _, axis in { "X", "Y", "Z" } do
		local at, by = (from :: any)[axis], (way :: any)[axis]
		if at < (low :: any)[axis] or at > (high :: any)[axis] then return 0 end
		if by > 1e-6 then far = math.min(far, ((high :: any)[axis] - at) / by) elseif by < -1e-6 then far = math.min(far, ((low :: any)[axis] - at) / by) end
	end
	return if far < math.huge then far else 0
end


function TuneShots.Keep(pose: Pose, whole: Box): Pose
	local kept = table.clone(pose)
	kept.Up = math.min(kept.Up, STEEP)
	kept.Far = math.max(kept.Far, Out(whole, kept.Focus, Way(kept.Turn, kept.Up)))
	kept.Up = math.max(kept.Up, math.asin(math.clamp((LOW - kept.Focus.Y) / kept.Far, -1, 1)))
	return kept
end



function TuneShots.For(key: string, shape: Shape, window: Window, clear: Clear, from: number): (Pose, Box)
	local shot = SHOTS[key] or SHOTS.Whole
	local turn: number = shape.Bike and (BIKE_SIDE :: any)[key] or shot.Turn
	local best: Pose, shown: Box, bestScore = nil :: any, nil :: any, -math.huge
	local strip = window.Right - window.Left < window.Top - window.Bottom
	local only = if shot.One then shot.One(shape) else 0
	for _, side in { 1, -1 } do
		if only == -side then continue end
		local box = shot.Look(shape, side, strip)
		for _, lift in LIFT do
			for _, round in LOOK_ROUND do
				local at = math.rad(math.clamp(turn + round, 0, 180)) * side
				local off = math.abs(round) * 0.004 + math.abs(lift) * 0.006 + math.abs(Wrap(at - from)) * 0.03
				if 1 - off <= bestScore then continue end
				local pose = TuneShots.Keep(Fit(box, at, math.rad(shot.Up + lift), window, shot.Fill), shape.Whole)
				local place = pose.Focus + Way(pose.Turn, pose.Up) * pose.Far
				local open, indoors = clear(pose.Focus, place)
				for i, share in { math.min(open, indoors, 1), math.min(open, 1) } do
					local try = table.clone(pose)
					try.Far *= share
					local score = (if share < 1 then TuneShots.Shown(try, box, window) else 1) - off
					if i == 2 then score -= STREET + (share - indoors) * pose.Far * YARDS end
					if TuneShots.InCar(pose, share, shape.Whole) then score -= 1 end
					if score > bestScore then best, shown, bestScore = try, box, score end
				end
			end
		end
	end
	if bestScore < POOR and key ~= "Whole" then return TuneShots.For("Whole", shape, window, clear, from) end
	return best, shown
end


function TuneShots.InCar(pose: Pose, share: number, whole: Box): boolean
	return pose.Far * share < Out(whole, pose.Focus, Way(pose.Turn, pose.Up)) - 0.05
end



function TuneShots.Inside(from: Vector3, to: Vector3, low: Vector3, high: Vector3): number
	local share = 1
	for _, axis in { "X", "Y", "Z" } do
		local a, b = (low :: any)[axis], (high :: any)[axis]
		local at, by = (from :: any)[axis], (to :: any)[axis] - (from :: any)[axis]
		if at < a or at > b then return 1 end
		a, b = a + (if axis == "Y" then 0 else WALL), b - (if axis == "Y" then ROOF else WALL)

		if by > 1e-6 then share = math.min(share, math.max(b - at, 0) / by) elseif by < -1e-6 then share = math.min(share, math.max(at - a, 0) / -by) end
	end
	return share
end


function TuneShots.Between(a: Pose, b: Pose, share: number): Pose
	local function Mix(from: number, to: number): number return from + (to - from) * share end
	return { Focus = a.Focus:Lerp(b.Focus, share), Turn = a.Turn + Wrap(b.Turn - a.Turn) * share, Up = Mix(a.Up, b.Up), Far = Mix(a.Far, b.Far),
		X = Mix(a.X, b.X), Y = Mix(a.Y, b.Y) }
end


function TuneShots.Free(screen: Vector2, left: number, right: number, bar: number, view: number): Window
	local a, b = 0, math.clamp(left, 0, screen.X)
	if screen.X - right > b then a, b = math.clamp(right, 0, screen.X), screen.X end
	local up = math.tan(math.rad(view / 2))
	local each = 2 * up / screen.Y
	return { Left = (a - screen.X / 2) * each, Right = (b - screen.X / 2) * each, Bottom = -up, Top = up - bar * each }
end


function TuneShots.Measure(car: Model, chassis: BasePart, flat: CFrame, lamp: Vector3?): Shape
	local boxes: { [string]: Box } = {}
	local function Add(name: string, part: BasePart)
		local at, half = flat:ToObjectSpace(part.CFrame), part.Size / 2
		local reach = at.XVector:Abs() * half.X + at.YVector:Abs() * half.Y + at.ZVector:Abs() * half.Z
		local low, high = at.Position - reach, at.Position + reach
		if math.max(math.abs(low.X), math.abs(high.X)) > 9 or math.max(math.abs(low.Z), math.abs(high.Z)) > 20 or high.Y > 16 then return end
		local box = boxes[name]
		boxes[name] = if box then Of(box.Low:Min(low), box.High:Max(high)) else Of(low, high)
	end
	local body = car:FindFirstChild("Model")
	local wheels, rig = body and body:FindFirstChild("Wheels"), car:FindFirstChild("Car Rig")
	local holders = rig and rig:FindFirstChild("Wheels")
	local bike = car:GetAttribute("Bike") == true
	for _, part in car:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency >= 1 then continue end
		Add("Whole", part)
		if part:GetAttribute("Glass") then Add("Glass", part) end
		if part:GetAttribute("Bars") then Add("Bars", part) end
	end
	for _, pair in { { "Front", "FR" }, { "Rear", "RR" } } do
		local name, corner = pair[1], pair[2]
		local shown = wheels and wheels:FindFirstChild(corner)
		for _, part in if shown then { shown, table.unpack(shown:GetDescendants()) } else {} :: { Instance } do
			if part:IsA("BasePart") and part.Transparency < 1 then Add(name, part) end
		end

		local box, hub = boxes[name], holders and holders:FindFirstChild("Wheel" .. corner)
		hub = hub and hub:FindFirstChild("Wheel")
		if hub and hub:IsA("BasePart") and (not box or box.High.Y - box.Low.Y < 1) then
			local at, half = flat:PointToObjectSpace(hub.Position), hub.Size.Y / 2
			local x, wide = if bike then 0 else at.X, if bike then 0.3 else hub.Size.X / 2
			boxes[name] = Of(Vector3.new(x - wide, at.Y - half, at.Z - half), Vector3.new(x + wide, at.Y + half, at.Z + half))
		end
	end
	local tip = chassis:FindFirstChild("ExhaustTip")
	return {
		Whole = boxes.Whole or Of(Vector3.new(-4.5, 0, -10), Vector3.new(4.5, 6, 10)),
		Front = boxes.Front, Rear = boxes.Rear, Glass = boxes.Glass, Bars = boxes.Bars,
		Lamp = if lamp then flat:PointToObjectSpace(chassis.CFrame * lamp) else nil,
		Tip = if tip and tip:IsA("Attachment") then flat:PointToObjectSpace(tip.WorldPosition) else nil,
		Bike = bike,
	}
end

return TuneShots
