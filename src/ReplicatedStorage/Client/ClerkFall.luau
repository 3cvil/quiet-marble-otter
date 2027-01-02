--!strict




local ClerkFall = {}

local V = Vector3.new
local FLOOR = -3
local JOLT = 0.1
local LANDS = 0.62
ClerkFall.LENGTH = 0.95
local LIES = V(1.62, 0, 0.22)
local HALF = V(1, 2, 0.5)
local GUN_LIES = V(-2.02, FLOOR + 0.13, 0.3)
local GUN_LANDS = 0.5

export type Frame = { Body: CFrame, Head: CFrame, Right: CFrame, Left: CFrame, RightLeg: CFrame, LeftLeg: CFrame, Gun: CFrame }

local function Smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function Share(t: number, from: number, to: number): number
	return math.clamp((t - from) / (to - from), 0, 1)
end


local function Arm(middle: Vector3, hand: Vector3, up: Vector3): CFrame
	local y = -hand.Unit
	local x = y:Cross(up).Unit
	return CFrame.fromMatrix(middle, x, y, x:Cross(y))
end

local OUT = { Right = Arm(V(1.6, 0.75, -0.75), V(0.35, 0.3, -1), V(0, 1, 0)), Left = Arm(V(-1.6, 0.75, -0.55), V(-0.5, 0.35, -0.9), V(0, 1, 0)) }
local FOLDED = { Right = Arm(V(0.64, -0.38, -0.95), V(-0.15, -1, 0.05), V(0, 0, -1)), Left = Arm(V(-0.62, -0.3, -0.95), V(0.12, -1, 0.05), V(0, 0, -1)) }


export type From = { Body: CFrame, Right: CFrame, Left: CFrame }
ClerkFall.STANDING = { Body = CFrame.identity, Right = CFrame.new(1.5, 0, 0), Left = CFrame.new(-1.5, 0, 0) } :: From

function ClerkFall.Pose(t: number, was: From): Frame
	local from = was.Body
	local fall = Share(t, JOLT, LANDS)
	local over = fall * fall * (1.6 - 0.6 * fall)
	local bounce = if t > LANDS then math.sin(math.pi * Share(t, LANDS, LANDS + 0.16)) * 0.045 else 0
	local roll = Smooth(Share(t, LANDS - 0.2, LANDS + 0.12))
	local back = math.rad(9) * math.sin(math.pi * Share(t, 0, JOLT * 2.6))

	local straight = 1 - Smooth(Share(t, 0, LANDS * 0.7))
	local _, yaw = from:ToOrientation()
	local turn = CFrame.Angles(0, yaw * straight, 0) * CFrame.Angles(back, 0, 0) * CFrame.Angles(0, 0, -math.pi / 2 * over) * CFrame.Angles(0, math.pi / 2 * roll, 0)

	local down = turn:VectorToObjectSpace(Vector3.yAxis)
	local reach = math.abs(down.X) * HALF.X + math.abs(down.Y) * HALF.Y + math.abs(down.Z) * HALF.Z
	local low = FLOOR + reach + turn:VectorToWorldSpace(Vector3.yAxis).Y
	local drop = Smooth(Share(t, JOLT * 0.5, JOLT + 0.25))
	local across = Smooth(fall)
	local start = from.Position
	local at = V(start.X + (LIES.X - start.X) * across, low + math.max(start.Y, 0) * (1 - drop) + bounce, start.Z + (LIES.Z - start.Z) * across)
	local body = CFrame.new(at) * turn

	local thrown, folded = Smooth(Share(t, 0, 0.16)), Smooth(Share(t, 0.22, LANDS + 0.08))
	local function Of(side: string): CFrame
		return (was :: any)[side]:Lerp((OUT :: any)[side], thrown):Lerp((FOLDED :: any)[side], folded)
	end
	local rest = Smooth(Share(t, LANDS - 0.1, LANDS + 0.2))

	local g = Share(t, 0, GUN_LANDS)
	local held = from * V(0.35, 0.75, -1.35)
	local gunAt = held:Lerp(GUN_LIES, g)
	local z = held.Z + (GUN_LIES.Z - held.Z) * Smooth(math.min(g * 1.9, 1))
	local y = held.Y + (GUN_LIES.Y - held.Y) * g * g + math.sin(math.pi * g) * 0.5 + (if g >= 1 then math.sin(math.pi * Share(t, GUN_LANDS, GUN_LANDS + 0.14)) * 0.12 else 0)
	local flat = CFrame.Angles(0, math.rad(196), 0)
	local pointed = CFrame.Angles(0, yaw, 0) * CFrame.fromMatrix(Vector3.zero, V(0, -1, 0), V(-1, 0, 0), V(0, 0, -1))
	return {
		Body = body,
		Head = CFrame.Angles(math.rad(16) * thrown * (1 - rest) - math.rad(4) * rest, math.rad(24) * rest, math.rad(-10) * folded * (1 - rest)),
		Right = Of("Right"), Left = Of("Left"),
		RightLeg = CFrame.Angles(math.rad(14) * folded * (1 - rest), 0, math.rad(3) * rest),
		LeftLeg = CFrame.Angles(math.rad(-10) * folded * (1 - rest) + math.rad(5) * rest, 0, math.rad(-2) * rest),
		Gun = CFrame.new(gunAt.X, y, z) * pointed:Lerp(flat, Smooth(g)),
	}
end

return ClerkFall
