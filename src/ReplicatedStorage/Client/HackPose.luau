--!strict








local HackPose = {}

local V, rad = Vector3.new, math.rad

HackPose.OPEN = 2.5
HackPose.CLICK = 2.2
HackPose.DRAW = 1.4
HackPose.ENDS = { Won = 1.25, Lost = 0.95, Off = 0.45 }
HackPose.WALK = 1.1
HackPose.STAND = 3.42
HackPose.CABLE = 5

HackPose.CARD = V(0.47, 0.1, 0.95)
HackPose.DEPTH = 0.64
HackPose.DEVICE = V(1.3, 0.85, 0.12)
HackPose.PORT = CFrame.new(-0.6, -0.27, -0.05) * CFrame.Angles(0, 0, rad(200))


HackPose.DOCK = CFrame.fromMatrix(V(-0.475, 0.05, -0.12), V(0, -1, 0), V(0, 0, 1), V(-1, 0, 0))

export type Body = { Size: number, Wide: number }
export type Reach = { Ready: { number }, In: { number }, Ok: boolean }
export type Plan = { Left: number, Right: number, Back: number, YawLeft: number, YawRight: number, Twice: boolean, Seed: number }
export type Context = {
	Body: Body,
	Slot: CFrame?,
	Reach: Reach?,
	Plan: Plan,
	End: string?,
	EndAt: number?,
	CardFrom: CFrame?,
	CardWasIn: boolean?,
}
export type Pose = {
	Weight: number,
	Chest: CFrame,
	Head: CFrame,
	Right: CFrame, Left: CFrame, LeftWeight: number,
	Device: CFrame,
	Card: CFrame?,
	In: boolean,
	Tap: number,
}

local function Smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function Between(t: number, from: number, to: number): number return Smooth((t - from) / (to - from)) end


local function Settle(t: number, quick: number, damp: number): number
	if t <= 0 then return 0 end
	local swing = quick * math.sqrt(1 - damp * damp)
	return 1 - math.exp(-damp * quick * t) * (math.cos(swing * t) + damp * quick / swing * math.sin(swing * t))
end


local function Chance(seed: number, n: number): number
	local x = math.sin(seed * 12.9898 + n * 78.233) * 43758.5453
	return x - math.floor(x)
end



function HackPose.Plan(seed: number): Plan
	seed %= 1000
	local function Vary(n: number, most: number): number return (Chance(seed, n) * 2 - 1) * most end
	return {
		Seed = seed,
		Left = 0.16 + Vary(1, 0.03), Right = 0.68 + Vary(2, 0.05), Back = 1.24 + Vary(3, 0.03),
		YawLeft = 62 + Vary(4, 8), YawRight = -64 + Vary(5, 8),
		Twice = Chance(seed, 6) < 0.35,
	}
end

local GLANCE = { First = 2.5, Every = 5.5, Hold = 0.55 }


local function Behind(plan: Plan, t: number): (number, number)
	local since = t - HackPose.OPEN - GLANCE.First
	if since < 0 then return 0, 0 end
	local n = since // GLANCE.Every
	local at = since - n * GLANCE.Every - Chance(plan.Seed, 20 + n) * 2.6
	local side = if Chance(plan.Seed, 40 + n) < 0.5 then 1 else -1
	local hold = GLANCE.Hold + Chance(plan.Seed, 60 + n) * 0.35
	return side * 78 * (Settle(at, 14, 0.8) - Settle(at - hold, 12, 0.85)), side * 13 * (Settle(at - 0.05, 9, 0.9) - Settle(at - hold - 0.05, 9, 0.9))
end


function HackPose.Look(plan: Plan, t: number, slot: Vector3?): (number, number, number)
	local quick, damp = 15, 0.72
	local left, right, back = Settle(t - plan.Left, quick, damp), Settle(t - plan.Right, 13.5, damp), Settle(t - plan.Back, 13, 0.8)
	local yaw = plan.YawLeft * left + (plan.YawRight - plan.YawLeft) * right - plan.YawRight * back

	yaw += 5 * math.sin((t - plan.Left) * 9) * (left - right) + 4 * math.sin((t - plan.Right) * 8) * (right - back)
	if plan.Twice then yaw += 17 * (Settle(t - plan.Right - 0.27, 20, 0.7) - Settle(t - plan.Right - 0.4, 20, 0.7)) end

	local pitch = -5 - 7 * math.sin(math.clamp((t - plan.Right) / 0.3, 0, 1) * math.pi) + 6 * (left - back)
	pitch -= 25 * back

	local shoulders = 13 * Settle(t - plan.Left - 0.07, 9, 0.85) - 27 * Settle(t - plan.Right - 0.07, 9, 0.85) + 14 * Settle(t - plan.Back - 0.05, 9, 0.9)
	if slot then
		local look = Between(t, HackPose.DRAW + 0.1, HackPose.DRAW + 0.35) - Between(t, HackPose.CLICK + 0.05, HackPose.OPEN)
		local flat = math.sqrt(slot.X * slot.X + slot.Z * slot.Z)
		yaw += (math.clamp(math.deg(math.atan2(-slot.X, -slot.Z)), -50, 50) - yaw) * look
		pitch += (math.clamp(math.deg(math.atan2(slot.Y, flat)), -50, 20) - pitch) * look
	end
	local over, turn = Behind(plan, t)
	local away = math.abs(over) / 78
	return yaw + over, pitch * (1 - away) - 4 * away, shoulders + turn
end




local SEEN, TIP = 17, 26
function HackPose.View(plan: Plan, t: number, aside: number?, down: number?): (number, number)
	local yaw, pitch = HackPose.Look(plan, t)
	local share = Between(t, 0, 0.15) * (1 - Between(t, plan.Back, plan.Back + 0.35))
	yaw, pitch = yaw * 0.42 * share, (pitch + 5) * 0.3 * share
	if aside and down then
		local tip = Between(t, HackPose.DRAW - 0.15, HackPose.CLICK - 0.4) - Between(t, HackPose.CLICK + 0.05, HackPose.OPEN + 0.1)
		local function Off(angle: number): number
			local degrees = math.deg(angle)
			return math.sign(degrees) * math.clamp(math.abs(degrees) - SEEN, 0, TIP)
		end
		yaw += Off(aside) * tip
		pitch += Off(down) * tip
	end
	return rad(yaw), rad(pitch)
end



local SLIDE = 0.32

local function Basis(along: Vector3, beside: Vector3): CFrame
	local y = along.Unit
	local z = beside - y * beside:Dot(y)
	z = if z.Magnitude < 1e-3 then y:Cross(Vector3.xAxis).Unit else z.Unit
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end



function HackPose.Arm(body: Body, side: number, at: Vector3, hold: Vector3, under: Vector3): (CFrame, number)
	local size, wide = body.Size, body.Wide * body.Size
	local shoulder, inArm = V(side * wide, 0.5 * size, 0), V(-side * 0.5 * wide, 0.5 * size, 0)
	local reach, way = hold - inArm, at - shoulder
	local turn = Basis(way, under) * Basis(reach, Vector3.zAxis):Inverse()
	local slide = way.Magnitude - reach.Magnitude
	local out = way.Unit * math.clamp(slide, -SLIDE * size, SLIDE * size)
	return turn + (shoulder + out - turn * inArm), slide
end


local function RightHold(body: Body): Vector3 return V(0, -0.92, -0.5 * body.Wide) * body.Size end
local function LeftHold(body: Body): Vector3 return V(0.36 * body.Wide, -0.96, 0.3 * body.Wide) * body.Size end
local function LeftFinger(body: Body): Vector3 return V(0.45 * body.Wide, -1, 0.5 * body.Wide) * body.Size end

local UNDER = V(0, -1, 0.15)


function HackPose.Chest(body: Body, turn: number, lean: number): CFrame
	local hips = V(0, -body.Size, 0)
	return CFrame.new(hips) * CFrame.Angles(0, rad(turn), 0) * CFrame.Angles(-rad(lean), 0, 0) * CFrame.new(-hips)
end


function HackPose.Device(body: Body): CFrame
	return CFrame.new(V(0.24 * body.Wide, 0.52, -1.46 + 0.5 * math.max(body.Wide - 1, 0)) * body.Size) * CFrame.Angles(0, rad(-6), 0) * CFrame.Angles(rad(-44), 0, 0)
end

local CARD_END = CFrame.new(0, 0, HackPose.CARD.Z / 2 - 0.05)
HackPose.CARD_END, HackPose.LeftHold = CARD_END, LeftHold


function HackPose.InSlot(slot: CFrame, deep: number): CFrame
	return slot * CFrame.new(0, 0, HackPose.CARD.Z / 2 - deep)
end
local HOME = HackPose.CARD.Z * HackPose.DEPTH
HackPose.HOME = HOME




function HackPose.Reach(body: Body, slot: CFrame, machine: CFrame, half: Vector3): Reach
	local shoulder = V(-body.Wide, 0.5, 0) * body.Size
	local none = { 0, 4, math.huge }

	if slot.LookVector:Dot((shoulder - slot.Position).Unit) > -0.35 then return { Ready = none, In = none, Ok = false } end
	local hold = LeftHold(body)
	local function Best(deep: number, twists: { number }, leans: { number }, rest: number): { number }
		local best, least = none, math.huge
		local at = (HackPose.InSlot(slot, deep) * CARD_END).Position
		for _, lean in leans do
			for _, twist in twists do
				local chest = HackPose.Chest(body, twist, lean)
				local _, slide = HackPose.Arm(body, -1, chest:PointToObjectSpace(at), hold, chest:VectorToObjectSpace(-slot.UpVector))
				local cost = math.max(math.abs(slide) - 0.08, 0) * 5 + lean * 0.014 + math.abs(twist - rest) * 0.01
				if cost < least then best, least = { twist, lean, slide }, cost end
			end
		end
		return best
	end
	local ready = Best(-0.12, { 14, 9, 4, 0, -6, -12 }, { 2, 5, 12, 20, 28 }, 4)
	local home = Best(HOME, { -30, -25, -20, -15, -10, -5, 0 }, { 5, 9, 13, 18, 23, 28, 33 }, -16)
	local device = HackPose.Device(body)
	local right = HackPose.Arm(body, 1, device * V(0.4, -HackPose.DEVICE.Y / 2, 0), RightHold(body), UNDER)
	local across = 0.5 * body.Wide * body.Size
	local function Free(chest: CFrame): boolean
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				for _, at in { device * V(x * HackPose.DEVICE.X / 2, y * HackPose.DEVICE.Y / 2, 0), right * V(x * across, -body.Size, y * across), right * V(x * across, 0, y * across) } do
					local p = machine:PointToObjectSpace(chest * at)
					if math.min(half.X - math.abs(p.X), half.Y - math.abs(p.Y), half.Z - math.abs(p.Z)) > 0.15 then return false end
				end
			end
		end
		return true
	end
	local most = SLIDE * body.Size
	return { Ready = ready, In = home, Ok = math.abs(ready[3]) <= most and math.abs(home[3]) <= most
		and Free(HackPose.Chest(body, ready[1], ready[2])) and Free(HackPose.Chest(body, home[1], home[2])) }
end




function HackPose.Stand(body: Body, from: Vector3): (Vector3, Vector3?)
	local stand = V(0, 0, -(1.35 + (HackPose.STAND - 1.35) * body.Size))
	local beside = math.abs(from.X) > 1.2 and from.Z > -2.6
	return stand, if beside then V(math.sign(from.X) * 2.6, 0, -3.4) else nil
end




local function Typing(plan: Plan, t: number): (Vector3, number)
	local rate = 3.4
	local n = t * rate // 1
	local u = t * rate - n
	local function Key(i: number): Vector3
		return V(-0.36 + math.floor(Chance(plan.Seed, 100 + i % 97) * 4) * 0.1, -0.2 + math.floor(Chance(plan.Seed, 200 + i % 89) * 3) * 0.12, 0)
	end
	local rest = Chance(plan.Seed, 300 + n % 83) < 0.22
	local at = Key(n):Lerp(Key(n + 1), Smooth((u - 0.45) / 0.55))
	return at, if rest then 0 else math.sin(math.clamp(u / 0.4, 0, 1) * math.pi)
end

local function Bend(a: CFrame, b: CFrame, u: number, lift: Vector3): CFrame
	return a:Lerp(b, u) + lift * math.sin(u * math.pi)
end


local function Push(t: number): number
	local u = math.clamp((t - (HackPose.CLICK - 0.3)) / 0.3, 0, 1)
	return 0.82 * Smooth(u / 0.72) + 0.18 * Smooth((u - 0.82) / 0.18)
end

function HackPose.At(context: Context, t: number): Pose
	local body, plan, slot, reach = context.Body, context.Plan, context.Slot, context.Reach
	local size = body.Size
	local card = slot ~= nil and reach ~= nil and reach.Ok
	local ends = context.End
	local since = if ends and context.EndAt then t - context.EndAt else -1
	local over = since >= 0 and ends ~= nil
	local wasIn = over and context.CardFrom ~= nil and context.CardWasIn == true and card


	local toIt, far = 0, 0
	if card then
		toIt = Between(t, HackPose.DRAW + 0.08, HackPose.CLICK - 0.3) - Between(t, HackPose.CLICK + 0.06, HackPose.OPEN + 0.12)
		far = Push(t)
	end
	if over and wasIn and ends == "Won" then toIt, far = Between(since, 0, 0.3) - Between(since, 0.66, 1), 1 - Between(since, 0.3, 0.62)
	elseif over and wasIn and ends == "Lost" then toIt, far = Between(since, 0, 0.13) - Between(since, 0.26, 0.5), 1 - math.clamp((since - 0.14) / 0.1, 0, 1)
	elseif over then toIt *= 1 - Between(since, 0, 0.25) end
	local eyes = if slot and card then slot.Position - V(0, 1.5 * size, 0) else nil
	local yaw, pitch, turn = HackPose.Look(plan, t, eyes)
	local lean = 4 + 2 * Between(t, 1.2, 1.6) + math.sin(t * 1.7) * 0.5
	if over and ends ~= "Off" then
		if ends == "Lost" then
			pitch += 14 * (Settle(since - 0.16, 18, 0.6) - Settle(since - 0.4, 9, 0.9))
			lean -= 7 * (Settle(since - 0.16, 16, 0.6) - Settle(since - 0.45, 9, 0.9))
		elseif eyes then
			pitch += 6 * toIt
			yaw += 14 * toIt
		end
	end
	if reach and card then
		turn += (reach.Ready[1] + (reach.In[1] - reach.Ready[1]) * far - turn) * toIt
		lean += (reach.Ready[2] + (reach.In[2] - reach.Ready[2]) * far - lean) * toIt
	end
	local chest = HackPose.Chest(body, turn, lean)
	local head = CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(pitch), 0, 0)


	local device = HackPose.Device(body)
	local type_ = math.max(Between(t, HackPose.OPEN - 0.05, HackPose.OPEN + 0.25), if card then 0 else Between(t, plan.Back + 0.3, plan.Back + 0.6))
	if over then type_ *= 1 - Between(since, 0, 0.12) end
	local key, tap = Typing(plan, t)
	tap *= type_
	device = device + V(0, math.sin(t * 1.7 + 1) * 0.012 - tap * 0.012, 0) * size
	local right = HackPose.Arm(body, 1, device * V(0.4, -HackPose.DEVICE.Y / 2, 0), RightHold(body), UNDER)


	local dock = chest * device * HackPose.DOCK
	local held: CFrame?, isIn = nil, false
	local typing = device * (key + V(0, 0, HackPose.DEVICE.Z / 2 + 0.02 + 0.13 * (1 - tap)))
	local typeArm = HackPose.Arm(body, -1, typing, LeftFinger(body), UNDER)
	local left, leftWeight = typeArm, type_
	local function Hold(at: CFrame, onCard: number)

		local under = chest:VectorToObjectSpace(-at.UpVector):Lerp(UNDER, 0.35)
		left = HackPose.Arm(body, -1, chest:PointToObjectSpace((at * CARD_END).Position), LeftHold(body), under):Lerp(typeArm, 1 - onCard)
	end
	if card and slot then
		local ready, home = HackPose.InSlot(slot, -0.12), HackPose.InSlot(slot, HOME)
		if wasIn and context.CardFrom then
			local won = ends == "Won"
			local grab, pull, away, stow = 0.3, 0.62, 0.95, HackPose.ENDS.Won
			if not won then grab, pull, away, stow = 0.14, 0.24, 0.6, HackPose.ENDS.Lost end
			if ends == "Off" then
				local u = Between(since, 0, 0.3)
				held, isIn = Bend(home, dock, u, V(0, -0.25, 0)), since < 0.05
				leftWeight = 0
				if since >= 0.3 then held = nil end
			elseif since < grab then
				held, isIn = home, true
				Hold(home, Between(since, 0, grab))
				leftWeight = 1
			else
				local out = home:Lerp(ready, if won then Between(since, grab, pull) else math.clamp((since - grab) / (pull - grab), 0, 1))

				local wild = if won then V(0, 0.12, 0) else V(-0.15, 0.4, 0.1)
				held = Bend(out, dock, Between(since, pull - 0.04, away), wild)
				Hold(held :: CFrame, 1)
				leftWeight = 1 - Between(since, away, stow - 0.05)
				if since >= away then held = nil end
			end
		elseif over then

			if context.CardFrom and since < 0.28 then held = context.CardFrom:Lerp(dock, Between(since, 0, 0.28)) end
			if held then Hold(held :: CFrame, 1) end
			leftWeight = if held then 1 else 0
			leftWeight *= 1 - Between(since, 0.2, 0.42)
		elseif t >= HackPose.DRAW - 0.22 then
			leftWeight = 1
			if t < HackPose.DRAW then
				Hold(dock, 1)
				leftWeight = Between(t, HackPose.DRAW - 0.22, HackPose.DRAW - 0.02)
			elseif t < HackPose.CLICK - 0.3 then

				local free = dock * CFrame.new(0, 0, 0.34 * Between(t, HackPose.DRAW, HackPose.DRAW + 0.16))
				held = Bend(free, ready, Between(t, HackPose.DRAW + 0.08, HackPose.CLICK - 0.3), V(0, 0.16, 0))
				Hold(held :: CFrame, 1)
			else

				held, isIn = HackPose.InSlot(slot, -0.12 + (HOME + 0.12) * Push(t)), t >= HackPose.CLICK
				Hold(held :: CFrame, 1 - Between(t, HackPose.CLICK + 0.04, HackPose.OPEN + 0.05))
				leftWeight = 1
			end
		end
	end

	local weight = Between(t, 0, 0.2)
	if over and ends then
		local last = HackPose.ENDS[ends]
		weight *= 1 - Between(since, last - 0.3, last)
	end
	return { Weight = weight, Chest = chest, Head = head, Right = right, Left = left, LeftWeight = leftWeight, Device = device, Card = held, In = isIn, Tap = tap }
end

return HackPose
