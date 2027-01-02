--!strict



local Sew = {
	Title = "Sew along the line", Limit = 75, Least = 10,
	Table = { 436, 240 },
	Pace = { 50, 68 },
	Rest = 0.6,
	Each = 3,
	Stitch = 10,
	Spot = 6, Miss = 17,
	Full = 0.95,
	Slack = 1.3,
	Styles = { "Runner", "High", "Slip" },
	Looks = 6,
	Grades = { Good = 0.5, Perfect = 0.94 },
}


local FRONT = { { -40, 46 }, { -10, 24 }, { 32, 14 }, { 78, 14 }, { 116, 22 }, { 146, 40 } }
local SEAMS: { [string]: { { { number } } } } = {
	Runner = {
		FRONT,
		{ { -122, -38 }, { -106, -8 }, { -112, 18 }, { -86, 38 }, { -34, 38 }, { 14, 14 }, { 34, -6 } },
		{ { -88, -24 }, { -56, -30 }, { -26, -28 }, { 6, -6 }, { 44, 14 }, { 82, 14 }, { 112, 20 } },
	},
	High = {
		FRONT,
		{ { -120, -88 }, { -108, -52 }, { -112, -10 }, { -88, 26 }, { -40, 38 }, { 8, 26 }, { 36, 6 } },
		{ { -120, -72 }, { -84, -78 }, { -58, -64 }, { -40, -30 }, { -6, -2 }, { 40, 12 }, { 76, 16 } },
	},
	Slip = {
		FRONT,
		{ { -132, -20 }, { -100, -12 }, { -104, 18 }, { -72, 38 }, { -20, 38 }, { 22, 20 }, { 48, 0 } },
		{ { -136, -8 }, { -96, -18 }, { -52, -20 }, { -12, -18 }, { 26, -4 }, { 66, 10 }, { 104, 18 } },
	},
}


function Sew.Curve(points: { { number } }, gap: number, closed: boolean?): { { number } }
	local line, count = {}, #points
	local function At(i: number): { number } return points[if closed then (i - 1) % count + 1 else math.clamp(i, 1, count)] end
	for i = 1, if closed then count else count - 1 do
		local a, b, c, d = At(i - 1), At(i), At(i + 1), At(i + 2)
		local parts = math.max(math.round(math.sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) / gap), 1)
		for part = 0, parts - 1 do
			local t, place = part / parts, {}
			for n = 1, 2 do
				place[n] = 0.5 * (2 * b[n] + (c[n] - a[n]) * t + (2 * a[n] - 5 * b[n] + 4 * c[n] - d[n]) * t * t + (3 * b[n] - a[n] - 3 * c[n] + d[n]) * t ^ 3)
			end
			table.insert(line, place)
		end
	end
	if not closed then table.insert(line, points[count]) end
	return line
end


local function Fancy(): { { number } }
	local shape, flip = ({ "Wave", "Peaks", "Bolt", "Arch" })[math.random(4)], if math.random(2) == 1 then 1 else -1
	local tall, line = math.random(13, 18), {}
	if shape == "Wave" then
		local waves = math.random(3, 4) / 2
		for i = 0, 14 do line[i + 1] = { -92 + 11 * i, 8 + tall * flip * math.sin(i / 14 * waves * 2 * math.pi) } end
	elseif shape == "Peaks" then
		local corners = math.random(4, 5)
		for i = 0, corners do line[i + 1] = { -92 + 154 * i / corners, 8 + tall * flip * (if i % 2 == 0 then 1 else -1) } end
	elseif shape == "Bolt" then
		line = { { -96, 8 - tall * flip }, { -20, 8 - tall * flip * 0.4 }, { -40, 8 + tall * flip * 0.6 }, { 62, 8 + tall * flip } }
	else
		for i = 0, 14 do
			local turn = i / 14 * math.pi
			line[i + 1] = { -14 - 78 * math.cos(turn), 8 + flip * (tall - 2.1 * tall * math.sin(turn)) }
		end
	end
	return line
end

local function Long(curve: { number }): number
	local sum = 0
	for i = 1, #curve - 3, 2 do sum += math.sqrt((curve[i + 2] - curve[i]) ^ 2 + (curve[i + 3] - curve[i + 1]) ^ 2) end
	return sum
end

function Sew.Most(curve: { number }): number return math.ceil(Long(curve) / Sew.Stitch * Sew.Slack) + 1 end


local function Other(count: number, last: number?): number
	if not last then return math.random(count) end
	local pick = math.random(count - 1)
	return if pick >= last then pick + 1 else pick
end




function Sew.Make(with: any): any
	local last = with and with.Last
	local style = Sew.Styles[Other(#Sew.Styles, last and table.find(Sew.Styles, last.Style))]
	local seams, fancy = {}, Fancy()
	for _, side in { 1, -1 } do
		local skip = math.random(3)
		local lines = { fancy }
		for i = 3, 1, -1 do if i ~= skip then table.insert(lines, 1, Sew.Curve(SEAMS[style][i], 12)) end end
		for _, line in lines do
			local back, curve = math.random(2) == 1, {}
			for n = 1, #line do
				local place = line[if back then #line + 1 - n else n]
				curve[n * 2 - 1], curve[n * 2] = math.round(place[1]) * side, math.round(place[2])
			end
			table.insert(seams, curve)
		end
	end
	return { Style = style, Look = Other(Sew.Looks, last and last.Look), Pace = math.random(Sew.Pace[1], Sew.Pace[2]), Seams = seams, Left = with and with.Left }
end


function Sew.Away(line: { number }, x: number, y: number): number
	local best = math.huge
	for i = 1, math.max(#line - 3, 1), 2 do
		local ax, ay = line[i], line[i + 1]
		local dx, dy = (line[i + 2] or ax) - ax, (line[i + 3] or ay) - ay
		local long = dx * dx + dy * dy
		local part = if long > 0 then math.clamp(((x - ax) * dx + (y - ay) * dy) / long, 0, 1) else 0
		best = math.min(best, math.sqrt((ax + dx * part - x) ^ 2 + (ay + dy * part - y) ^ 2))
	end
	return best
end

local function Along(line: { number }, other: { number }): number
	local sum = 0
	for i = 1, #line, 2 do sum += math.clamp((Sew.Miss - Sew.Away(other, line[i], line[i + 1])) / (Sew.Miss - Sew.Spot), 0, 1) end
	return sum / (#line / 2)
end


function Sew.Pack(x: number, y: number): number return (math.round(x) + 220) * 250 + math.round(y) + 120 end
function Sew.SeamScore(curve: { number }, stitches: any): number?
	if type(stitches) ~= "table" or #stitches > Sew.Most(curve) then return nil end
	local sewn: { number } = {}
	for i = 1, #stitches do
		local at = stitches[i]
		if type(at) ~= "number" or at % 1 ~= 0 then return nil end
		local x, y = at // 250 - 220, at % 250 - 120
		if not (math.abs(x) <= Sew.Table[1] / 2 and math.abs(y) <= Sew.Table[2] / 2) then return nil end

		local fromX, fromY = sewn[i * 2 - 3] or curve[1], sewn[i * 2 - 2] or curve[2]
		if (x - fromX) ^ 2 + (y - fromY) ^ 2 > (Sew.Stitch + 2) ^ 2 then return nil end
		sewn[i * 2 - 1], sewn[i * 2] = x, y
	end
	if #sewn == 0 then return 0 end

	return math.min(Along(curve, sewn) / Sew.Full, Along(sewn, curve) / Sew.Full, 1)
end

function Sew.Score(puzzle: any, answer: { any }): number?
	if #answer ~= #puzzle.Seams then return nil end
	local sum = 0
	local whole = true
	for i, curve in puzzle.Seams do
		local share = Sew.SeamScore(curve, answer[i])
		if not share then return nil end
		sum += share
		whole = whole and #answer[i] > 1
	end
	return if whole then sum / #puzzle.Seams else 0
end

function Sew.Took(puzzle: any, answer: any): number
	local stitches = 0
	for _, seam in answer do stitches += math.max(#seam - 2, 0) end
	return stitches * Sew.Stitch / puzzle.Pace + (#puzzle.Seams - 1) * Sew.Rest
end

Sew.Usual = 4

function Sew.Pairs(share: number): (number, number)
	if share >= Sew.Grades.Perfect then return 1, 1 / 8 end
	if share >= Sew.Grades.Good then return 1, 0 end
	return 0, if share > 0 then 0.75 else 0
end

return Sew
