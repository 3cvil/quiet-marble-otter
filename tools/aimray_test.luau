
local fs = require("./gamefiles")
local luau = require("@lune/luau")
local V = require("@lune/roblox").Vector3
local failed = 0
local function Check(what: string, ok: boolean)
	if not ok then failed += 1 print("FAIL " .. what) end
end

local walls
local WALL, POST = V.new(20, 12, 1), V.new(0.4, 8, 0.4)
local world = { Raycast = function(_, from, way)
	for _, wall in walls do
		if wall.At > from.Z and wall.At <= from.Z + way.Z then return { Position = V.new(0, 0, wall.At), Normal = V.new(0, 0, -1), Instance = wall } end
	end
	return nil
end }
local AimRay = luau.load(fs.readFile("src/ReplicatedStorage/Client/AimRay.luau"), { debugName = "AimRay", environment = {
	workspace = world, game = { GetService = function() return { WaitForChild = function() end } end },
	require = function() return { BulletPasses = function(wall) return wall.Glass end } end,
} })()
local function Aim(...): number?
	walls = { ... }
	for _, wall in walls do wall.Size = wall.Size or WALL end
	local hit = AimRay.Cast({ Origin = V.new(0, 0, 0), Direction = V.new(0, 0, 1) }, 1000, nil, V.new(0, 0, 12))
	return hit and hit.Instance.At
end
Check("a shop window behind you", Aim({ At = 6, Glass = true }, { At = 40 }) == 40)
Check("two panes behind you", Aim({ At = 5, Glass = true }, { At = 6, Glass = true }, { At = 40 }) == 40)
Check("a wall behind you still counts", Aim({ At = 6 }, { At = 40 }) == 6)
Check("glass in front of you is what you aim at", Aim({ At = 20, Glass = true }, { At = 40 }) == 20)
Check("a fence post behind you", Aim({ At = 6, Size = POST }, { At = 40 }) == 40)
Check("a post beside or in front of you is what you aim at", Aim({ At = 14, Size = POST }, { At = 40 }) == 14)
Check("nothing there", Aim({ At = 6, Glass = true }) == nil)
local many = {}
for i = 1, 11 do many[i] = { At = i, Glass = true } end
Check("it gives up in the end", Aim(table.unpack(many)) == nil)
if failed > 0 then error(failed .. " failed") end
print("aimray: ok")
