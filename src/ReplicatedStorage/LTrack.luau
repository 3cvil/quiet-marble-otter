--!strict




local CORNERS = {
	Vector3.new(-1025, 0, -1135),
	Vector3.new(-940, 0, -1132),
	Vector3.new(-926, 0, -1000),
	Vector3.new(-936, 0, -880),
	Vector3.new(-978, 0, -745),
	Vector3.new(-960, 0, -260),
	Vector3.new(-938, 0, -95),
	Vector3.new(-883, 0, 75),
	Vector3.new(-900, 0, 380),
	Vector3.new(-930, 0, 650),
	Vector3.new(-958, 0, 880),
	Vector3.new(-978, 0, 1060),
	Vector3.new(-990, 0, 1200),
	Vector3.new(-1050, 0, 1285),
	Vector3.new(-1145, 0, 1390),
	Vector3.new(-1150, 0, 1490),
	Vector3.new(-1100, 0, 1565),
	Vector3.new(-1025, 0, 1575),
}
local BEND = 70
local STEP = 4
local LOW, HIGH = 261, 273.5
local SOUTH_DOWN = { -640, -340 }
local NORTH_UP = { 800, 1080 }

local LTrack = {}

local function Smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function Height(z: number): number
	local south = 1 - Smooth((z - SOUTH_DOWN[1]) / (SOUTH_DOWN[2] - SOUTH_DOWN[1]))
	local north = Smooth((z - NORTH_UP[1]) / (NORTH_UP[2] - NORTH_UP[1]))
	return LOW + (HIGH - LOW) * math.max(south, north)
end


local rough: { Vector3 } = { CORNERS[1] }
for i = 2, #CORNERS - 1 do
	local a, b, c = CORNERS[i - 1], CORNERS[i], CORNERS[i + 1]
	local from = b + (a - b).Unit * math.min(BEND, (a - b).Magnitude * 0.45)
	local to = b + (c - b).Unit * math.min(BEND, (c - b).Magnitude * 0.45)
	for k = 0, 16 do
		local t = k / 16
		table.insert(rough, from:Lerp(b, t):Lerp(b:Lerp(to, t), t))
	end
end
table.insert(rough, CORNERS[#CORNERS])

local points: { Vector3 } = {}
local carry = 0
for i = 1, #rough - 1 do
	local a, b = rough[i], rough[i + 1]
	local length = (b - a).Magnitude
	while carry < length do
		local p = a:Lerp(b, carry / length)
		table.insert(points, Vector3.new(p.X, Height(p.Z), p.Z))
		carry += STEP
	end
	carry -= length
end

LTrack.Points = points
LTrack.Step = STEP
LTrack.Length = (#points - 1) * STEP


function LTrack.At(distance: number): Vector3
	local f = math.clamp(distance / STEP, 0, #points - 1)
	local i = math.min(math.floor(f), #points - 2)
	return points[i + 1]:Lerp(points[i + 2], f - i)
end


function LTrack.CarAt(distance: number, length: number, side: number): CFrame
	local back, front = LTrack.At(distance - length * 0.35), LTrack.At(distance + length * 0.35)
	return CFrame.lookAt((back + front) / 2, front) * CFrame.new(side, 0, 0)
end

return LTrack
