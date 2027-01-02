--!strict




local Crawl = {}

Crawl.SPEED = 2.4
Crawl.TURN = math.rad(120)
Crawl.STEP = 1.5
Crawl.SPOTS = { -2.2, -1.1, 0, 0.6, 1.2, 1.8, 2.4 }
Crawl.BLEND = 0.55

local FRONT, BEHIND = math.rad(43), math.rad(-20)
local REST = math.rad(27)
local REACH, DRIFT = 0.42, 0.2
local KNEEL = math.rad(33)

export type Sizes = { Torso: Vector3, Arm: Vector3, Leg: Vector3, Head: Vector3 }

local function Smooth(k: number): number return k * k * (3 - 2 * k) end
local function Length(arm: Vector3): number return arm.Y - arm.X / 2 end

local function Over(arm: Vector3, angle: number): number
	return Length(arm) * math.cos(angle) + arm.Z / 2 * math.abs(math.sin(angle))
end


function Crawl.Travel(arm: Vector3): number
	return Length(arm) * (math.sin(FRONT) - math.sin(BEHIND)) / (1 - DRIFT)
end


function Crawl.High(leg: Vector3): number
	return leg.Y * math.sin(KNEEL) + leg.Z / 2 * math.cos(KNEEL)
end


function Crawl.Along(phase: number): number
	if phase < REACH then return DRIFT * phase / REACH end
	local k = (phase - REACH) / (1 - REACH)
	return DRIFT + (1 - DRIFT) * (0.35 * k + 0.65 * Smooth(k))
end

function Crawl.Surge(phase: number): number
	if phase < REACH then return DRIFT / REACH end
	local k = (phase - REACH) / (1 - REACH)
	return (1 - DRIFT) / (1 - REACH) * (0.35 + 3.9 * k * (1 - k))
end


local function Limb(pivot: Vector3, way: Vector3, size: Vector3, inside: number, right: Vector3): CFrame
	local up = -way.Unit
	local side = (right - up * right:Dot(up)).Unit
	return CFrame.fromMatrix(pivot + way.Unit * (size.Y / 2 - inside), side, up, side:Cross(up))
end



function Crawl.Pose(phase: number, moving: number, time: number, sizes: Sizes): { [string]: CFrame }
	local torso, arm, leg, head = sizes.Torso, sizes.Arm, sizes.Leg, sizes.Head
	local out: { [string]: CFrame } = {}
	local breath = math.sin(time * 3.4)


	local angle, swing, shoulder
	if phase < REACH then
		local k = Smooth(phase / REACH)
		angle = BEHIND + (FRONT - BEHIND) * k
		swing = math.sin(math.pi * k)
		shoulder = Over(arm, BEHIND) + (Over(arm, FRONT) - Over(arm, BEHIND)) * k - 0.12 * swing
	else
		local done = (Crawl.Along(phase) - DRIFT) / (1 - DRIFT)
		angle = math.asin(math.sin(FRONT) + (math.sin(BEHIND) - math.sin(FRONT)) * done)
		swing, shoulder = 0, Over(arm, angle)
	end
	angle = REST + (angle - REST) * moving
	swing *= moving
	shoulder = Over(arm, REST) + (shoulder - Over(arm, REST)) * moving + 0.03 * breath * (1 - moving)


	local hips, along = Crawl.High(leg), torso.Y / 2 - arm.X / 2
	local pitch = math.asin(math.clamp((shoulder - hips) / (torso.Y / 2 + along), -0.6, 0.6))
	local pull = if phase < REACH then 0 else math.sin(math.pi * (phase - REACH) / (1 - REACH)) * moving
	local turn = CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, math.rad(-7 * swing + 4 * pull), math.rad(9 * swing - 6 * pull))
	out.RootJoint = CFrame.new(0, 0, math.sin(pitch) * torso.Y / 2) * turn
	local back = turn:Inverse()

	local lean = 0.45 * swing + 0.05
	out["Right Shoulder"] = Limb(Vector3.new(torso.X / 2 + arm.X / 2 - 0.1, along, 0), back * Vector3.new(lean, math.sin(angle), -math.cos(angle)), arm, arm.X / 2, back * Vector3.xAxis)

	out["Left Shoulder"] = Limb(Vector3.new(-torso.X / 2 - arm.X * 0.22, along - 0.1, -arm.Z * 0.42), Vector3.new(0.86, -0.42, -0.3 - 0.03 * breath), arm, arm.X / 2, Vector3.new(0, 1, 0))


	local push = math.sin(phase * 2 * math.pi) * moving
	for side, name in { [-1] = "Left Hip", [1] = "Right Hip" } do
		local down = if side < 0 then KNEEL - math.rad(5) + math.rad(5) * push else KNEEL - math.rad(3)
		local outward = if side < 0 then 0.06 else 0.2 + 0.05 * push
		out[name] = Limb(Vector3.new(side * torso.X / 4, -torso.Y / 2 + 0.1, 0), back * Vector3.new(side * outward, -math.cos(down), -math.sin(down)), leg, 0, back * Vector3.xAxis)
	end


	local up = math.rad(68 - 9 * swing - 12 * (1 - moving) + 2 * breath * (1 - moving)) - pitch
	out.Neck = CFrame.new(0, torso.Y / 2, 0) * CFrame.Angles(up, 0, math.rad(-7 * swing + 4 * pull)) * CFrame.new(0, head.Y / 2, 0)
	return out
end


function Crawl.Step(phase: number, way: number, arm: Vector3, dt: number): number
	local go = way / (Crawl.Travel(arm) * Crawl.Surge(phase))
	return (phase + math.clamp(go, 0, dt * 2.5 * Crawl.SPEED / Crawl.Travel(arm))) % 1
end


function Crawl.Turn(yaw: number, want: number, dt: number): number
	local off = (want - yaw + math.pi) % (2 * math.pi) - math.pi
	return yaw + math.clamp(off, -Crawl.TURN * dt, Crawl.TURN * dt)
end



function Crawl.Rest(ground: { number | false }): (number?, number)
	local first: number?, last: number? = nil, nil
	for i, high in ground do
		if high then first, last = first or i, i end
	end
	if not first or not last then return nil, 0 end
	local climb = 0
	if last > first then
		climb = math.clamp(((ground[last] :: number) - (ground[first] :: number)) / (Crawl.SPOTS[last] - Crawl.SPOTS[first]), -0.9, 0.9)
	end
	local under = -math.huge
	for i, high in ground do
		if high then under = math.max(under, high - climb * Crawl.SPOTS[i]) end
	end
	return under, climb
end


function Crawl.Lie(yaw: number, climb: number): CFrame
	local flat = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local way = (flat + Vector3.new(0, climb, 0)).Unit
	local right = flat:Cross(Vector3.yAxis).Unit
	return CFrame.fromMatrix(Vector3.zero, right, way, right:Cross(way))
end

return Crawl
