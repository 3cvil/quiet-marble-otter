--!strict



local Ironing = {
	Title = "Iron out the creases", Limit = 40, Least = 2.5,
	Table = { 436, 240 },
	Reach = 19,
	Gap = 12,
	MostPoints = 200,
	Burn = 1.2,
	Again = 20,
	Flat = 0.8,
	Low = 0.25, High = 1,
	Slip = 0.12, Scorch = 0.25,
	Body = { 0, 10, 156, 196 },

	Sleeves = {
		Long = { X = -116, Y = -17, Wide = 50, Long = 150, Turn = 44.5, Spots = { -8, 34 } },
		Short = { X = -92, Y = -39, Wide = 58, Long = 84, Turn = 46, Spots = { 8 } },
	},
	Colours = 8,
	Patterns = { "Plain", "Stripes", "Check", "Dots" },
}
export type State = { Creases: { { Dots: { { number } }, Box: { number }, Flat: { boolean }, Left: number, Turns: number, Wait: number } }, Keep: { { number } }, Shirt: any, Done: number, All: number, Slips: number, Burns: number, X: number, Y: number, On: number? }


function Ironing.OnSleeve(sleeve: any, side: number, x: number, y: number): (number, number)
	local turn = math.rad(sleeve.Turn)
	return -side * (sleeve.X + x * math.cos(turn) - y * math.sin(turn)), sleeve.Y + x * math.sin(turn) + y * math.cos(turn)
end

function Ironing.OnCloth(shirt: any, x: number, y: number): boolean
	local body, sleeve = Ironing.Body, (Ironing.Sleeves :: any)[shirt.Sleeve]
	if math.abs(x - body[1]) <= body[3] / 2 and math.abs(y - body[2]) <= body[4] / 2 then return true end
	local turn, dx, dy = math.rad(sleeve.Turn), -math.abs(x) - sleeve.X, y - sleeve.Y
	return math.abs(dx * math.cos(turn) + dy * math.sin(turn)) <= sleeve.Wide / 2 and math.abs(dy * math.cos(turn) - dx * math.sin(turn)) <= sleeve.Long / 2
end


local function Over(keep: { { number } }, x: number, y: number, more: number): number?
	for i, box in keep do
		if math.abs(x - box[1]) < box[3] / 2 + more and math.abs(y - box[2]) < box[4] / 2 + more then return i end
	end
	return nil
end



local function Middle(line: { number }): (number, number) return (line[5] + line[7]) / 2, (line[6] + line[8]) / 2 end



function Ironing.Make(): any
	local polo = math.random(3) == 1
	local shirt: any = { Cut = if polo then "Polo" else "Shirt", Sleeve = if polo or math.random(2) == 1 then "Short" else "Long",
		Colour = math.random(Ironing.Colours), Pattern = Ironing.Patterns[math.random(#Ironing.Patterns)], Pocket = math.random(-1, 1), Creases = {}, Twice = {}, Keep = {} }
	for i = 1, if polo then 3 else 5 do shirt.Keep[i] = { 0, -98 + i * 34, 18, 18 } end
	if shirt.Pocket ~= 0 then table.insert(shirt.Keep, { shirt.Pocket * 47, -38, 42, 44 }) end


	local places: { { any } } = {}
	local sleeve = (Ironing.Sleeves :: any)[shirt.Sleeve]
	for _, side in { -1, 1 } do
		for _, along in sleeve.Spots do table.insert(places, { "Sleeve", side, along }) end
		for row = 1, 3 do if row > 1 or side ~= shirt.Pocket then table.insert(places, { "Body", side * 47, row * 56 - 102 }) end end
	end
	for i = 1, 6 do
		local place = table.remove(places, math.random(#places)) :: { any }
		local onSleeve, line = place[1] == "Sleeve", {}
		repeat
			table.clear(line)
			local half, bend, waves, clear = math.random(19, 24), math.random(4, 7) * (if math.random(2) == 1 then 1 else -1), math.random(2), true
			local turn = if onSleeve then math.random(-35, 35) else math.random(0, 179)
			local aside, down = math.random(-2, 2), math.random(-4, 4)
			for step = 0, 5 do
				local along, off = (step / 2.5 - 1) * half, bend * math.sin(step / 5 * waves * math.pi)
				local x = -math.sin(math.rad(turn)) * along + math.cos(math.rad(turn)) * off + aside
				local y = math.cos(math.rad(turn)) * along + math.sin(math.rad(turn)) * off + down
				if onSleeve then x, y = Ironing.OnSleeve(sleeve, place[2], x, y + place[3]) else x, y = x + place[2], y + place[3] end
				clear = clear and not Over(shirt.Keep, x, y, 6)
				table.insert(line, math.round(x))
				table.insert(line, math.round(y))
			end
			local midX, midY = Middle(line)
			for _, other in shirt.Creases do
				local x, y = Middle(other)
				clear = clear and (x - midX) ^ 2 + (y - midY) ^ 2 >= 32 ^ 2
			end
		until clear
		shirt.Creases[i] = line
	end
	for i = 1, math.random(1, 2) do shirt.Twice[i] = i end
	return shirt
end


function Ironing.Dots(line: { number }): { { number } }
	local dots = { { line[1], line[2] } }
	for i = 1, #line - 3, 2 do
		local dx, dy = line[i + 2] - line[i], line[i + 3] - line[i + 1]
		local parts = math.max(math.round(math.sqrt(dx * dx + dy * dy) / 8), 1)
		for part = 1, parts do table.insert(dots, { line[i] + dx * part / parts, line[i + 1] + dy * part / parts }) end
	end
	return dots
end



function Ironing.New(shirt: any): State
	local state: State = { Creases = {}, Keep = shirt.Keep, Shirt = shirt, Done = 0, All = 0, Slips = 0, Burns = 0, X = 0, Y = 0, On = nil }
	for i, line in shirt.Creases do
		local dots, turns = Ironing.Dots(line), if table.find(shirt.Twice, i) then 2 else 1
		local box = { math.huge, math.huge, -math.huge, -math.huge }
		for _, dot in dots do
			box[1], box[2] = math.min(box[1], dot[1] - Ironing.Reach), math.min(box[2], dot[2] - Ironing.Reach)
			box[3], box[4] = math.max(box[3], dot[1] + Ironing.Reach), math.max(box[4], dot[2] + Ironing.Reach)
		end
		state.Creases[i] = { Dots = dots, Box = box, Flat = table.create(#dots, false), Left = #dots, Turns = turns, Wait = 0 }
		state.All += #dots * turns
	end
	return state
end


function Ironing.Pack(x: number, y: number, down: boolean, still: number): number
	return (((x + 220) * 256 + y + 128) * 64 + math.min(still, 63)) * (if down then -1 else 1)
end


function Ironing.Go(state: State, point: any): (boolean?, number?)
	if type(point) ~= "number" or point % 1 ~= 0 then return nil, nil end
	local whole = math.abs(point)
	local still, y = whole % 64, whole // 64 % 256 - 128
	local x = whole // 16384 - 220
	if not (math.abs(x) <= Ironing.Table[1] / 2 and math.abs(y) <= Ironing.Table[2] / 2) then return nil, nil end
	local fromX, fromY = state.X, state.Y
	if point < 0 then
		fromX, fromY, state.On = x, y, nil
		for _, crease in state.Creases do crease.Wait = 0 end
	end
	state.X, state.Y = x, y
	local did, hit = false, nil
	local dx, dy = x - fromX, y - fromY
	local long = math.sqrt(dx * dx + dy * dy)
	local parts = math.max(math.ceil(long / 6), 1)
	for part = if point < 0 then parts else 1, parts do
		local atX, atY = fromX + dx * part / parts, fromY + dy * part / parts
		for _, crease in state.Creases do
			if crease.Turns == 0 then continue end
			if crease.Wait > 0 then
				crease.Wait -= long / parts
				did = true
				continue
			end

			local box = crease.Box
			if atX < box[1] or atX > box[3] or atY < box[2] or atY > box[4] then continue end
			for i, dot in crease.Dots do
				if crease.Flat[i] or (dot[1] - atX) ^ 2 + (dot[2] - atY) ^ 2 > Ironing.Reach ^ 2 then continue end
				crease.Flat[i], did = true, true
				crease.Left -= 1
				state.Done += 1
			end
			if crease.Left > #crease.Dots * (1 - Ironing.Flat) then continue end
			state.Done += crease.Left
			crease.Turns -= 1
			if crease.Turns > 0 then
				crease.Left, crease.Wait = #crease.Dots, Ironing.Again
				for i in crease.Flat do crease.Flat[i] = false end
			end
		end
		local on = Over(state.Keep, atX, atY, 0)
		if on and on ~= state.On then
			state.Slips += 1
			hit = on
		end
		state.On = on
	end
	if still >= Ironing.Burn * 10 and Ironing.OnCloth(state.Shirt, x, y) then
		state.Burns += 1
		did = true
	end
	return did or hit ~= nil, hit
end

function Ironing.Share(state: State): number
	return math.clamp((state.Done / state.All - Ironing.Low) / (Ironing.High - Ironing.Low), 0, 1) * math.max(1 - state.Slips * Ironing.Slip - state.Burns * Ironing.Scorch, 0)
end


function Ironing.Score(shirt: any, answer: { any }): number?
	local points = answer[1]
	if #answer ~= 1 or type(points) ~= "table" or #points > Ironing.MostPoints or (points[1] and not (type(points[1]) == "number" and points[1] < 0)) then return nil end
	local state = Ironing.New(shirt)
	for _, point in points do if Ironing.Go(state, point) == nil then return nil end end
	return Ironing.Share(state)
end

return Ironing
