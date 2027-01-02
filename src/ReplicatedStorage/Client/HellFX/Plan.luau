--!strict


local Plan = {}

export type Budget = {
	Cracks: number, Wide: boolean,
	Fires: number, Smoky: boolean,
	Lights: number,
	Ash: number, Embers: number, Mist: number, Dust: number,
	Pillars: number,
	Forks: boolean, Pools: number, Bubbles: number,
}
Plan.Full = { Cracks = 11, Wide = true, Fires = 5, Smoky = true, Lights = 22, Ash = 60, Embers = 60, Mist = 5, Dust = 26, Pillars = 4, Forks = true, Pools = 5, Bubbles = 9 } :: Budget
Plan.Low = { Cracks = 3, Wide = false, Fires = 2, Smoky = false, Lights = 1, Ash = 14, Embers = 16, Mist = 1.5, Dust = 6, Pillars = 2, Forks = false, Pools = 1, Bubbles = 4 } :: Budget

Plan.MOST_DRAWS, Plan.MOST_PARTICLES = 25, 300


function Plan.Hash(x: number, z: number, salt: number): number
	local n = math.sin(x * 127.1 + z * 311.7 + salt * 74.7) * 43758.5453
	return n - math.floor(n)
end
local Hash = Plan.Hash


function Plan.Waver(t: number, rate: number, seed: number): number
	return math.noise(t % 3600 * rate, seed)
end

local function Smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
Plan.Smooth = Smooth




function Plan.Gust(t: number): number
	local slow = math.sin(t / 11) * 0.5 + math.sin(t / 27 + 1.3) * 0.5
	local quick = math.sin(t / 3.1 + 0.7) * 0.2
	return math.clamp(0.6 + 0.4 * slow + 0.6 * quick * (0.5 + 0.5 * slow), 0.25, 1)
end


function Plan.Wind(t: number): Vector3
	local way = 0.6 + 0.5 * math.sin(t / 71)
	return Vector3.new(math.cos(way), 0, math.sin(way)) * (1 + 5 * Plan.Gust(t) ^ 2)
end



local SPELL = 9
Plan.FLASH = 2.4
export type Flash = { Level: number, Index: number, Angle: number, Far: number, Size: number, Turn: number, Began: number }


local SWELLS = { { 0.25, 0.7 }, { 0.8, 1 }, { 1.45, 0.45 } }
function Plan.FlashLevel(since: number): number
	if since <= 0 or since >= Plan.FLASH then return 0 end
	local level = 0
	for _, swell in SWELLS do level = math.max(level, swell[2] * (1 - Smooth(math.abs(since - swell[1]) / (if since < swell[1] then 0.25 else 0.7)))) end
	return level
end

function Plan.Flash(t: number): Flash?
	local index = math.floor(t / SPELL)
	if Hash(index, 3, 1) > 0.72 then return nil end
	local since = t - index * SPELL - Hash(index, 5, 2) * (SPELL - Plan.FLASH)
	local level = Plan.FlashLevel(since)
	if level <= 0 then return nil end
	return { Level = level, Index = index, Angle = Hash(index, 7, 3) * 2 * math.pi, Far = 160 + 420 * Hash(index, 9, 4), Size = 460 + 320 * Hash(index, 11, 5), Turn = Hash(index, 13, 6) * 360, Began = t - since }
end



local QUIET = 140
Plan.QUAKE = 8


function Plan.QuakeAt(t: number): number
	local index = math.floor(t / QUIET)
	return index * QUIET + 20 + Hash(index, 17, 7) * (QUIET - 20 - Plan.QUAKE)
end

function Plan.Quake(t: number): number
	local since = t - Plan.QuakeAt(t)
	if since <= 0 or since >= Plan.QUAKE then return 0 end
	return Smooth(since / 2.2) * Smooth((Plan.QUAKE - since) / 3.5)
end





Plan.MIDDLE = Vector3.new(-890, 232, 160)
Plan.ROUND = Vector2.new(1500, 1850)
local STEP, STRIDE = 6.5, 62
local WALK, LOOK = 14, 4
Plan.STEP = STEP

export type Giant = { At: Vector3, Facing: Vector3, Lean: number, Dip: number, Look: number, Steps: number, Since: number }
function Plan.Giant(t: number): Giant
	local step = math.floor(t / STEP)
	local since = t - step * STEP
	local round, within = math.floor(step / (WALK + LOOK)), step % (WALK + LOOK)
	local walking = within < WALK
	local moved = if walking then Smooth(since / (STEP * 0.62)) else 0
	local steps = round * WALK + math.min(within, WALK) + moved
	local angle = steps * STRIDE / ((Plan.ROUND.X + Plan.ROUND.Y) / 2)
	local out = Vector3.new(math.cos(angle) * Plan.ROUND.X, 0, math.sin(angle) * Plan.ROUND.Y)
	local along = Vector3.new(-math.sin(angle) * Plan.ROUND.X, 0, math.cos(angle) * Plan.ROUND.Y).Unit

	local stood = (within - WALK) * STEP + since
	local look = if walking then 0 else Smooth(stood / (STEP * 0.9)) * Smooth((LOOK * STEP - stood) / (STEP * 0.9))
	local swing = if walking then math.sin(math.clamp(since / (STEP * 0.62), 0, 1) * math.pi) else 0
	return {
		At = Plan.MIDDLE + out, Facing = along:Lerp(-out.Unit, 0.25 + 0.75 * look).Unit,
		Lean = swing * (if step % 2 == 0 then 1 else -1), Dip = swing, Look = look,
		Steps = if walking then step else -1, Since = since,
	}
end

Plan.FOOT = STEP * 0.6



Plan.CELL = 42
Plan.REACH = { Full = 150, Low = 95 }
local SOME = 0.78


export type Cell = { Key: string, X: number, Z: number, Size: number, Turn: number, Long: number, Wall: boolean }


function Plan.Cell(cx: number, cz: number): Cell?
	if Hash(cx, cz, 11) > SOME then return nil end
	return {
		Key = cx .. "," .. cz,
		X = (cx + 0.2 + 0.6 * Hash(cx, cz, 12)) * Plan.CELL, Z = (cz + 0.2 + 0.6 * Hash(cx, cz, 13)) * Plan.CELL,
		Size = 17 + 15 * Hash(cx, cz, 14), Turn = Hash(cx, cz, 15) * 2 * math.pi, Long = 1 + 1.6 * Hash(cx, cz, 16), Wall = Hash(cx, cz, 18) < 0.2,
	}
end


function Plan.Near(x: number, z: number, reach: number): { Cell }
	local list = {}
	local around = math.ceil(reach / Plan.CELL)
	local mx, mz = math.floor(x / Plan.CELL), math.floor(z / Plan.CELL)
	local function Far(cell: Cell): number return (cell.X - x) ^ 2 + (cell.Z - z) ^ 2 end
	for cx = mx - around, mx + around do
		for cz = mz - around, mz + around do
			local cell = Plan.Cell(cx, cz)
			if cell and Far(cell) <= reach * reach then table.insert(list, cell) end
		end
	end
	table.sort(list, function(a, b) return Far(a) < Far(b) end)
	return list
end



function Plan.Share(shown: { [string]: any }, wanted: { string }, most: number): ({ string }, { string })
	local rank: { [string]: number } = {}
	for i, key in wanted do rank[key] = i end
	local drop, add, count = {}, {}, 0
	for key in shown do
		if (rank[key] or math.huge) <= most + 2 then count += 1 else table.insert(drop, key) end
	end
	for i, key in wanted do
		if count >= most or i > most then break end
		if not shown[key] then
			table.insert(add, key)
			count += 1
		end
	end
	return drop, add
end

return Plan
