--!native
--!strict


local SIZE = 96
local LIGHT = Vector3.new(-0.45, -0.62, 0.64).Unit

local GamePaint = {}
local noise, sqrt, clamp = math.noise, math.sqrt, math.clamp

local function Smooth(from: number, to: number, x: number): number
	local t = clamp((x - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

local function Any(i: number, seed: number): number return (math.sin(i * 127.1 + seed * 311.7) * 43758.5453) % 1 end

type Dot = (number, number) -> (number, number, number, number, number)



local function Grime(seed: number, wide: number, film: number, clump: number, down: number, thick: number, dark: Vector3, light: Vector3, dust: Vector3?): Dot
	local specks = {}
	for i = 1, 60 do
		local turn, far = Any(i, seed) * math.pi * 2, 0.35 + Any(i, seed + 1) ^ 0.7 * 0.6
		table.insert(specks, { math.cos(turn) * far, math.sin(turn) * far * down, 0.01 + Any(i, seed + 2) ^ 4 * 0.05 })
	end
	return function(x, y)
		local across = x + noise(x * 2, y * 2, seed + 20) * 0.35
		local along = (y + noise(x * 2, y * 2, seed + 30) * 0.35) / down
		local near = 1 - sqrt(across * across + along * along) / wide
		local grain = noise(x * 17, y * 17, seed) * 0.6 + noise(x * 33, y * 33, seed + 5) * 0.5
		local patchy = noise(x * 3.2, y * 3.2, seed + 9) + noise(x * 7, y * 7, seed + 11) * 0.6
		local thin = Smooth(-0.05, 0.6, near + patchy * 0.3 + grain * 0.18) * film * math.max(0, math.min(1, near * 4 + 0.8))
		local heap = Smooth(clump, clump + 0.28, near * 0.75 + patchy * 0.75 + grain * 0.16)
		local solid: number, high: number = math.max(thin, heap * 0.96), heap * thick
		for _, speck in specks do
			local left = 1 - ((x - speck[1]) ^ 2 + (y - speck[2]) ^ 2) / speck[3] ^ 2
			if left > 0 then solid, high = math.max(solid, Smooth(0, 0.5, left) * 0.92), math.max(high, sqrt(left) * speck[3] * 0.6) end
		end
		solid *= Smooth(1, 0.86, math.max(math.abs(x), math.abs(y)))
		local mix = clamp(0.45 + patchy * 0.4 + grain * 0.55 - heap * 0.25, 0, 1)
		local colour = dark:Lerp(light, mix)
		if dust then
			local blown = Smooth(-0.05, 0.55, 1 - sqrt(across * across + along * along) / 0.95 + patchy * 0.35 + grain * 0.2) * 0.8 * Smooth(1, 0.8, math.max(math.abs(x), math.abs(y)))
			local pale: Vector3 = dust * (0.9 + grain * 0.5)
			colour = pale:Lerp(colour, math.clamp(solid / math.max(blown, 0.01) - 0.2, 0, 1))
			solid = math.max(solid, blown)
		end
		return (high :: number) + grain * thick * 0.12, solid, colour.X, colour.Y, colour.Z
	end
end

local function Foam(seed: number): Dot
	local bubbles = {}
	for i = 1, 46 do
		local turn, far = Any(i, seed) * math.pi * 2, sqrt(Any(i, seed + 1)) * 0.85
		table.insert(bubbles, { math.cos(turn) * far, math.sin(turn) * far * 0.88, 0.035 + Any(i, seed + 2) ^ 2.5 * 0.1 })
	end
	return function(x, y)
		local near = 1 - sqrt(x * x + y * y * 1.25) / 0.78 + noise(x * 2.1, y * 2.1, seed + 3) * 0.4 + noise(x * 5, y * 5, seed + 4) * 0.16
		local soft = noise(x * 2.6, y * 2.6, seed) * 0.6 + noise(x * 6, y * 6, seed) * 0.24
		local solid = Smooth(-0.02, 0.42, near + soft * 0.22) * 0.96
		local high = sqrt(math.max(near, 0)) * 0.13 + soft * 0.06
		local dark = 0
		for _, bubble in bubbles do
			local out = sqrt((x - bubble[1]) ^ 2 + (y - bubble[2]) ^ 2) / bubble[3]
			if out >= 1 or near < -0.12 then continue end
			solid = math.max(solid, 0.3 + 0.55 * out ^ 3)
			high += sqrt(1 - out * out) * bubble[3] * 0.3
			dark = math.max(dark, (1 - out ^ 3) * 0.1)
		end
		return high, solid, 0.965 - dark, 0.98 - dark * 0.8, 1 - dark * 0.45
	end
end

local function Water(seed: number): Dot
	return function(x, y)
		local strands = noise(x * 9, y * 1.1, seed) + noise(x * 21, y * 2.4, seed + 4) * 0.7
		local drops = Smooth(0.42, 0.6, noise(x * 26, y * 9, seed + 8))
		local solid = Smooth(1, 0.35, math.abs(x) + noise(y * 4, seed, 1) * 0.25) * Smooth(1, 0.7, math.abs(y))
		return 0, clamp((0.34 + strands * 0.8 + drops * 0.6) * solid, 0, 0.95), 0.84 + strands * 0.16, 0.92 + strands * 0.08, 1
	end
end


local function Spark(seed: number): Dot
	local arcs = { { 0, 0.86, 6 }, { 2.2 + Any(1, seed) * 1.6, 0.5, 4 } }
	local drops = {}
	for i = 1, 7 do
		local from = 0.3 + Any(i, seed + 2) * 0.35
		drops[i] = { Any(i, seed + 3) * math.pi * 2, from, from + 0.1 + Any(i, seed + 4) * 0.22 }
	end
	return function(x, y)
		local far = sqrt(x * x + y * y)
		local thread, heat = 0, 0
		for which, arc in arcs do
			local along, off = (x * math.cos(arc[1]) + y * math.sin(arc[1])) / arc[2], y * math.cos(arc[1]) - x * math.sin(arc[1])
			if along < 0 or along > 1 then continue end
			local swell = math.sin(along * math.pi) ^ 0.7
			for i = 1, arc[3] do
				local bow = (Any(i, seed + which * 7) - 0.5) * 0.5 * arc[2]
				local line = (bow + noise(along * 6, i * 3.7, seed) * 0.13 + noise(along * 15, i * 5.1, seed) * 0.05) * swell
				local away = math.abs(off - line)
				thread = math.max(thread, Smooth(0.024, 0.004, away), Smooth(0.13, 0, away) * 0.3)
				if i == 1 then heat = math.max(heat, Smooth(0.02, 0.002, away)) end
			end
			local tip = sqrt((x - math.cos(arc[1]) * arc[2]) ^ 2 + (y - math.sin(arc[1]) * arc[2]) ^ 2)
			heat = math.max(heat, Smooth(0.09, 0.02, tip))
		end
		heat = math.max(heat, Smooth(0.17, 0.05, far))
		local copper = 0
		for _, drop in drops do
			local along, off = x * math.cos(drop[1]) + y * math.sin(drop[1]), math.abs(y * math.cos(drop[1]) - x * math.sin(drop[1]))
			if along > drop[2] and along < drop[3] then copper = math.max(copper, Smooth(0.022, 0.004, off)) end
		end
		local solid = clamp(math.max(thread, heat, copper, Smooth(0.5, 0, far) * 0.55), 0, 1)
		local cool = Vector3.new(0.2, 0.47, 1):Lerp(Vector3.new(0.92, 0.97, 1), heat)
		if copper > thread and copper > heat then cool = Vector3.new(1, 0.66, 0.28) end
		return 0, solid, cool.X, cool.Y, cool.Z
	end
end

local DIGITS = { "75557", "26227", "71747", "71717", "55711", "74717", "74757", "71122", "75757", "75717" }
local function Card(x: number, y: number): (number, number, number, number, number)
	local across, down = x * 52, y * 33
	local high, shade = 0, 0.62 + (x - y) * 0.16
	local curve = math.sin(across * 0.11 + math.sin(down * 0.09) * 2.2 + down * 0.05) * 7
	shade += Smooth(0.75, 1, math.cos((down + curve) * 1.9)) * 0.07
	shade += Smooth(1.2, 0, math.abs(across * 0.6 + down - 14)) * 0.05
	local column, row = (across + 43) / 5.1, (down - 4) / 9
	if row > 0 and row < 1 and column > 0 and column < 17.6 then
		local group = math.floor(column / 4.4)
		local digit, spot = math.floor(column - group * 4.4), (column - group * 4.4) % 1
		if digit < 4 and spot < 0.74 then
			local line, at = DIGITS[if group == 0 then 1 else math.floor(Any(group * 4 + digit, 3) * 10) + 1], math.floor(row * 5) + 1
			local bits = tonumber(line:sub(at, at)) :: number
			if bit32.btest(bits, bit32.lshift(1, 2 - math.floor(spot / 0.74 * 3))) then high, shade = 0.03, shade + 0.2 end
		end
	end
	for i = 1, 3 do
		local far = sqrt((across - 30) ^ 2 + (down + 17) ^ 2)
		if across > 30 and math.abs(down + 17) < (across - 30) * 0.9 and math.abs(far - i * 3.4) < 0.75 then shade += 0.3 end
	end
	if down > 18 and down < 21 and across > -43 and across < 4 and noise(across * 1.3, 2.5) > -0.12 then shade += 0.22 end
	local corner = Vector2.new(math.max(math.abs(across) - 47, 0), math.max(math.abs(down) - 28, 0)).Magnitude
	return high, Smooth(5, 4.4, corner), shade, shade, shade
end

local function Note(x: number, y: number): (number, number, number, number, number)
	local ink = 0
	local edge, inside = math.max(math.abs(x) * 1.02, math.abs(y) * 1.04), math.max(math.abs(x) + 0.07, math.abs(y) + 0.16)
	if inside < 1 then
		ink = Smooth(0.2, 0.9, math.sin(x * 46 + math.sin(y * 7) * 2.5) * math.sin(y * 30 + math.sin(x * 9) * 3)) * 0.4
		if inside > 0.965 or inside > 0.9 and inside < 0.915 then ink = 0.7 end
	end
	local round = sqrt((x * 2.4) ^ 2 + y * y)
	if round < 0.7 then
		ink = if round > 0.66 then 0.85 else 0.25 + Smooth(-0.2, 0.8, math.sin(round * 34 + math.sin(math.atan2(y, x * 2.4) * 14) * 1.6)) * 0.45
		if round < 0.2 then ink = 0.7 end
	end
	for _, side in { -1, 1 } do
		local block = math.max(math.abs(x - side * 0.68) * 1.7, math.abs(y - side * 0.42))
		if block < 0.24 then ink = if block > 0.19 then 0.8 elseif math.abs(x - side * 0.68) < 0.025 then 0.8 else 0.08 end
	end
	local paper = 0.9 + noise(x * 30, y * 14, 4) * 0.05
	return 0, Smooth(1.06, 1.02, edge), (0.76 - ink * 0.6) * paper, (0.79 - ink * 0.52) * paper, (0.69 - ink * 0.55) * paper
end

local function Paper(rib: number, torn: number, crease: number, r: number, g: number, b: number): Dot
	return function(x, y)
		local fibre = noise(x * 34, y * 9, 1) * 0.05 + noise(x * 60, y * 60, 3) * 0.05 + noise(x * 5, y * 5, 7) * 0.05
		local high = (noise(x * 1.7, y * 2.3, 4) + noise(x * 4.1, y * 3.3, 9) * 0.45) * crease + math.sin(y * 150) * rib
		local tone = 1 + fibre
		local edge = 1 - math.abs((x * 17) % 1 - 0.5) * 2
		return high, if torn > 0 then Smooth(0, 0.012, 1 - math.abs(y) - edge * torn) else 1, r * tone, g * tone, b * tone
	end
end

local function Leaf(seed: number, dead: number): Dot
	return function(x, y)
		y += (x * x - 0.3) * 0.12 * (1 + dead * 1.4) + noise(x * 1.6, seed) * 0.1 * dead
		local along = (x + 0.9) / 1.8
		local stalk = x < -0.66 and math.abs(y) < 0.045
		if along <= 0 or along >= 1 then return 0, if stalk then 1 else 0, 0.35, 0.42, 0.2 end
		local tooth = math.abs((along * 11 + 0.4 * math.abs(y)) % 1 - 0.35)
		local wide = math.sin(math.pi * along ^ 0.82) ^ 0.85 * (0.8 - tooth * 0.13) * (1 - dead * 0.2) + noise(x * 5, if y > 0 then 1 else 2, seed) * 0.1 * dead
		local off = math.abs(y)
		local inside = wide - off
		if inside <= 0 then return 0, if stalk then 1 else 0, 0.35, 0.42, 0.2 end
		local rib = Smooth(0.05, 0.012, off)
		local vein = math.abs(((along * 1.6 - off * 0.42) * 6.5) % 1 - 0.5)
		local side = Smooth(0.09, 0.02, vein) * Smooth(0, 0.12, inside)
		local net = noise(x * 16, y * 16, seed) * 0.6 + noise(x * 34, y * 34, seed) * 0.4
		local high = 0.05 * math.sqrt(math.min(inside * 2, 1)) + (0.5 - vein) * -0.03 - rib * 0.03 - side * 0.008 + net * 0.008 + noise(x * 3, y * 4, seed + 3) * 0.05 * dead
		local pale = clamp(rib * 0.8 + side * 0.4, 0, 1)
		local r, g, b = 0.19 + net * 0.05 + pale * 0.3, 0.4 + net * 0.09 + pale * 0.26, 0.13 + net * 0.03 + pale * 0.17
		local solid = Smooth(0, 0.03, inside)
		if dead > 0 then
			local dry = Smooth(-0.35, 0.35, noise(x * 2.4, y * 2.8, seed + 6) + (0.25 - inside) * 0.9)
			r, g, b = 0.7 - dry * 0.28 + net * 0.08 + pale * 0.08, 0.56 - dry * 0.3 + net * 0.07 + pale * 0.08, 0.2 - dry * 0.08 + net * 0.03 + pale * 0.06
			local spot = Smooth(0.34, 0.46, noise(x * 5.5, y * 5.5, seed + 12))
			r, g, b = r + (0.17 - r) * spot, g + (0.09 - g) * spot, b + (0.04 - b) * spot
			if noise(x * 4.3, y * 4.3, seed + 21) > 0.5 then solid = 0 end
		end
		return high, solid, r, g, b
	end
end

local function Scorch(x: number, y: number): (number, number, number, number, number)
	local wide = if y < 0.1 then math.max(0.92 * (1 - ((0.1 - y) / 1.06) ^ 1.9), 0) else 0.92 - (y - 0.1) ^ 2 * 0.08
	local inside = math.min(wide - math.abs(x), 0.96 - y) + noise(x * 4, y * 4, 3) * 0.05
	if inside <= 0 then return 0, Smooth(-0.12, 0, inside) * 0.25, 0.42, 0.26, 0.1 end
	local rim = Smooth(0.3, 0, inside)
	local solid = 0.5 + rim * 0.35 + noise(x * 5, y * 5, 9) * 0.25
	for i = 1, 9 do
		local far, side = (i - 1) // 2 * 0.28, if i % 2 == 0 then 1 else -1
		if (x - side * (0.16 + far * 0.42)) ^ 2 + ((y + 0.42 - far) * 1.7) ^ 2 < 0.006 then solid *= 0.45 end
	end
	return 0, clamp(solid, 0, 0.95), 0.3 - rim * 0.12, 0.17 - rim * 0.08, 0.07 - rim * 0.03
end
local function Sponge(x: number, y: number): (number, number, number, number, number)
	local high, tall = math.abs(x), math.abs(y) / 0.7
	local edge = 1 - math.max(high, tall) - math.max(0, high + tall - 1.72) * 0.8 + noise(x * 6, y * 6, 3) * 0.025
	if edge <= 0 then return 0, 0, 0.6, 0.5, 0.2 end
	if y > 0.4 then
		local grain = noise(x * 30, y * 30, 1) * 0.5 + noise(x * 16, y * 16, 4) * 0.5
		return sqrt(math.min(edge * 2.2, 1)) * 0.2 + grain * 0.01, Smooth(0, 0.05, edge), 0.13 + grain * 0.06, 0.27 + grain * 0.09, 0.18 + grain * 0.05
	end
	local hole = Smooth(0.12, 0.42, noise(x * 13, y * 13, 8) + noise(x * 27, y * 27, 2) * 0.8)
	return sqrt(math.min(edge * 2.2, 1)) * 0.2 - hole * 0.018 + noise(x * 24, y * 24, 5) * 0.004, Smooth(0, 0.05, edge), 0.82 - hole * 0.2, 0.68 - hole * 0.2, 0.34 - hole * 0.12
end

local DUST = Vector3.new(0.5, 0.45, 0.38)



local function Bend(x: number, y: number): (number, number, number, number, number)
	local side = Smooth(0.35, 1, math.abs(x)) * (if x > 0 then 0.62 else 0.42)
	return 0, clamp(side + Smooth(0.72, 1, y) * 0.35 + Smooth(0.86, 1, -y) * 0.2, 0, 0.75), 0, 0, 0
end
local function Gloss(x: number, y: number): (number, number, number, number, number)
	local bow = x + (1 - y * y) * 0.12
	local window = Smooth(-0.56, -0.5, bow) * Smooth(-0.18, -0.26, bow) * Smooth(-0.82, -0.74, y) * Smooth(0.5, -0.1, y)
	local low = Smooth(-0.56, -0.5, bow) * Smooth(-0.3, -0.36, bow) * Smooth(0.5, 0.56, y) * Smooth(0.76, 0.7, y)
	local far = Smooth(0.6, 0.72, x) * Smooth(0.86, 0.76, x) * Smooth(0.85, 0.2, math.abs(y))
	return 0, clamp(window * 0.62 + low * 0.34 + far * 0.2, 0, 1), 1, 1, 1
end

local function Wet(x: number, y: number): (number, number, number, number, number)
	local far, turn = sqrt(x * x + y * y), math.atan2(y, x)
	if far >= 1 then return 0, 0, 0, 0, 0 end
	local light = Smooth(0.6, 0.68, far) * Smooth(0.86, 0.78, far) * Smooth(0.62, 0.4, math.abs((turn + 2.3 + math.pi) % (2 * math.pi) - math.pi))
	if light > 0.02 then return 0, light * 0.75, 1, 1, 1 end
	return 0, Smooth(0.7, 1, far) * 0.4, 0, 0, 0
end

local function Blot(seed: number): Dot
	return function(x, y)
		local best = 0
		for i = 1, 6 do
			local turn, far = Any(i, seed) * math.pi * 2, if i == 1 then 0 else 0.3 + Any(i, seed + 1) * 0.3
			local wide = if i == 1 then 0.5 else 0.14 + Any(i, seed + 2) * 0.2
			best += math.exp(-((x - math.cos(turn) * far) ^ 2 + (y - math.sin(turn) * far) ^ 2) / (wide * wide) * 1.6)
		end
		local thick = best + noise(x * 3, y * 3, seed) * 0.25
		return Smooth(0.45, 1.1, thick) * 0.13, Smooth(0.44, 0.54, thick), 0.92, 0.92, 0.92
	end
end

local function Gem(x: number, y: number): (number, number, number, number, number)
	local turn = math.atan2(y, x)
	local side = (turn / (math.pi / 4) + 0.5) // 1
	local off = turn - side * math.pi / 4
	local far = sqrt(x * x + y * y) * math.cos(off)
	if far > 0.96 then return 0, 0, 0, 0, 0 end
	local faced = math.cos(side * math.pi / 4 + 2.4)
	local bright = if far < 0.44 then 0.86 + (if x + y < -0.12 then 0.14 else 0) - (if x - y > 0.3 then 0.12 else 0)
		elseif math.abs(off) / (math.pi / 8) < 1 - (far - 0.44) / 0.52 then 0.76 + faced * 0.24 else 0.62 + math.cos(turn // (math.pi / 4) * math.pi / 4 + 2.8) * 0.26
	return 0, Smooth(0.96, 0.9, far), bright, bright, bright
end




local function Disc(x: number, y: number): (number, number, number, number, number)
	local far, turn = sqrt(x * x + y * y), math.atan2(y, x)
	if far > 1 then return 0, 0, 0, 0, 0 end
	local bright = 0.6 + 0.4 * math.max(math.cos(2 * (turn + 2.2)), 0) ^ 3 + noise(far * 55, 3.1, 1) * 0.07
	bright += (0.62 + 0.38 * math.cos(turn + 2.2) - bright) * Smooth(0.94, 0.965, far)
	return 0, Smooth(1, 0.985, far), bright, bright, bright
end

local function Knurl(x: number, y: number): (number, number, number, number, number)
	local far, turn = sqrt(x * x + y * y), math.atan2(y, x)
	local cut = math.cos(turn * 44)
	local bright = 0.52 + cut * 0.34 + (0.9 - far) * 0.5
	return 0, Smooth(0.975 + cut * 0.02, 0.955 + cut * 0.02, far), bright, bright, bright
end
local function Stud(x: number, y: number): (number, number, number, number, number)
	local far = x * x + y * y
	return sqrt(math.max(1 - far, 0)) * 0.28, Smooth(1, 0.93, sqrt(far)), 0.86, 0.86, 0.86
end

local function Key(x: number, y: number): (number, number, number, number, number)
	local ax, ay = math.max(math.abs(x) - 0.76, 0), math.max(math.abs(y) - 0.76, 0)
	local inside = 0.23 - sqrt(ax * ax + ay * ay)
	if ax == 0 or ay == 0 then inside = math.min(0.99 - math.abs(x), 0.99 - math.abs(y)) end
	return Smooth(0, 0.16, inside) * 0.12 + (x * x + y * y) * 0.03, Smooth(0, 0.03, inside), 0.84, 0.84, 0.84
end

local function Bar(x: number, y: number): (number, number, number, number, number)
	local bright = 0.22 + 0.72 * math.max(math.cos((y + 0.3) * 1.75), 0) + Smooth(0.12, 0, math.abs(y + 0.42)) * 0.25 + noise(x * 1.5, y * 14, 2) * 0.05
	if math.abs(math.abs(x) - 0.88) < 0.02 then bright *= 0.55 end
	return 0, 1, bright, bright, bright
end

local function Steel(x: number, y: number): (number, number, number, number, number)
	local bright = 0.205 + noise(x * 2.2, y * 95, 4) * 0.035 + noise(x * 1.1, y * 0.8, 9) * 0.03 - y * 0.045
	local edge = math.min(218 - math.abs(x) * 218, 120 - math.abs(y) * 120)
	if edge < 2.5 then bright *= if x + y < 0 then 1.7 else 0.5 elseif edge < 3.5 then bright *= 0.45 end
	local rx, ry = 218 - math.abs(x) * 218 - 12, 120 - math.abs(y) * 120 - 12
	local rivet = sqrt(rx * rx + ry * ry)
	if rivet < 4.2 then bright = 0.34 - (rx * -math.sign(x) + ry * -math.sign(y)) * 0.045 elseif rivet < 5.4 then bright *= 0.5 end
	return 0, 1, bright, bright * 1.01, bright * 1.07
end

local function Board(x: number, y: number): (number, number, number, number, number)
	local u, v = x * 218 + 218, y * 120 + 120
	local row, along = v // 9, u // 34
	local off, part = v % 9 - 4.5, u % 34
	local r, g, b = 0.026, 0.094, 0.064
	local rough = 1 + noise(x * 30, y * 18, 5) * 0.12
	if Any(row * 13 + along, 3) > 0.45 then
		if math.abs(off) < 0.9 then r, g, b = 0.042, 0.15, 0.1 end
		local hole = sqrt(off * off + (part - 4) ^ 2)
		if Any(row * 13 + along - 1, 3) <= 0.45 and hole < 2.6 then
			if hole < 1 then r, g, b = 0.01, 0.02, 0.015 else r, g, b = 0.32, 0.27, 0.14 end
		end
	end
	return 0, 1, r * rough, g * rough, b * rough
end


local NOTE = { 165, 66 }
local INK = 560 / 330
local function Drawn(off: number, thick: number): number return clamp((thick - math.abs(off)) * INK + 0.5, 0, 1) end

local function Rosette(far: number, turn: number, round: number, deep: number, loops: number, count: number): number
	if math.abs(far - round) > deep + 1 then return 0 end
	local best = 0
	for i = 1, count do
		local at = loops * turn + i / count * math.pi * 2
		local steep = deep * loops * math.cos(at) / math.max(far, 1)
		best = math.max(best, Drawn((far - round - deep * math.sin(at)) / sqrt(1 + steep * steep), 0.42))
	end
	return best
end
local function Inked(draw: (number, number) -> number): Dot
	return function(x, y)
		local u, v = x * NOTE[1], y * NOTE[2]
		local mx, my = math.abs(u) - 150, math.abs(v) - 46
		if math.abs(mx) < 10 and math.abs(my) < 10 then
			local cross = if math.abs(mx) < 9 and math.abs(my) < 9 then math.max(Drawn(mx, 0.7), Drawn(my, 0.7)) else 0
			return 0, math.max(cross, Drawn(sqrt(mx * mx + my * my) - 5.5, 0.6)), 1, 1, 1
		end
		return 0, draw(u, v), 1, 1, 1
	end
end
local function Lace(u: number, v: number): number
	local au, av = math.abs(u), math.abs(v)
	if au > 133 or av > 57 then return 0 end
	local out = math.max(au - 132, av - 56)
	local lines = math.max(Drawn(out, 0.8), Drawn(out + 9, 0.5))
	if out > -9 then
		local along, off = if av - 56 > au - 132 then u else v, out + 4.5
		for i = 0, 2 do
			local at = along * 0.42 + i * 2.094
			lines = math.max(lines, Drawn((off - 3.4 * math.sin(at)) / sqrt(1 + (1.43 * math.cos(at)) ^ 2), 0.4))
		end
		return lines
	end
	local cu, cv = au - 111, av - 36
	local corner = sqrt(cu * cu + cv * cv)
	if corner < 12.5 then
		local turn = math.atan2(cv, cu)
		return math.max(Rosette(corner, turn, 9, 2.6, 9, 3), Rosette(corner, turn, 4, 2, 6, 2), Drawn(corner - 12, 0.5))
	end
	local wave = 4 * math.sin(u * 0.07)
	local one, two = (v + wave) % 4 - 2, (v - wave) % 4 - 2
	return math.max(lines, Drawn(one, 0.22) * 0.5, Drawn(two, 0.22) * 0.5)
end
local function Seals(u: number, v: number): number
	local side = math.abs(u) - 80
	local far = sqrt(side * side + v * v)
	if far < 24 then
		local turn = math.atan2(v, side)
		return math.max(Rosette(far, turn, 18.5, 3.6, 14, 4), Rosette(far, turn, 13.5, 1.6, 20, 2), Drawn(far - 23, 0.6))
	end
	local oval = sqrt((u / 1.35) ^ 2 + (v + 6) ^ 2)
	local turn = math.atan2(v + 6, u / 1.35)
	return math.max(Rosette(oval, turn, 35, 4, 22, 4), Drawn(oval - 40, 0.7), Drawn(oval - 30, 0.6))
end
local function Bridge(u: number, v: number): number
	local oval = sqrt((u / 1.35) ^ 2 + (v + 6) ^ 2)
	local best = 0
	if oval < 28.5 then
		local au, deck = math.abs(u), 3
		local cable = if au < 20 then deck - 3 - (au / 20) ^ 2 * 17 else deck - 20 + (au - 20) * 0.95
		local slope = if au < 20 then 0.085 * au else 0.95
		if au > 17.5 and au < 22.5 and v > deck - 22 and v < deck + 9 then
			local hole = math.abs(au - 20) < 1.1 and ((v > deck - 17 and v < deck - 9) or (v > deck - 6 and v < deck - 1.5))
			best = if hole then 0 else 0.95
		elseif v > deck - 0.2 and v < deck + 2 then best = if v > deck + 0.7 and v < deck + 1.2 then 0.3 else 0.95
		elseif v < deck then
			best = Drawn((v - cable) / sqrt(1 + slope * slope), 0.55)
			if v > cable then best = math.max(best, Drawn((au + 1.5) % 3 - 1.5, 0.2) * 0.8)
			elseif v < cable - 1.5 then best = math.max(best, Drawn((v + 0.8 * math.sin(u * 0.12)) % 2.4 - 1.2, 0.14 + 0.12 * Smooth(-6, -30, v)) * 0.7) end
		elseif v > deck + 9 then best = Drawn((v + 0.7 * math.sin(u * 0.45 + v)) % 2 - 1, 0.3 + 0.25 * noise(u * 0.09, v * 0.3, 2))
		else best = Drawn((u + v) % 2.2 - 1.1, 0.12) * 0.5 end
	end
	for _, line in { { 80, 8 }, { 80, -8 } } do
		if math.abs(math.abs(u) - line[1]) < 13 then best = math.max(best, Drawn(v - line[2] * 1.45, 0.5)) end
	end
	return best
end

local KINDS: { [string]: { Dot: Dot, Shine: number, Flat: boolean?, Low: number?, Wide: number?, Tall: number? } } = {
	Shade = { Dot = function(x, y) return 0, Smooth(0, 1, 1 - sqrt(x * x + y * y)), 0, 0, 0 end, Shine = 0, Flat = true },
	Mist = { Dot = function(x, y) return 0, Smooth(0, 1, 1 - sqrt(x * x + y * y)) * (0.75 + noise(x * 4, y * 4, 6) * 0.5), 0.9, 0.95, 1 end, Shine = 0, Flat = true },
	Mud1 = { Dot = Grime(1.3, 0.86, 0.72, 0.36, 0.8, 0.05, Vector3.new(0.2, 0.15, 0.1), Vector3.new(0.6, 0.49, 0.36)), Shine = 0.03 },
	Mud2 = { Dot = Grime(4.7, 0.88, 0.7, 0.36, 0.85, 0.05, Vector3.new(0.19, 0.145, 0.1), Vector3.new(0.57, 0.47, 0.35)), Shine = 0.03 },
	Tar1 = { Dot = Grime(8.2, 0.62, 0.35, 0.22, 0.75, 0.09, Vector3.new(0.025, 0.024, 0.024), Vector3.new(0.1, 0.095, 0.09), DUST), Shine = 0.6 },
	Tar2 = { Dot = Grime(3.9, 0.66, 0.35, 0.2, 0.8, 0.09, Vector3.new(0.025, 0.024, 0.024), Vector3.new(0.1, 0.095, 0.09), DUST), Shine = 0.6 },
	Foam1 = { Dot = Foam(0.4), Shine = 0.12, Low = 0.6 },
	Foam2 = { Dot = Foam(2.9), Shine = 0.12, Low = 0.6 },
	Foam3 = { Dot = Foam(5.6), Shine = 0.12, Low = 0.6 },
	Water1 = { Dot = Water(1.7), Shine = 0, Flat = true },
	Water2 = { Dot = Water(6.3), Shine = 0, Flat = true },
	Water3 = { Dot = Water(11.9), Shine = 0, Flat = true },
	Glow = { Dot = function(x, y) return 0, Smooth(0, 1, 1 - sqrt(x * x + y * y)) ^ 1.6, 1, 1, 1 end, Shine = 0, Flat = true },
	Spark1 = { Dot = Spark(2.2), Shine = 0, Flat = true },
	Spark2 = { Dot = Spark(5.9), Shine = 0, Flat = true },
	Spark3 = { Dot = Spark(9.4), Shine = 0, Flat = true },
	Kraft = { Dot = Paper(0.0016, 0, 0.012, 0.64, 0.48, 0.31), Shine = 0, Low = 0.5 },
	Receipt = { Dot = Paper(0, 0.02, 0.035, 0.9, 0.89, 0.85), Shine = 0, Low = 0.55, Wide = 130, Tall = 228 },
	Leaf1 = { Dot = Leaf(1.4, 0), Shine = 0.1, Low = 0.3, Wide = 144, Tall = 88 },
	Leaf2 = { Dot = Leaf(5.2, 0), Shine = 0.1, Low = 0.3, Wide = 144, Tall = 88 },
	Leaf3 = { Dot = Leaf(3.3, 1), Shine = 0.02, Low = 0.3, Wide = 144, Tall = 88 },
	Leaf4 = { Dot = Leaf(7.8, 1), Shine = 0.02, Low = 0.3, Wide = 144, Tall = 88 },
	Card = { Dot = Card, Shine = 0.25, Low = 0.45, Wide = 208, Tall = 132 },
	Note = { Dot = Note, Shine = 0, Flat = true, Wide = 160, Tall = 72 },
	Scorch = { Dot = Scorch, Shine = 0, Flat = true, Wide = 72, Tall = 128 },
	Bend = { Dot = Bend, Shine = 0, Flat = true, Wide = 72, Tall = 112 },
	Gloss = { Dot = Gloss, Shine = 0, Flat = true, Wide = 116, Tall = 184 },
	Wet = { Dot = Wet, Shine = 0, Flat = true, Wide = 160, Tall = 160 },
	Blot1 = { Dot = Blot(2.3), Shine = 0.5, Low = 0.6 },
	Blot2 = { Dot = Blot(6.8), Shine = 0.5, Low = 0.6 },
	Blot3 = { Dot = Blot(4.1), Shine = 0.5, Low = 0.6 },
	Gem = { Dot = Gem, Shine = 0, Flat = true, Wide = 96, Tall = 96 },
	Ink1 = { Dot = Inked(Lace), Shine = 0, Flat = true, Wide = 560, Tall = 224 },
	Ink2 = { Dot = Inked(Seals), Shine = 0, Flat = true, Wide = 560, Tall = 224 },
	Ink3 = { Dot = Inked(Bridge), Shine = 0, Flat = true, Wide = 560, Tall = 224 },
	Disc = { Dot = Disc, Shine = 0, Flat = true, Wide = 224, Tall = 224 },
	Knurl = { Dot = Knurl, Shine = 0, Flat = true, Wide = 224, Tall = 224 },
	Stud = { Dot = Stud, Shine = 0.4, Low = 0.35, Wide = 48, Tall = 48 },
	Key = { Dot = Key, Shine = 0.1, Low = 0.45, Wide = 128, Tall = 128 },
	Bar = { Dot = Bar, Shine = 0, Flat = true, Wide = 156, Tall = 60 },
	Steel = { Dot = Steel, Shine = 0, Flat = true, Wide = 654, Tall = 360 },
	Board = { Dot = Board, Shine = 0, Flat = true, Wide = 654, Tall = 360 },
	Sponge = { Dot = Sponge, Shine = 0.03, Low = 0.45 },
}

local made: { [string]: any } = {}

local function Paint(kind: string): any
	local look = KINDS[kind]
	local wide, tall = look.Wide or SIZE, look.Tall or SIZE
	local heights, spots = table.create(wide * tall, 0), buffer.create(wide * tall * 4)
	local colours = table.create(wide * tall * 4, 0)
	for y = 0, tall - 1 do
		for x = 0, wide - 1 do
			local high, solid, r, g, b = look.Dot((x + 0.5) / wide * 2 - 1, (y + 0.5) / tall * 2 - 1)
			local at = y * wide + x
			heights[at + 1] = high
			colours[at * 4 + 1], colours[at * 4 + 2], colours[at * 4 + 3], colours[at * 4 + 4] = r, g, b, solid
		end
	end
	local low = look.Low or 0.28
	for y = 0, tall - 1 do
		for x = 0, wide - 1 do
			local at = y * wide + x
			local bright, glint = 1, 0
			if not look.Flat then
				local across = heights[y * wide + math.min(x + 1, wide - 1) + 1] - heights[y * wide + math.max(x - 1, 0) + 1]
				local down = heights[math.min(y + 1, tall - 1) * wide + x + 1] - heights[math.max(y - 1, 0) * wide + x + 1]
				local face = Vector3.new(-across * wide / 4, -down * wide / 4, 1).Unit
				local lit = math.max(face:Dot(LIGHT), 0)
				bright = low + (1.25 - low) * lit
				glint = math.max(face:Dot((LIGHT + Vector3.zAxis).Unit), 0) ^ 40 * look.Shine
			end
			for part = 1, 3 do buffer.writeu8(spots, at * 4 + part - 1, clamp((colours[at * 4 + part] * bright + glint) * 255, 0, 255)) end
			buffer.writeu8(spots, at * 4 + 3, clamp(colours[at * 4 + 4] * 255, 0, 255))
		end
	end
	local image = (game:GetService("AssetService") :: any):CreateEditableImage({ Size = Vector2.new(wide, tall) })
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(wide, tall), spots)
	return image
end


function GamePaint.Content(kind: string): any
	if made[kind] == nil then
		local ok, image = pcall(Paint, kind)
		made[kind] = if ok then image else false
	end
	return if made[kind] then (Content :: any).fromObject(made[kind]) else nil
end


function GamePaint.Stick(ui: any, part: BasePart, kind: string, face: Enum.NormalId, props: { [string]: any }?): any
	local content = GamePaint.Content(kind)
	local decal = ui.Make("Decal", { Face = face, Transparency = if content then 0 else 1 })
	for name, value in props or {} do decal[name] = value end
	pcall(function() decal.TextureContent = content end)
	decal.Parent = part
	return decal
end


function GamePaint.Put(ui: any, parent: Instance, kind: string, x: number, y: number, wide: number, tall: number, plain: Color3, props: { [string]: any }?): any
	local label = ui.Make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(wide, tall), BackgroundTransparency = 1, BackgroundColor3 = plain, BorderSizePixel = 0 })
	for name, value in props or {} do label[name] = value end
	local content = GamePaint.Content(kind)
	if content then label.ImageContent = content
	else
		label.BackgroundTransparency = label.ImageTransparency
		ui.Round(label)
		label:GetPropertyChangedSignal("ImageTransparency"):Connect(function() label.BackgroundTransparency = label.ImageTransparency end)
		label:GetPropertyChangedSignal("ImageColor3"):Connect(function() label.BackgroundColor3 = label.ImageColor3 end)
	end
	label.Parent = parent
	return label
end

return GamePaint
