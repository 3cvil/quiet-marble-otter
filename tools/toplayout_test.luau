

local fs, luau = require("./gamefiles"), require("@lune/luau")
local TopLayout = luau.load(fs.readFile("src/ReplicatedStorage/Client/TopLayout.luau"))()

local function Box(left, top, right, bottom) return { Left = left, Top = top, Right = right, Bottom = bottom } end
local W, H, INSET, TOOLBAR = 1151, 548, 58, 90
local START, TOP, LIMIT = 36, 6 - INSET, H - INSET - TOOLBAR
local function Clear(boxes, x, y, wide, tall)
	for _, box in boxes do
		if x + wide / 2 > box.Left and x - wide / 2 < box.Right and y + tall > box.Top and y < box.Bottom then return false end
	end
	return true
end
local function Spot(boxes, wide, tall) return TopLayout.Spot(boxes, W, wide, tall, START, TOP, LIMIT) end

local x, y = Spot({}, 340, 100)
assert(x == W / 2 and y == START, "not in the middle with nothing in the way")
x, y = Spot({ Box(8, 400, 130, 540), Box(1000, -50, 1140, 30) }, 340, 100)
assert(x == W / 2 and y == START, "moved for something that isn't in the way")


local talk = { Box(667, 77, 947, 299), Box(435, 78, 735, 128) }
x, y = Spot(talk, 340, 60)
assert(x and Clear(talk, x, y, 340, 60), "over the menu or the bubble")
assert(math.abs(y - START) < 200, "went a long way for it")


local window = { Box(250, 0, 900, 390) }
x, y = Spot(window, 200, 60)
assert(x and Clear(window, x, y, 200, 60), "over the window")


assert(Spot({ Box(0, -INSET, W, H) }, 200, 60) == nil, "found room where there is none")


local random = Random and Random.new(5) or nil
local function Any(low, high) return if random then random:NextInteger(low, high) else math.random(low, high) end
if not random then math.randomseed(5) end

local function Slow(boxes, wide, tall)
	local tries, bestX, bestY, least = { START, TOP }, nil, nil, math.huge
	for _, box in boxes do table.insert(tries, box.Bottom + 6) end
	for _, y in tries do
		if y < TOP or (y ~= START and y + tall > LIMIT) then continue end
		local free = { { 10, W - 10 } }
		for _, box in boxes do
			if box.Top >= y + tall or box.Bottom <= y then continue end
			local left = {}
			for _, room in free do
				local from, to = box.Left - 10, box.Right + 10
				if from >= room[2] or to <= room[1] then table.insert(left, room) continue end
				if from > room[1] then table.insert(left, { room[1], from }) end
				if to < room[2] then table.insert(left, { to, room[2] }) end
			end
			free = left
		end
		for _, room in free do
			if room[2] - room[1] < wide then continue end
			local x = math.clamp(W / 2, room[1] + wide / 2, room[2] - wide / 2)
			local far = math.abs(x - W / 2) + math.abs(y - START) * 1.5
			if far < least then bestX, bestY, least = x, y, far end
		end
	end
	return bestX, bestY
end
local none = 0
for _ = 1, 3000 do
	local boxes = {}
	for _ = 1, Any(0, 9) do
		local left, top = Any(-40, W - 40), Any(-INSET, H - 100)
		table.insert(boxes, Box(left, top, left + Any(20, 700), top + Any(10, 400)))
	end
	local wide, tall = Any(60, 420), Any(18, 180)
	x, y = Spot(boxes, wide, tall)
	local slowX, slowY = Slow(boxes, wide, tall)
	assert(x == slowX and y == slowY, "a short cut changed where it goes")
	if x then
		assert(Clear(boxes, x, y, wide, tall), "on top of a box")
		assert(x - wide / 2 >= 0 and x + wide / 2 <= W and y >= TOP and (y == START or y + tall <= LIMIT), "off the screen")
	else
		none += 1
		for tryY = TOP, LIMIT - tall, 12 do
			for tryX = wide / 2 + 10, W - wide / 2 - 10, 12 do
				local near = {}
				for _, box in boxes do table.insert(near, Box(box.Left - 10, box.Top, box.Right + 10, box.Bottom + 6)) end
				assert(not Clear(near, tryX, tryY, wide, tall) or tryY < START, `missed {tryX}, {tryY}`)
			end
		end
	end
end
assert(none > 20, "never full?")
print("top layout: ok")
