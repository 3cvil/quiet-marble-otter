--!strict



local MilkPose = {}

MilkPose.SIPS = 5
MilkPose.RAISE = 0.4
MilkPose.GULP = 1

local SCALE = 0.62

local LOW, SHOULDER, TOP = -0.95, -0.27, 0.64
local WIDE = { From = -0.55, To = 0.56, Deep = 0.52 }
local NARROW = { From = -0.19, To = 0.5, Deep = 0.5 }
MilkPose.LABEL = { At = Vector3.new(0.02, -0.6, 0.318), Size = Vector3.new(0.92, 0.5, 0) }
local CAP, GRIP = Vector3.new(0.03, 0.98, 0), Vector3.new(-0.5, 0.25, 0)

export type Box = { At: Vector3, Size: Vector3 }

local AREA_WIDE = (WIDE.To - WIDE.From) * WIDE.Deep
local AREA_NARROW = (NARROW.To - NARROW.From) * NARROW.Deep
local ALL = AREA_WIDE * (SHOULDER - LOW) + AREA_NARROW * (TOP - SHOULDER)
local THIN = 0.02


function MilkPose.Milk(full: number, tip: number): { [string]: Box }
	local volume = math.clamp(full, 0, 1) * ALL
	local foot = AREA_WIDE * (SHOULDER - LOW)
	local neck = AREA_NARROW * (TOP - SHOULDER)
	local surface = if volume <= foot then LOW + volume / AREA_WIDE else SHOULDER + (volume - foot) / AREA_NARROW
	local under = if volume <= neck then TOP - volume / AREA_NARROW else SHOULDER - (volume - neck) / AREA_WIDE

	local from, to = LOW + (under - LOW) * tip, surface + (TOP - surface) * tip
	local function Block(part: typeof(WIDE), low: number, high: number): Box
		local a, b = math.clamp(from, low, high), math.clamp(to, low, high)
		if b - a < THIN then return { At = Vector3.new((part.From + part.To) / 2, a, 0) * SCALE, Size = Vector3.zero } end
		return {
			At = Vector3.new((part.From + part.To) / 2, (a + b) / 2, 0) * SCALE,
			Size = Vector3.new(part.To - part.From, b - a, part.Deep) * SCALE,
		}
	end
	return { MilkLow = Block(WIDE, LOW, SHOULDER), MilkHigh = Block(NARROW, SHOULDER, TOP) }
end

local SHOULDER_AT, SHOULDER_IN_ARM = Vector3.new(1, 0.5, 0), Vector3.new(-0.5, 0.5, 0)
local NECK, HEAD = Vector3.new(0, 1, 0), Vector3.new(0, 0.5, 0)
local LIPS = Vector3.new(0.02, -0.2, -0.5)
local LEAN = { Head = { 12, 30 }, Bottle = { 14, 46 } }

export type Pose = { Head: CFrame, Bottle: CFrame, Arm: CFrame }


function MilkPose.Drink(full: number, swallow: number): Pose
	local empty = 1 - math.clamp(full, 0, 1)
	local back = math.rad(LEAN.Head[1] + (LEAN.Head[2] - LEAN.Head[1]) * empty + 3 * swallow)
	local tip = math.rad(LEAN.Bottle[1] + (LEAN.Bottle[2] - LEAN.Bottle[1]) * empty + 4 * swallow)
	local head = CFrame.new(NECK) * CFrame.Angles(back, 0, 0) * CFrame.new(HEAD)
	local lips = head * LIPS

	local up = Vector3.new(0, -math.sin(tip), math.cos(tip))
	local handle = Vector3.new(0.75, -0.65, 0)
	handle = (handle - up * handle:Dot(up)).Unit
	local x = -handle
	local bottle = CFrame.fromMatrix(Vector3.zero, x, up, x:Cross(up))
	bottle += lips - bottle * (CAP * SCALE)

	local hand = bottle * (GRIP * SCALE)
	local y = -(hand - SHOULDER_AT).Unit
	local z = up - y * up:Dot(y)
	z = z.Unit
	local arm = CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
	arm += SHOULDER_AT - arm * SHOULDER_IN_ARM
	return { Head = head, Bottle = bottle, Arm = arm }
end

return MilkPose
