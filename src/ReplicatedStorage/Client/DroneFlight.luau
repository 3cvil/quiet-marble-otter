--!strict



local DroneFlight = {}

DroneFlight.PACK = 10
DroneFlight.SPEED = 45
DroneFlight.LIFT = 25
DroneFlight.ROOF = 60
DroneFlight.DROP = 200
DroneFlight.FALL = 48
DroneFlight.HOVER = 1
DroneFlight.BOX = 3
local RAMP = 3
local SWAY, SWAY_IN, SWAY_OUT = 2.2, 3, 6
local STRAIGHT = 5
local SWING = 0.045

export type Flight = {
	Id: number,
	From: Vector3,
	Pad: number,
	Yaw: number,
	To: Vector3,
	High: number,
	L: number, A: number, B: number, C: number,
	R: number, E: number,
	Home: number,
	Rest: Vector3?,
}

local function Flat(from: Vector3, to: Vector3): number
	return math.sqrt((to.X - from.X) ^ 2 + (to.Z - from.Z) ^ 2)
end

local function Heading(flight: Flight): number
	return if Flat(flight.From, flight.To) > 0.01 then math.atan2(flight.From.X - flight.To.X, flight.From.Z - flight.To.Z) else flight.Yaw
end

local function Turn(from: number, to: number, share: number): number
	return from + ((to - from + math.pi) % (2 * math.pi) - math.pi) * share
end
local function Smooth(share: number): number
	share = math.clamp(share, 0, 1)
	return share * share * (3 - 2 * share)
end


local function Across(studs: number): (number, number)
	local ramp = math.min(RAMP, studs / DroneFlight.SPEED)
	return studs / DroneFlight.SPEED + ramp, ramp
end

function DroneFlight.Along(studs: number, seconds: number): (number, number, number)
	if studs < 0.01 then return 1, 0, 0 end
	local whole, ramp = Across(studs)
	if seconds <= 0 then return 0, 0, 0 elseif seconds >= whole then return 1, 0, 0 end
	local speed = DroneFlight.SPEED
	if seconds < ramp then return speed * seconds ^ 2 / (2 * ramp) / studs, seconds / ramp, math.sin(math.pi * seconds / ramp) end
	local left = whole - seconds
	if left < ramp then return 1 - speed * left ^ 2 / (2 * ramp) / studs, left / ramp, -math.sin(math.pi * left / ramp) end
	return speed * (seconds - ramp / 2) / studs, 1, 0
end


function DroneFlight.Plan(id: number, from: Vector3, to: Vector3, high: number, leaves: number, pad: number?, yaw: number?): Flight
	high = math.max(high, from.Y + DroneFlight.ROOF, to.Y + DroneFlight.DROP)
	local up, down, across = (high - from.Y) / DroneFlight.LIFT, (high - to.Y - DroneFlight.DROP) / DroneFlight.LIFT, Across(Flat(from, to))
	local a = leaves + up
	local b = a + across
	local c = b + down
	local r = c + DroneFlight.HOVER
	return { Id = id, Pad = pad or 0, Yaw = yaw or 0, From = from, To = to, High = high, L = leaves, A = a, B = b, C = c, R = r, E = r + DroneFlight.FALL,
		Home = r + DroneFlight.HOVER + down + across + up }
end


function DroneFlight.Write(flight: Flight): string
	local from, to, rest = flight.From, flight.To, flight.Rest
	local text = ("%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.2f,%d,%.2f"):format(from.X, from.Y, from.Z, to.X, to.Y, to.Z, flight.High, flight.L, flight.Pad, flight.Yaw)
	return if rest then text .. (",%.1f,%.1f,%.1f"):format(rest.X, rest.Y, rest.Z) else text
end
function DroneFlight.Read(id: number, text: any): Flight?
	if type(text) ~= "string" then return nil end
	local n: { number } = {}
	for _, word in string.split(text, ",") do table.insert(n, tonumber(word) or 0 / 0) end
	for _, one in n do if one ~= one then return nil end end
	if #n ~= 10 and #n ~= 13 then return nil end
	local flight = DroneFlight.Plan(id, Vector3.new(n[1], n[2], n[3]), Vector3.new(n[4], n[5], n[6]), n[7], n[8], n[9], n[10])
	if n[13] then flight.Rest = Vector3.new(n[11], n[12], n[13]) end
	return flight
end


function DroneFlight.Drone(flight: Flight, now: number): CFrame
	local from, to = flight.From, flight.To
	local y, share, fast, push = from.Y, 0, 0, 0
	local over = to.Y + DroneFlight.DROP

	local out = Heading(flight)
	local yaw = out + math.pi * Smooth((now - flight.R) / (2 * DroneFlight.HOVER))
	if now < flight.A then
		yaw = Turn(flight.Yaw, out, Smooth((now - flight.L) / (flight.A - flight.L)))
	elseif now > flight.Home - (flight.A - flight.L) then
		yaw = Turn(out + math.pi, flight.Yaw, Smooth(1 - (flight.Home - now) / (flight.A - flight.L)))
	end
	if now < flight.A then
		y += (flight.High - from.Y) * Smooth((now - flight.L) / (flight.A - flight.L))
	elseif now < flight.R + DroneFlight.HOVER then
		share, fast, push = DroneFlight.Along(Flat(from, to), now - flight.A)
		y = flight.High - (flight.High - over) * Smooth((now - flight.B) / math.max(flight.C - flight.B, 0.01))
	else
		local back = now - flight.R - DroneFlight.HOVER
		local up, down = flight.C - flight.B, flight.A - flight.L
		share, fast, push = DroneFlight.Along(Flat(from, to), back - up)
		share = 1 - share
		y = if back < up then over + (flight.High - over) * Smooth(back / up) else flight.High - (flight.High - from.Y) * Smooth((now - flight.Home + down) / down)
	end
	local air = math.clamp(math.min(now - flight.L, flight.Home - now) / 2, 0, 1)
	y += 0.35 * air * math.sin(now % 1000 * 1.7 + flight.Id)
	local at = Vector3.new(from.X + (to.X - from.X) * share, y, from.Z + (to.Z - from.Z) * share)
	return CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(-math.rad(9 * fast + 8 * push), 0, 0)
end


function DroneFlight.Spin(flight: Flight, now: number): number
	return math.clamp(math.min(now - flight.L + 2, flight.Home + 1.5 - now) / 2, 0, 1)
end


function DroneFlight.Box(flight: Flight, now: number): CFrame
	local to = flight.To
	if now >= flight.E then return CFrame.new(flight.Rest or to) end
	local since, left = math.max(now - flight.R, 0), flight.E - now
	local wide = SWAY * math.min(since / SWAY_IN, 1) * Smooth(left / SWAY_OUT)
	local x, z = wide * math.sin(since * 1.1 + flight.Id), 0.7 * wide * math.cos(since * 0.8 + flight.Id * 1.7)
	return CFrame.new(to.X + x, to.Y + DroneFlight.DROP * math.min(left / DroneFlight.FALL, 1), to.Z + z) * CFrame.Angles(-z * SWING, 0, x * SWING)
		* CFrame.Angles(0, Heading(flight) * (1 - Smooth(since / STRAIGHT)), 0)
end

return DroneFlight
