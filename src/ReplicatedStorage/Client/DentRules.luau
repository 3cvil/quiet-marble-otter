





local DentRules = {}

export type Hit = {
	At: Vector3,
	Way: Vector3,
	Deep: number,
	Wide: number, Tall: number,
}
export type Wheel = { At: Vector3, Radius: number, Wide: number }
export type Body = {
	Low: Vector3, High: Vector3,
	Cabin: { Low: Vector3, High: Vector3 }?,
	Wheels: { Wheel },
}

DentRules.Most = 10
DentRules.Bend = 18
local HARD = 95
local SHALLOW, DEEPEST = 0.3, 3.6
local SHARE = Vector3.new(0.17, 0.14, 0.155)
local SAME = 2.2
local THIN, THICK = 0.3, 6
local FAR = Vector3.new(12, 8, 24)

local ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local LETTERS, VALUES = {}, {}
for i = 1, 64 do
	LETTERS[i - 1] = ALPHABET:sub(i, i)
	VALUES[ALPHABET:byte(i)] = i - 1
end
local LONG = 12

local function Sane(v: any): boolean
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e5
end
local function Smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end




function DentRules.Deep(lost: number, thin: number): number
	if not (lost >= DentRules.Bend) then return 0 end
	local t = math.min((lost - DentRules.Bend) / (HARD - DentRules.Bend), 1)
	return SHALLOW + (DEEPEST - SHALLOW) * t ^ 1.15 * (1 + 0.25 * math.clamp(thin, 0, 1)) / 1.25
end


function DentRules.Limit(size: Vector3, way: Vector3): number
	local give = size * SHARE
	return math.abs(way.X) * give.X + math.abs(way.Y) * give.Y + math.abs(way.Z) * give.Z
end



local COLUMNS, ROWS = 9, 3
DentRules.Road = 0.75
local TOUCHING = 0.9


local function Leaves(half: Vector3, from: Vector3, way: Vector3): number?
	local out = math.huge
	for _, axis in { "X", "Y", "Z" } do
		local h, f, w = (half :: any)[axis], (from :: any)[axis], (way :: any)[axis]
		if math.abs(f) > h then return nil end
		if math.abs(w) > 1e-4 then out = math.min(out, ((if w > 0 then h else -h) - f) / w) end
	end
	return if out < math.huge then out else nil
end




function DentRules.Contact(low: Vector3, high: Vector3, out: Vector3, spare: number, Cast: (Vector3, Vector3, number, number) -> number?): (Vector3?, number, number)
	out = out.Unit
	local mid, half = (low + high) / 2, (high - low) / 2
	local across = if math.abs(out.Y) > 0.9 then Vector3.xAxis else out:Cross(Vector3.yAxis).Unit
	local up = across:Cross(out)
	local wide = math.abs(across.X) * half.X + math.abs(across.Z) * half.Z
	local tall = math.abs(up.X) * half.X + math.abs(up.Y) * half.Y + math.abs(up.Z) * half.Z
	local cell, row = wide * 2 / COLUMNS, tall * 1.5 / ROWS
	local found: { { U: number, V: number, Gap: number, Edge: number } } = {}
	local nearest = math.huge
	for i = 1, COLUMNS do
		for j = 1, ROWS do
			local u, v = ((i - 0.5) / COLUMNS * 2 - 1) * wide, ((j - 0.5) / ROWS * 2 - 1) * tall * 0.75
			local from = across * u + up * v
			local edge = Leaves(half, from, out)
			if not edge then continue end
			local far = Cast(mid + from, out * (edge + spare), cell, row)
			if not far or not (far >= 0) then continue end
			table.insert(found, { U = u, V = v, Gap = far - edge, Edge = math.min(edge, far) })
			nearest = math.min(nearest, far - edge)
		end
	end
	local u0, u1, v0, v1 = math.huge, -math.huge, math.huge, -math.huge
	for _, one in found do
		if one.Gap > nearest + TOUCHING then continue end
		u0, u1, v0, v1 = math.min(u0, one.U), math.max(u1, one.U), math.min(v0, one.V), math.max(v1, one.V)
	end
	if u0 > u1 then return nil, 0, 0 end
	local at = across * (u0 + u1) / 2 + up * (v0 + v1) / 2
	return mid + at + out * (Leaves(half, at, out) or 0), (u1 - u0) / 2 + cell * 0.35, (v1 - v0) / 2 + row * 0.5
end



function DentRules.Crash(low: Vector3, high: Vector3, stopped: Vector3, lost: number, spare: number, Cast: any): Hit?
	if not (Sane(stopped) and Sane(low) and Sane(high) and stopped.Magnitude > 1) then return nil end
	local out = stopped.Unit
	if out.Y < -0.6 then return nil end
	if out.Y < 0.6 then
		out = Vector3.new(out.X, 0, out.Z).Unit
	end
	local at, wide, tall = DentRules.Contact(low, high, out, spare, Cast)
	if not at then return nil end
	local deep = DentRules.Deep(math.min((lost + stopped.Magnitude) / 2, lost * 2), 1 - (wide - 0.6) / 2.5)
	if deep <= 0 then return nil end
	return { At = at, Way = -out, Deep = deep, Wide = wide, Tall = tall }
end



local function Letter(share: number): string
	return LETTERS[math.clamp(math.round(share * 63), 0, 63)]
end
local function Pair(share: number): string
	local n = math.clamp(math.round(share * 4095), 0, 4095)
	return LETTERS[n // 64] .. LETTERS[n % 64]
end

function DentRules.Pack(hits: { Hit }): string
	local out = {}
	for i, hit in hits do
		if i > DentRules.Most then break end
		table.insert(out, Pair(hit.At.X / FAR.X / 2 + 0.5) .. Pair(hit.At.Y / FAR.Y / 2 + 0.5) .. Pair(hit.At.Z / FAR.Z / 2 + 0.5)
			.. Letter(math.atan2(hit.Way.X, hit.Way.Z) / math.pi / 2 + 0.5) .. Letter(math.asin(math.clamp(hit.Way.Y, -1, 1)) / math.pi + 0.5)
			.. Letter(hit.Deep / 4) .. Letter((hit.Wide - THIN) / (THICK - THIN)) .. Letter((hit.Tall - THIN) / (THICK - THIN)) .. "0")
	end
	return table.concat(out)
end


function DentRules.Unpack(text: any): { Hit }
	local hits: { Hit } = {}
	if type(text) ~= "string" or #text % LONG ~= 0 or #text > LONG * DentRules.Most then return hits end
	for from = 1, #text, LONG do
		local n = table.create(LONG)
		for i = 0, LONG - 1 do
			local value = VALUES[text:byte(from + i)]
			if not value then return {} end
			n[i + 1] = value
		end
		local function Wide(i: number): number return (n[i] * 64 + n[i + 1]) / 4095 * 2 - 1 end
		local yaw, pitch = (n[7] / 63 - 0.5) * math.pi * 2, (n[8] / 63 - 0.5) * math.pi
		table.insert(hits, {
			At = Vector3.new(Wide(1), Wide(3), Wide(5)) * FAR,
			Way = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)),
			Deep = n[9] / 63 * 4, Wide = THIN + n[10] / 63 * (THICK - THIN), Tall = THIN + n[11] / 63 * (THICK - THIN),
		})
	end
	return hits
end



function DentRules.Add(hits: { Hit }, hit: Hit, size: Vector3): boolean
	if not (Sane(hit.At) and Sane(hit.Way) and Sane(size) and hit.Way.Magnitude > 0.5) then return false end
	if not (hit.Deep >= SHALLOW * 0.9 and hit.Wide >= 0 and hit.Tall >= 0) then return false end
	local way = hit.Way.Unit
	local most = DentRules.Limit(size, way)
	local at = hit.At:Max(-FAR):Min(FAR)
	local new = { At = at, Way = way, Deep = math.min(hit.Deep, most), Wide = math.clamp(hit.Wide, THIN, THICK), Tall = math.clamp(hit.Tall, THIN, THICK) }
	for _, old in hits do
		if (old.At - at).Magnitude < SAME and old.Way:Dot(way) > 0.8 then
			local bigger = if new.Deep > old.Deep then new else old
			local deep = math.min(math.sqrt(old.Deep ^ 2 + new.Deep ^ 2), most)
			old.At, old.Way, old.Wide, old.Tall = bigger.At, bigger.Way, math.max(old.Wide, new.Wide * 0.8), math.max(old.Tall, new.Tall * 0.8)
			old.Deep = deep
			return true
		end
	end
	if #hits >= DentRules.Most then
		local least = 1
		for i, old in hits do
			if old.Deep < hits[least].Deep then least = i end
		end
		if hits[least].Deep >= new.Deep then return false end
		table.remove(hits, least)
	end
	table.insert(hits, new)
	return true
end


function DentRules.Alike(a: { Hit }, b: { Hit }): boolean
	if #a ~= #b then return false end
	for i, hit in a do
		local other = b[i]
		if not ((hit.At - other.At).Magnitude <= 0.4 and hit.Way:Dot(other.Way) >= 0.96 and math.abs(hit.Deep - other.Deep) <= 0.15
			and math.abs(hit.Wide - other.Wide) <= 0.5 and math.abs(hit.Tall - other.Tall) <= 0.5) then return false end
	end
	return true
end


function DentRules.Crumpled(low: Vector3, high: Vector3): { Hit }
	local size, mid = high - low, (high + low) / 2
	local hits = {}
	local function Hit(x: number, y: number, z: number, way: Vector3, share: number, wide: number)
		way = way.Unit
		table.insert(hits, {
			At = mid + size / 2 * Vector3.new(x, y, z), Way = way, Deep = DentRules.Limit(size, way) * share,
			Wide = math.clamp(wide, THIN, THICK), Tall = math.clamp(size.Y / 2, THIN, THICK),
		})
	end
	Hit(-0.4, 0, -1, Vector3.new(0.2, 0.1, 1), 0.95, size.X * 0.3)
	Hit(0.6, 0, -1, Vector3.new(-0.2, 0, 1), 0.7, size.X * 0.15)
	Hit(0.3, 0, 1, Vector3.new(0, 0.1, -1), 0.9, size.X * 0.35)
	Hit(-1, 0, 0.05, Vector3.new(1, 0, 0.2), 0.8, size.Z * 0.12)
	Hit(1, 0.1, -0.2, Vector3.new(-1, 0, -0.1), 0.7, size.Z * 0.1)
	Hit(0.1, 1, 0.15, Vector3.new(0.1, -1, 0), 1, size.Z * 0.13)
	Hit(-0.2, 0.6, -0.6, Vector3.new(0, -1, 0.2), 0.9, size.X * 0.2)
	return hits
end




local function Ridge(t: number): number
	return 1 - 4 * math.abs(t - math.floor(t) - 0.5)
end


function DentRules.Give(body: Body, p: Vector3): number
	local cabin = body.Cabin
	if not cabin then return 1 end
	local along = math.min(p.Z - cabin.Low.Z, cabin.High.Z - p.Z)
	local inside = Smooth(along / 1.6 + 0.35)
	local over = Smooth((p.Y - cabin.Low.Y) / 0.9 + 0.5)
	return 1 - inside * (0.14 + 0.46 * over)
end

local ROOM = 1.3

local function Clear(body: Body, was: Vector3, now: Vector3): Vector3
	for _, wheel in body.Wheels do
		local side = if wheel.At.X >= 0 then 1 else -1
		local wasOut = (was.X - wheel.At.X) * side
		local out = (now.X - wheel.At.X) * side
		local dy, dz = now.Y - wheel.At.Y, now.Z - wheel.At.Z
		local far = math.sqrt(dy * dy + dz * dz)
		local before = math.sqrt((was.Y - wheel.At.Y) ^ 2 + (was.Z - wheel.At.Z) ^ 2)
		if before < wheel.Radius * 0.98 and math.abs(wasOut) < wheel.Wide + 0.06 then return was end
		if math.abs(out) > wheel.Wide + 2.3 then continue end
		local room = wheel.Radius * ROOM

		local near = 1 - Smooth((math.abs(out) - wheel.Wide - 0.7) / 1.6)
		local least = math.min(before, room)
		if far < least then

			local across = math.sqrt(math.max(least * least - dy * dy, 0))
			if math.abs(was.Z - wheel.At.Z) >= across * 0.98 then
				now += Vector3.new(0, 0, ((if was.Z > wheel.At.Z then across else -across) - dz) * near)
			else
				local over = math.sqrt(math.max(least * least - dz * dz, 0))
				now += Vector3.new(0, ((if was.Y > wheel.At.Y then over else -over) - dy) * near, 0)
			end
		end
		if wasOut > wheel.Wide * 0.6 and far < wheel.Radius * 1.3 then
			local edge = math.min(wasOut, wheel.Wide + 0.06)
			if out < edge then now = Vector3.new(wheel.At.X + edge * side, now.Y, now.Z) end
		elseif wasOut < -wheel.Wide * 0.6 and far < wheel.Radius * 1.3 then

			local edge = math.max(wasOut, -wheel.Wide - 0.06)
			if out > edge then now = Vector3.new(wheel.At.X + edge * side, now.Y, now.Z) end
		end
	end
	return now
end



function DentRules.Move(body: Body, hits: { Hit }, p: Vector3): Vector3
	if #hits == 0 then return p end
	local size, mid = body.High - body.Low, (body.High + body.Low) / 2
	local scale = math.clamp(size.Z / 20, 0.35, 1.2)
	local now = p
	for _, hit in hits do
		local way, deep = hit.Way, hit.Deep
		local across = if math.abs(way.Y) > 0.9 then Vector3.xAxis else way:Cross(Vector3.yAxis).Unit
		local up = across:Cross(way)
		local from = now - hit.At
		local s, u, v = from:Dot(way), from:Dot(across), from:Dot(up)
		local long = deep * 1.8 + 0.6 * scale
		if s > long * 1.6 then continue end
		local soft = (0.7 + deep * 0.55) * math.max(scale, 0.5)
		local side = 1 - Smooth((math.abs(u) - hit.Wide) / soft)
		local rise = 1 - Smooth((math.abs(v) - hit.Tall) / (soft * 1.3))
		local reach = side * rise
		if reach <= 0 then continue end
		local t = math.clamp(s / long, 0, 1)
		local give = DentRules.Give(body, p)
		local seed = hit.At.X * 7.31 + hit.At.Z * 3.17 + hit.At.Y

		local squeezed = deep * reach * give * (0.25 + 3 * t * (1 - t)) * (1 - Smooth((s / long - 1) / 0.6))
		local lean = math.noise(u * 0.5 / scale, v * 0.5 / scale, seed) * 0.5
		local fold = Ridge(s / (2.4 * scale) + lean + seed) * 0.65 + Ridge(u / (3.1 * scale) + s / (5 * scale) + seed * 1.7) * 0.35

		local ragged = 0.84 + 0.2 * Ridge(u / (2.7 * scale) + v * 0.22 / scale + lean * 1.6 + seed * 0.7) + 0.12 * Ridge(v / (2.1 * scale) + lean + seed)
		local push = deep * reach * give * (1 - t) * ragged
		local away = Vector3.new((p.X - mid.X) / (size.X / 2), (p.Y - mid.Y) / (size.Y / 2) * 1.15, (p.Z - mid.Z) / (size.Z / 2))
		away -= way * away:Dot(way)
		local bulge = away * squeezed * (0.1 + 0.42 * fold)

		if math.abs(way.Y) < 0.6 and away.Y > 0.25 then
			local tent = 1 - math.abs(s / long * 1.7 - 1)
			if tent > 0 then bulge += Vector3.yAxis * (tent * deep * 0.42 * reach * give * Smooth((away.Y - 0.25) / 0.35)) end
		end
		local f = 0.62 / scale
		local rough = Vector3.new(math.noise(p.X * f, p.Y * f + seed, p.Z * f), math.noise(p.X * f + 31.7, p.Y * f, p.Z * f + seed), math.noise(p.X * f, p.Y * f + 17.3, p.Z * f - seed))
			* math.min(deep, 1.6) * 0.34 * reach * give * (1 - 0.8 * t)
		now += way * push + bulge + rough
	end
	local gone, most = now - p, size * SHARE * 1.12
	gone = Vector3.new(math.clamp(gone.X, -most.X, most.X), math.clamp(gone.Y, -most.Y, most.Y), math.clamp(gone.Z, -most.Z, most.Z))
	return Clear(body, p, p + gone)
end




local FURTHEST = 4
function DentRules.Coarse(body: Body, p: Vector3, by: Vector3, gain: Vector3, jag: number): Vector3
	local long = body.High.Z - body.Low.Z
	local along = (p.Z - (body.Low.Z + body.High.Z) / 2) / math.max(long, 0.1) * 2
	local ends = if along < 0 then gain.X else gain.Z
	by *= gain.Y + (ends - gain.Y) * math.clamp(math.abs(along) * 2 - 0.7, 0, 1)
	if by.Magnitude > FURTHEST then by = by.Unit * FURTHEST end
	local f = 0.45
	return by + Vector3.new(math.noise(p.X * f, p.Y * f, p.Z * f + 9), math.noise(p.X * f, p.Y * f + 5, p.Z * f) * 0.6, math.noise(p.X * f + 3, p.Y * f, p.Z * f))
		* by.Magnitude * jag
end

return DentRules
