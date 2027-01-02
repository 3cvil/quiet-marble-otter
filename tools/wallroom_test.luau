

local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

type Box = { At: any, Size: any, Transparency: number, Person: boolean? }
local world: { Box } = {}
local function Box(at, size, clear: number?, person: boolean?): Box
	local box: any = { At = at, Size = size, Transparency = clear or 0, Person = person }
	function box.FindFirstAncestorOfClass() return { FindFirstChildOfClass = function() return if person then {} else nil end } end
	return box
end

local function Raycast(_, from, reach, params)
	local best, face, instance = math.huge, nil, nil
	for _, box in world do
		if table.find(params.Skip, box) then continue end
		local enter, leave, axis = -math.huge, math.huge, "X"
		for _, a in { "X", "Y", "Z" } do
			local low, high = box.At[a] - box.Size[a] / 2 - from[a], box.At[a] + box.Size[a] / 2 - from[a]
			if math.abs(reach[a]) < 1e-9 then
				if low > 0 or high < 0 then enter = math.huge end
				continue
			end
			local first, second = low / reach[a], high / reach[a]
			if first > second then first, second = second, first end
			if first > enter then enter, axis = first, a end
			leave = math.min(leave, second)
		end
		if enter >= 0 and enter <= 1 and enter < leave and enter < best then
			best, instance = enter, box
			local n = -math.sign(reach[axis])
			face = Vector3.new(if axis == "X" then n else 0, if axis == "Y" then n else 0, if axis == "Z" then n else 0)
		end
	end
	return if instance then { Distance = best * reach.Magnitude, Normal = face, Instance = instance } else nil
end
local RaycastParams = { new = function()
	return setmetatable({ Skip = {}, AddToFilter = function(self, box) table.insert(self.Skip, box) end },
		{ __newindex = function(self, key, value) if key == "FilterDescendantsInstances" then self.Skip = table.clone(value) else rawset(self, key, value) end end })
end }
local WallRoom = luau.load(fs.readFile("src/ReplicatedStorage/Client/WallRoom.luau"), { debugName = "WallRoom", environment = {
	workspace = { Raycast = Raycast }, RaycastParams = RaycastParams, Vector3 = Vector3, CFrame = CFrame, Enum = roblox.Enum,
} })()

local bad, count = 0, 0
local function Check(name: string, ok: boolean, detail: any?)
	count += 1
	if not ok then bad += 1; print("FAIL", name, detail) end
end
local function Near(a: number, b: number) return math.abs(a - b) < 0.01 end
local head = Vector3.new(0, 4.5, 0)
local ahead = CFrame.new()
local function Eye(view, side: number): (any, number)
	local room = WallRoom.Shoulder(head, view, side, {})
	return WallRoom.Place(head, view, WallRoom.SIDE * room * side, WallRoom.Rise(room), WallRoom.BACK, {}), room
end
local function Blocked(from, to) return WallRoom.Hit(from, to - from, {}) ~= nil end

local eye, room = Eye(ahead, 1)
Check("open ground: where it always stood", Near(room, 1) and (eye - Vector3.new(3.4, 5.4, 6)).Magnitude < 0.01, eye)
Check("open ground, left shoulder", (Eye(ahead, -1) - Vector3.new(-3.4, 5.4, 6)).Magnitude < 0.01)

world = { Box(Vector3.new(3, 5, 0), Vector3.new(2, 10, 60)) }
eye, room = Eye(ahead, 1)
Check("wall beside you: stays off it", eye.X < 1.51 and eye.X > 0.5, eye)
Check("wall beside you: higher, over your head", eye.Y > 5.6, eye)
Check("wall beside you: nothing between", not Blocked(head, eye))
Check("wall on the other side: no change", Near(select(2, Eye(ahead, -1)), 1))

world = { Box(Vector3.new(5, 5, -4), Vector3.new(7, 10, 4)) }
eye, room = Eye(ahead, 1)
Check("looking past cover: the view does too", WallRoom.Hit(eye, Vector3.new(0, 0, -30), {}) == nil, eye)
Check("looking past cover: comes in", room < 0.5, room)

world = { Box(Vector3.new(0, 5, -5), Vector3.new(60, 10, 2)) }
Check("facing a wall: no change", Near(select(2, Eye(ahead, 1)), 1))
world = { Box(Vector3.new(3.4, 5, -4), Vector3.new(0.5, 10, 0.5)) }
Check("a lamp post doesn't count", Near(select(2, Eye(ahead, 1)), 1))
world = { Box(Vector3.new(5, 5, -4), Vector3.new(7, 10, 4), 0.6) }
Check("glass doesn't count", Near(select(2, Eye(ahead, 1)), 1))
world = { Box(Vector3.new(5, 5, -4), Vector3.new(7, 10, 4), 0, true) }
Check("a person doesn't count", Near(select(2, Eye(ahead, 1)), 1))
world = { Box(Vector3.new(0, 5, 3), Vector3.new(60, 10, 2)) }
eye = Eye(ahead, 1)
Check("back to a wall: in front of it", eye.Z <= 1.51 and eye.Z > 0, eye)
Check("says how far back it got", Near(select(2, WallRoom.Place(head, ahead, 3.4, 0.9, 6, {})), 1.5))
world = { Box(Vector3.new(0, 6, 0), Vector3.new(60, 1, 60)) }
Check("low ceiling: under it", (Eye(ahead, 1)).Y < 5.5)


world = { Box(Vector3.new(1.5, 5, 0), Vector3.new(1, 10, 60)) }
local step = WallRoom.Short(head, Vector3.new(1.75, 0, 0), {})
Check("shift lock beside a wall", Near(step.X, 0.5), step)
Check("nowhere to go", WallRoom.Short(head, Vector3.zero, {}) == Vector3.zero)


local car = Box(Vector3.new(0, 5, -4), Vector3.new(10, 10, 1))
local pane = Box(Vector3.new(0, 5, -2), Vector3.new(10, 10, 0.2), 0.6)
world = { car, pane, Box(Vector3.new(0, 5, -7), Vector3.new(10, 10, 1)) }
local function Ahead(ignore) return (WallRoom.Hit(head, Vector3.new(0, 0, -30), ignore)) end
Check("in the car: past it", Near(Ahead({ car }) or 0, 6.5))
Check("asked again: the same", Near(Ahead({ car }) or 0, 6.5))
Check("out of it: it counts", Near(Ahead({}) or 0, 3.5))
pane.Transparency = 0
Check("a pane seen through once isn't left out for good", Near(Ahead({}) or 0, 1.9))
Check("another one in its place", Near(Ahead({ pane }) or 0, 3.5))


math.randomseed(1014)
for _ = 1, 4000 do
	world = {}
	for i = 1, 4 do
		local size = Vector3.new(math.random(1, 20), 12, math.random(1, 20))
		local at = Vector3.new(math.random() * 24 - 12, 5, math.random() * 24 - 12)
		if math.abs(at.X) > size.X / 2 + 1 or math.abs(at.Z) > size.Z / 2 + 1 then table.insert(world, Box(at, size)) end
	end
	local view = CFrame.Angles(0, math.random() * math.pi * 2, 0) * CFrame.Angles(math.random() - 0.5, 0, 0)
	local side = if math.random() < 0.5 then 1 else -1
	local spot, out = Eye(view, side)
	local corner = head + WallRoom.Short(head, view.RightVector * WallRoom.SIDE * out * side + view.UpVector * WallRoom.Rise(out), {})
	if Blocked(head, corner) or Blocked(corner, spot) then Check("never through a wall", false, spot) break end
	for _, box in world do
		local off = spot - box.At
		if math.abs(off.X) < box.Size.X / 2 and math.abs(off.Y) < box.Size.Y / 2 and math.abs(off.Z) < box.Size.Z / 2 then Check("never inside a wall", false, spot) end
	end
end

print(if bad == 0 then `wallroom: all {count} checks passed` else `wallroom: {bad} of {count} checks failed`)
if bad > 0 then error("failed", 0) end
