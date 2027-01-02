--!strict




local EatPose = {}

EatPose.TIME = 1.8
EatPose.RAISE = 0.3
EatPose.BITES = 3



type Way = { Size: number, Mouth: Vector3, Tip: { number } }
local BITTEN = { 0, 0 }
EatPose.Ways = {
	Chips = { Size = 1.5, Mouth = Vector3.new(0, 0.95, 0.3), Tip = { 55, 75 } },
	Soda = { Size = 1.05, Mouth = Vector3.new(0, 1, 0.6), Tip = { 30, 70 } },
	["Hot dog"] = { Size = 1.2, Mouth = Vector3.new(0, 0, 0.95), Tip = BITTEN },
	Burger = { Size = 1.25, Mouth = Vector3.new(0, 0, 0.85), Tip = BITTEN },
	Pizza = { Size = 1.28, Mouth = Vector3.new(0, 0, 0.9), Tip = BITTEN },
	["Bloxy Cola"] = { Size = 1.23, Mouth = Vector3.new(0, 1, 0.6), Tip = { 30, 70 } },
	Apple = { Size = 0.85, Mouth = Vector3.new(0, 0.1, 0.85), Tip = BITTEN },
	Banana = { Size = 1.25, Mouth = Vector3.new(0, 0.2, 0.95), Tip = BITTEN },
	Smoothie = { Size = 1.5, Mouth = Vector3.new(0, 1, 0), Tip = { 8, 16 } },
	Salad = { Size = 1.35, Mouth = Vector3.new(0, 1, 0.9), Tip = { 8, 16 } },
} :: { [string]: Way }

local SHOULDER_AT, SHOULDER_IN_ARM = Vector3.new(1, 0.5, 0), Vector3.new(-0.5, 0.5, 0)
local NECK, HEAD = Vector3.new(0, 1, 0), Vector3.new(0, 0.5, 0)
local LIPS = Vector3.new(0, -0.2, -0.56)
local TURN = math.rad(-12)
local SQUEEZE = 0.05
local AWAY = 0.14

export type Pose = { Head: CFrame, Food: CFrame, Arm: CFrame }


function EatPose.Pose(food: string, size: Vector3, done: number): Pose
	local way = EatPose.Ways[food]
	local tipped = way.Tip[2] > 0
	local bite = (1 - math.cos(done * EatPose.BITES * 2 * math.pi)) / 2
	local back = math.rad(if tipped then 4 + 10 * done + 2 * bite else -5 * bite)
	local head = CFrame.new(NECK) * CFrame.Angles(0, TURN, 0) * CFrame.Angles(back, 0, 0) * CFrame.new(HEAD)
	local tip = math.rad(way.Tip[1] + (way.Tip[2] - way.Tip[1]) * done)
	local turned = CFrame.Angles(0, TURN, 0) * CFrame.Angles(tip, 0, 0)
	local at = head * (LIPS - Vector3.new(0, 0, if tipped then 0 else AWAY * (1 - bite))) - turned * (way.Mouth * size / 2)


	local to = at - SHOULDER_AT
	local side = size.X / 2 - SQUEEZE
	local along = to.Unit
	local out = Vector3.xAxis - along * along.X
	local angle = math.asin(math.min(side / to.Magnitude, 1))
	local y = -(along * math.cos(angle) + out.Unit * math.sin(angle))
	local x = out.Unit * math.cos(angle) - along * math.sin(angle)
	local arm = CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
	arm += SHOULDER_AT - arm * SHOULDER_IN_ARM
	return { Head = head, Food = turned + at, Arm = arm }
end

return EatPose
