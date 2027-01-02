--!strict




local PlaneFlight = {}

PlaneFlight.SPEED = 105
PlaneFlight.COMES, PlaneFlight.GOES = 1260, 2100
PlaneFlight.LOW, PlaneFlight.HIGH = 27, 33
PlaneFlight.RADIUS = 300
PlaneFlight.FADE = 2.5
local STRAIGHT = 90
local BANK, ROLL = math.rad(27), 130
local SWERVES = { { 30, 470 }, { 7, 205 } }
local DIPS = { { 3.6, 350 }, { 1.4, 130 } }
local LEANS, MOST = 1.6, math.rad(40)
local STEADY, EASES = 70, 230
local DIVES, CLIMBS = 14, 30
local SLOWS, CATCHES, SINKS = 2.1, 1.3, 14
local OUT = 1

export type Flight = {
	Id: number,
	To: Vector3,
	Yaw: number,
	Turn: number,
	Sweep: number,
	High: number,
	R: number, S: number,
	B: number, E: number,
	From: Vector3,
}

local function Smooth(share: number): number
	share = math.clamp(share, 0, 1)
	return share * share * (3 - 2 * share)
end
local function Way(yaw: number): Vector3
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end


local function Along(t: number): number return PlaneFlight.SPEED / SLOWS * (1 - math.exp(-SLOWS * t)) end
local function Down(t: number): number return SINKS * (t - (1 - math.exp(-CATCHES * t)) / CATCHES) + 3 * (1 - math.exp(-3 * t)) end

function PlaneFlight.Fall(high: number): number
	local low, long = 0, 60
	for _ = 1, 40 do
		local middle = (low + long) / 2
		if Down(middle) < high then low = middle else long = middle end
	end
	return (low + long) / 2
end

function PlaneFlight.Drift(high: number): number return Along(PlaneFlight.Fall(high)) end

function PlaneFlight.Plan(id: number, to: Vector3, yaw: number, turn: number, sweep: number, high: number, begins: number): Flight
	local falls = PlaneFlight.Fall(high)
	local r = begins + PlaneFlight.COMES / PlaneFlight.SPEED
	return { Id = id, To = to, Yaw = yaw, Turn = turn, Sweep = sweep, High = high, B = begins, R = r, S = r + falls, E = r + PlaneFlight.GOES / PlaneFlight.SPEED,
		From = to - Way(yaw) * Along(falls) + Vector3.new(0, high, 0) }
end


function PlaneFlight.Write(flight: Flight): string
	local to = flight.To
	return ("%.1f,%.1f,%.1f,%.4f,%d,%.4f,%.1f,%.2f"):format(to.X, to.Y, to.Z, flight.Yaw, flight.Turn, flight.Sweep, flight.High, flight.B)
end
function PlaneFlight.Read(id: number, text: any): Flight?
	if type(text) ~= "string" then return nil end
	local n: { number } = {}
	for _, word in string.split(text, ",") do table.insert(n, tonumber(word) or 0 / 0) end
	for _, one in n do if one ~= one then return nil end end
	if #n ~= 8 then return nil end
	return PlaneFlight.Plan(id, Vector3.new(n[1], n[2], n[3]), n[4], n[5], n[6], n[7], n[8])
end


local function Weave(id: number, waves: { { number } }, studs: number): number
	local free = Smooth((-studs - STEADY) / EASES) + Smooth((studs - STRAIGHT) / EASES)
	if free == 0 then return 0 end
	local off = 0
	for i, wave in waves do off += wave[1] * math.sin(studs / wave[2] * 2 * math.pi + id * (1.7 + i)) end
	return off * free
end


function PlaneFlight.Point(flight: Flight, studs: number): Vector3
	local at = flight.From + Way(flight.Yaw) * math.min(studs, STRAIGHT)
	local round, k, heads = math.max(studs - STRAIGHT, 0), flight.Turn, flight.Yaw
	if round > 0 and flight.Sweep > 0 then
		local radius, yaw = PlaneFlight.RADIUS, flight.Yaw
		local turned = math.min(round / radius, flight.Sweep)
		local now = yaw + k * turned
		at += Vector3.new(math.cos(now) - math.cos(yaw), 0, math.sin(yaw) - math.sin(now)) * (radius / k)
		at += Way(now) * (round - turned * radius)
		heads = now
	else
		at += Way(flight.Yaw) * round
	end
	at += Vector3.new(math.cos(heads), 0, -math.sin(heads)) * Weave(flight.Id, SWERVES, studs)
	return at + Vector3.new(0, Weave(flight.Id, DIPS, studs) + DIVES * (1 - Smooth((studs + PlaneFlight.COMES) / 800)) + CLIMBS * Smooth((studs - 60) / 1100), 0)
end

function PlaneFlight.Studs(flight: Flight, now: number): number return (now - flight.R) * PlaneFlight.SPEED end


function PlaneFlight.Plane(flight: Flight, now: number): CFrame
	local studs = PlaneFlight.Studs(flight, now)
	local at, ahead = PlaneFlight.Point(flight, studs), PlaneFlight.Point(flight, studs + 2)
	local round = STRAIGHT + flight.Sweep * PlaneFlight.RADIUS
	local lean = Smooth((studs - STRAIGHT + ROLL / 2) / ROLL) * (1 - Smooth((studs - round + ROLL / 2) / ROLL))
	if flight.Sweep <= 0 then lean = 0 end

	local id, step = flight.Id, 12
	local pull = (Weave(id, SWERVES, studs + step) - 2 * Weave(id, SWERVES, studs) + Weave(id, SWERVES, studs - step)) / step ^ 2 * PlaneFlight.SPEED ^ 2
	local bank = math.clamp(BANK * flight.Turn * lean - LEANS * math.atan(pull / 196), -MOST, MOST)
	local t = now % 1000
	local shake = math.rad(2.4) * math.sin(t * 2.3 + id) + math.rad(1.1) * math.sin(t * 5.3 + id * 2)
	return CFrame.lookAt(at, ahead) * CFrame.Angles(math.rad(1.2) * math.sin(t * 3.1 + id), 0, bank + shake)
end


function PlaneFlight.Shown(flight: Flight, now: number): number
	return math.clamp(math.min(now - flight.B, flight.E - now) / PlaneFlight.FADE, 0, 1)
end


function PlaneFlight.Package(flight: Flight, now: number, door: Vector3?): CFrame
	local t = math.clamp(now - flight.R, 0, flight.S - flight.R)
	local at = flight.From + Way(flight.Yaw) * Along(t) - Vector3.new(0, math.min(Down(t), flight.High), 0)
	if door then at += PlaneFlight.Plane(flight, flight.R):VectorToWorldSpace(door) * (1 - Smooth(t / OUT)) end

	local wild = math.exp(-1.1 * t)
	return CFrame.new(at) * CFrame.Angles(0, flight.Yaw + t * 0.7, 0) * CFrame.Angles(wild * 2.6 * math.sin(t * 5), 0, (0.12 + wild) * math.sin(t * 3.4 + 0.6))
end


function PlaneFlight.Bob(at: Vector3, now: number): CFrame
	local t = now % 1000 + at.X
	return CFrame.new(at.X, at.Y + 0.28 * math.sin(t * 1.5), at.Z) * CFrame.Angles(0.1 * math.sin(t * 1.2), at.Z + 0.2 * math.sin(t * 0.3), 0.12 * math.sin(t * 0.9 + 1))
end


function PlaneFlight.Plunge(age: number): (number, CFrame)
	if not (age > 0 and age < 6) then return 0, CFrame.identity end
	local left = math.exp(-1.3 * age)
	return -4.2 * left * math.sin(3.4 * age), CFrame.Angles(0.55 * left * math.sin(4.6 * age), 0, 0.4 * left * math.sin(3.7 * age + 0.5))
end

return PlaneFlight
