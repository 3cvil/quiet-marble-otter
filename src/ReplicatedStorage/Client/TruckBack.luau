--!strict


local WALL, BACK, FRONT = 4.7, 13, -4
local ROOF = 10.5
local BEHIND = 9


return function(truck: CFrame, at: Vector3, room: number?): boolean
	local p, spare = truck:PointToObjectSpace(at), room or 0
	if not (p.Y < ROOF and p.Z > FRONT and p.Z < BACK + BEHIND + spare) then return false end
	return math.abs(p.X) <= WALL + spare + math.max(p.Z - BACK, 0)
end
