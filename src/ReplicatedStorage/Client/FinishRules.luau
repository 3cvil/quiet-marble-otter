--!native






local FinishRules = {}

export type Scrape = {
	At: Vector3,
	Way: Vector3,
	Along: Vector3,
	Long: number, Tall: number,
	Heavy: number,
}
export type Body = { Low: Vector3, High: Vector3, Wheels: { { At: Vector3, Radius: number } } }

local noise, clamp, floor, abs, sqrt = math.noise, math.clamp, math.floor, math.abs, math.sqrt
local function Smooth(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function Sane(v: any): boolean
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e5
end

local ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local LETTERS, VALUES = {}, {}
for i = 1, 64 do
	LETTERS[i - 1] = ALPHABET:sub(i, i)
	VALUES[ALPHABET:byte(i)] = i - 1
end
local function Letter(share: number): string
	return LETTERS[clamp(math.round(share * 63), 0, 63)]
end
local function Pair(share: number): string
	local n = clamp(math.round(share * 4095), 0, 4095)
	return LETTERS[n // 64] .. LETTERS[n % 64]
end



FinishRules.Steps = 16
FinishRules.SaltSteps = 4
local FILTHY = 62000
local FASTEST = 170
FinishRules.Ground = { Road = 1, Snow = 2.2, Soft = 3 }
FinishRules.Falling = 1.6


function FinishRules.Grow(dirt: number, salt: number, moved: number, dt: number, ground: number, falling: number, salty: boolean): (number, number)
	if not (moved > 0 and dt > 0 and ground >= 0 and falling >= 0) then return dirt, salt end
	moved = math.min(moved, FASTEST * dt)
	local more = moved / FILTHY * math.min(ground, 4) * (1 + (FinishRules.Falling - 1) * math.min(falling, 1))

	more *= 1.35 - 0.7 * dirt
	if not (more > 0) then return dirt, salt end
	local now = math.min(dirt + more, 1)

	local share = more / math.max(now, 0.12)
	return now, clamp(salt + ((if salty then 1 else 0) - salt) * math.min(share, 1), 0, 1)
end

function FinishRules.PackDirt(dirt: number, salt: number): string?
	if not (dirt >= 0 and salt >= 0) then return nil end
	local step = floor(math.min(dirt, 1) * FinishRules.Steps + 1e-6)
	if step < 1 then return nil end
	return LETTERS[step] .. LETTERS[math.round(math.min(salt, 1) * FinishRules.SaltSteps)]
end

function FinishRules.UnpackDirt(text: any): (number, number)
	if type(text) ~= "string" or #text ~= 2 then return 0, 0 end
	local step, salt = VALUES[text:byte(1)], VALUES[text:byte(2)]
	if not step or not salt or step > FinishRules.Steps or salt > FinishRules.SaltSteps then return 0, 0 end
	return step / FinishRules.Steps, salt / FinishRules.SaltSteps
end



FinishRules.Most = 12
local LONG = 14
local FAR = Vector3.new(12, 8, 24)
local SAME = 1.8
local SHORT, LONGEST = 0.3, 7
local LIGHTEST = 0.12


local function Square(way: Vector3, along: Vector3): (Vector3?, Vector3?)
	if not (Sane(way) and Sane(along) and way.Magnitude > 1e-3) then return nil, nil end
	way = way.Unit
	along -= way * along:Dot(way)
	if not (along.Magnitude > 1e-3) then
		along = if abs(way.Y) > 0.9 then Vector3.zAxis else way:Cross(Vector3.yAxis)
		along -= way * along:Dot(way)
	end
	return way, along.Unit
end

local function Facing(v: Vector3): (number, number)
	return math.atan2(v.X, v.Z) / math.pi / 2 + 0.5, math.asin(clamp(v.Y, -1, 1)) / math.pi + 0.5
end
local function Turned(yaw: number, pitch: number): Vector3
	yaw, pitch = (yaw / 63 - 0.5) * math.pi * 2, (pitch / 63 - 0.5) * math.pi
	return Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
end

function FinishRules.Pack(scrapes: { Scrape }): string
	local out = {}
	for i, s in scrapes do
		if i > FinishRules.Most then break end
		local a, b = Facing(s.Way)
		local c, d = Facing(s.Along)
		table.insert(out, Pair(s.At.X / FAR.X / 2 + 0.5) .. Pair(s.At.Y / FAR.Y / 2 + 0.5) .. Pair(s.At.Z / FAR.Z / 2 + 0.5)
			.. Letter(a) .. Letter(b) .. Letter(c) .. Letter(d)
			.. Letter((s.Long - SHORT) / (LONGEST - SHORT)) .. Letter((s.Tall - SHORT) / (LONGEST - SHORT)) .. Letter(s.Heavy) .. "0")
	end
	return table.concat(out)
end


function FinishRules.Unpack(text: any): { Scrape }
	local scrapes: { Scrape } = {}
	if type(text) ~= "string" or #text % LONG ~= 0 or #text > LONG * FinishRules.Most then return scrapes end
	for from = 1, #text, LONG do
		local n = table.create(LONG)
		for i = 0, LONG - 1 do
			local value = VALUES[text:byte(from + i)]
			if not value then return {} end
			n[i + 1] = value
		end
		local function Wide(i: number): number return (n[i] * 64 + n[i + 1]) / 4095 * 2 - 1 end
		local way, along = Square(Turned(n[7], n[8]), Turned(n[9], n[10]))
		if not way or not along then continue end
		table.insert(scrapes, {
			At = Vector3.new(Wide(1), Wide(3), Wide(5)) * FAR, Way = way, Along = along,
			Long = SHORT + n[11] / 63 * (LONGEST - SHORT), Tall = SHORT + n[12] / 63 * (LONGEST - SHORT), Heavy = n[13] / 63,
		})
	end
	return scrapes
end




function FinishRules.Add(scrapes: { Scrape }, new: Scrape): boolean
	local way, along = Square(new.Way, new.Along)
	if not way or not along or not Sane(new.At) or not (new.Heavy >= LIGHTEST and new.Long > 0 and new.Tall > 0) then return false end
	local at = new.At:Max(-FAR):Min(FAR)
	local heavy = math.min(new.Heavy, 1)
	local long, tall = clamp(new.Long, SHORT, LONGEST), clamp(new.Tall, SHORT, LONGEST)
	for _, old in scrapes do
		if old.Way:Dot(way) < 0.7 then continue end
		local gap = at - old.At
		local by = gap:Dot(old.Along)

		if abs(by) > math.max(SAME, (old.Long + long) * 0.6) or (gap - old.Along * by).Magnitude > SAME then continue end
		local was = old.Heavy
		local more, less = math.max(was, heavy), math.min(was, heavy)
		old.Heavy = math.min(sqrt(more * more + less * less * 0.35), math.max(more, math.min(heavy * 2, 0.92)))
		local front, back = math.max(old.Long, by + long), math.min(-old.Long, by - long)
		local reach = math.min((front - back) / 2, LONGEST)
		local shifted = old.Along * clamp((front + back) / 2, -1.5, 1.5)
		local grown = reach > old.Long + 0.1
		if grown then old.At, old.Long = (old.At + shifted):Max(-FAR):Min(FAR), reach end
		if tall > old.Tall then
			old.Tall = math.min(old.Tall + (tall - old.Tall) * 0.6, LONGEST)
		end
		return grown or old.Heavy > was + 0.008
	end
	if #scrapes >= FinishRules.Most then
		local least = 1
		for i, old in scrapes do
			if old.Heavy < scrapes[least].Heavy then least = i end
		end
		if scrapes[least].Heavy >= heavy then return false end
		table.remove(scrapes, least)
	end
	table.insert(scrapes, { At = at, Way = way, Along = along, Long = long, Tall = tall, Heavy = heavy })
	return true
end



function FinishRules.Grown(was: string, now: string): boolean
	if was == "" or #was ~= #now then return false end
	local old, new = FinishRules.Unpack(was), FinishRules.Unpack(now)
	if #old ~= #new then return false end
	for i, scrape in new do
		if scrape.Way:Dot(old[i].Way) < 0.98 or (scrape.At - old[i].At).Magnitude > SAME * 2 then return false end
	end
	return true
end


local BACK = 2
function FinishRules.Keeps(place: number, most: number, has: boolean): boolean
	return place <= most or (has and most > 0 and place <= most + BACK)
end



function FinishRules.Crash(at: Vector3, way: Vector3, wide: number, tall: number, slid: Vector3, lost: number): Scrape?
	local push, along = Square(way, slid)
	if not push or not along or not Sane(at) or not (lost > 0 and wide > 0 and tall > 0) then return nil end
	local across = slid - push * slid:Dot(push)
	local moving = if across.Magnitude > 4 then math.min(across.Magnitude / 45, 1) else 0

	return {
		At = at, Way = push, Along = along, Heavy = clamp(0.42 + (lost - 18) / 90, 0.35, 1),
		Long = clamp(wide * 0.9 + moving * 2.6, SHORT, LONGEST), Tall = clamp(tall * 0.8, 0.5, 1.6),
	}
end


function FinishRules.Rub(at: Vector3, way: Vector3, along: Vector3, moved: number, speed: number, tall: number): Scrape?
	if not (Sane(at) and Sane(way) and Sane(along) and moved > 0 and speed > 0 and tall > 0) then return nil end
	return { At = at, Way = way, Along = along, Heavy = clamp(0.16 + speed / 420, 0.16, 0.4), Long = clamp(0.8 + moved * 0.12, 0.8, 2.4), Tall = clamp(tall, 0.3, 1.1) }
end




local DUST, MUD = Vector3.new(164, 144, 116), Vector3.new(114, 94, 70)
local SALT, SLUSH = Vector3.new(196, 199, 201), Vector3.new(128, 128, 127)



function FinishRules.Dirt(body: Body, p: Vector3, n: Vector3, dirt: number, salt: number): (Vector3, number)
	if not (dirt > 0) then return DUST, 0 end
	local low, high = body.Low, body.High
	local tall = high.Y - low.Y
	local up = (p.Y - low.Y) / tall
	local side, top = abs(n.X), math.max(n.Y, 0)
	local big = noise(p.X * 0.35 + 7.1, p.Y * 0.5, p.Z * 0.28)
	local mid = noise(p.X * 1.1, p.Y * 1.3 + 3.7, p.Z * 0.9)

	local much = 1.02 - Smooth(up / 0.62) * 0.82
	for _, wheel in body.Wheels do
		if (wheel.At.X > 0) ~= (p.X > 0) then continue end
		local back, over = p.Z - wheel.At.Z, p.Y - wheel.At.Y
		local r = wheel.Radius
		local away = sqrt(back * back + over * over)
		much += 0.42 * (1 - Smooth((away - r) / (r * 0.7)))
		if back > 0 then
			local rise = over - back * 0.22
			much += 0.55 * Smooth(back / (r * 1.6)) * (1 - Smooth((back - r) / (r * 3.2))) * (1 - Smooth((rise + mid * 1.2) / (r * 1.5)))
		end
	end
	if n.Z > 0.35 then much += 0.4 * n.Z * (1 - Smooth((up - 0.45) / 0.5)) end
	if n.Z < -0.35 then much += 0.2 * -n.Z * (1 - Smooth((up - 0.2) / 0.5)) end
	much -= top * 0.3

	local grown = much * (0.35 + dirt * 0.95) + (dirt - 0.62) * 0.95 + big * 0.34 + mid * 0.2
	local film = Smooth(grown / 1.55)

	local speck = noise(p.X * 5.3, p.Y * 5.3, p.Z * 4.1 + 11) + 0.5 * noise(p.X * 7.9 + 5, p.Y * 7.9, p.Z * 6.3)
	local drops = Smooth((speck - 0.5 + film * 0.5) / 0.5) * Smooth(grown * 3)

	local runs = noise(p.Z * 3.1, p.Y * 0.22, p.X * 0.3 + 23) * side * 0.1
	local alpha = film * (0.78 + mid * 0.3 + runs) * (1 - top * 0.3) + drops * 0.17 * (1 - film * 0.5)
	alpha = clamp(alpha, 0, 0.78 - 0.1 * salt) * Smooth(dirt * 7)
	local wet = clamp(film * 1.1 - up * 1.1 + drops * 0.35 + mid * 0.25, 0, 1)
	local brown, grey = DUST:Lerp(MUD, wet), SALT:Lerp(SLUSH, clamp(wet * 0.9 + big * 0.5, 0, 1))
	local share = clamp(salt * 1.15 + (big + mid) * 0.25 * salt * (1 - salt) * 4, 0, 1)
	return brown:Lerp(grey, share), alpha
end


function FinishRules.Film(p: Vector3, edge: number, dirt: number, salt: number): (Vector3, number)
	if not (dirt > 0) then return DUST, 0 end
	local rough = noise(p.X * 0.9, p.Y * 1.1, p.Z * 0.8) * 0.3 + noise(p.X * 4.3, p.Y * 4.3, p.Z * 4.3) * 0.18
	local alpha = clamp((1 - Smooth(edge / (0.35 + 0.4 * dirt))) * 0.42 + rough * 0.25, 0, 0.36) * Smooth((dirt - 0.15) * 1.6)
	return DUST:Lerp(SALT, salt), alpha
end

local PRIMER, METAL, GROOVE, HAIR = Vector3.new(102, 104, 108), Vector3.new(150, 154, 160), Vector3.new(32, 32, 35), Vector3.new(168, 170, 174)



function FinishRules.Scratch(s: Scrape, p: Vector3, n: Vector3, fine: number): (Vector3, number)
	local from = p - s.At
	local across = s.Along:Cross(s.Way)
	local u, v = from:Dot(s.Along), from:Dot(across)
	local far, off = abs(u) / s.Long, abs(v) / s.Tall
	if far > 1.3 or off > 1.4 or abs(from:Dot(s.Way)) > 1.1 + s.Long * 0.22 then return PRIMER, 0 end
	local facing = Smooth((-n:Dot(s.Way) - 0.12) / 0.4)
	if facing <= 0 then return PRIMER, 0 end
	local seed = s.At.X * 3.3 + s.At.Z * 5.7 + s.At.Y * 9.1

	v += noise(u * 0.3, seed) * 0.12
	local ragged = noise(u * 0.7, v * 1.1, seed + 3) * 0.55
	local starts = noise(v * 3.7, seed + 7) * 0.7
	local env = (1 - Smooth((far - 0.25 + starts * 0.6) / 0.95 + ragged * 0.3)) * (1 - Smooth((off - 0.15) / 1.05 + ragged)) * facing
	if env <= 0.01 then return PRIMER, 0 end
	local broad = noise(v * 1.9, u * 0.16, seed + 11)
	local line = noise(v * 5.1, u * 0.22, seed + 17)
	local thin = noise(v * math.min(fine * 0.3, 9), u * 0.35, seed + 29)
	local hair = noise(v * math.min(fine * 0.45, 15), u * 0.2, seed + 41)
	local chips = if s.Heavy > 0.45 then (noise(u * 1.3, v * 2.6, seed + 53) + 0.8 * noise(u * 4.6, v * 5.9, seed + 59) + 0.4 * noise(u * 11, v * 12, seed + 61)) * (s.Heavy - 0.45) * 0.9 else 0

	local worn = env * (0.3 + s.Heavy * 0.85) + broad * (0.25 + 0.45 * s.Heavy) + line * 0.5 + thin * (0.75 - 0.35 * s.Heavy) + chips - 0.56
	local primer, metal = Smooth(worn / 0.12), Smooth((worn - 0.24) / 0.24)
	local groove = Smooth((hair + thin * 0.5 + line * 0.3 - 0.44 + env * s.Heavy * 0.12) / 0.1) * Smooth(env * 2.2) * clamp(0.35 + s.Heavy, 0, 1)
	local hairs = Smooth((hair + thin * 0.4 + broad * 0.3 - 0.36 + env * 0.22) / 0.12) * Smooth(env * 4) * 0.6
	local colour = HAIR
	local alpha = hairs
	if primer > 0 then
		colour = colour:Lerp(PRIMER * (1 + thin * 0.25), primer)
		alpha += (0.94 - alpha) * primer
	end
	if metal > 0 then
		colour = colour:Lerp(METAL * (1 + thin * 0.35 + hair * 0.25), metal)
		alpha += (1 - alpha) * metal
	end
	if groove > 0 then
		colour = colour:Lerp(GROOVE, groove * 0.85)
		alpha += (0.85 - alpha) * groove * (if alpha < 0.85 then 1 else 0)
	end
	return colour, alpha
end

return FinishRules
