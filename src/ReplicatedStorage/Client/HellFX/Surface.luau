--!strict


local Surface = {}

local EVEN = 0.16
local GRID = 3
local OVER = 4
local CLEAR = 1.4


function Surface.Rays(): RaycastParams
	local params = RaycastParams.new()
	local solid: { Instance } = { workspace.Terrain }
	for _, name in { "City", "Organised", "Unorganised", "GapFill" } do
		local folder = workspace:FindFirstChild(name)
		if folder then table.insert(solid, folder) end
	end
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = solid
	params.RespectCanCollide, params.IgnoreWater = true, true
	return params
end


function Surface.Open(at: Vector3, params: RaycastParams): boolean
	return workspace:Raycast(at + Vector3.new(0, 0.5, 0), Vector3.new(0, 90, 0), params) == nil
end


function Surface.Outside(at: Vector3, params: RaycastParams): boolean
	if Surface.Open(at, params) then return true end
	local free = 0
	for i = 0, 7 do
		local way = i * math.pi / 4
		if not workspace:Raycast(at, Vector3.new(math.cos(way) * 70, 58, math.sin(way) * 70), params) then free += 1 end
	end
	return free >= 3
end



function Surface.Whole(frame: CFrame, size: number, params: RaycastParams, one: boolean, long: number, ray: (() -> ())?): boolean
	local half = size / 2
	local along = math.ceil(GRID * long)
	local out = frame.UpVector
	local first: Instance? = nil
	for i = -along, along do
		for k = -GRID, GRID do
			if (i / along) ^ 2 + (k / GRID) ^ 2 > (1 + 0.5 / GRID) ^ 2 then continue end
			if ray then ray() end
			local point = (frame * CFrame.new(i / along * half * long, 0, k / GRID * half)).Position
			local hit = workspace:Raycast(point + out * CLEAR, out * -(CLEAR + 1), params)
			if not hit or hit.Normal:Dot(out) < 0.985 or math.abs((hit.Position - point):Dot(out)) > EVEN then return false end
			if one then
				if first and hit.Instance ~= first then return false end
				first = hit.Instance
			end
		end
	end

	for i = 0, 3 do
		local way = i * math.pi / 4
		local across = frame:VectorToWorldSpace(Vector3.new(math.sin(way) * half * long, 0, math.cos(way) * half))
		local up = frame.Position + out * (CLEAR * 0.6)
		if workspace:Raycast(up - across, across * 2, params) or workspace:Raycast(up + across, across * -2, params) then return false end
	end
	return true
end

local function On(hit: RaycastResult, turn: number): CFrame
	local out = hit.Normal
	local side = if math.abs(out.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local right = side:Cross(out).Unit
	return CFrame.fromMatrix(hit.Position, right, out) * CFrame.Angles(0, turn, 0)
end



function Surface.Ground(x: number, z: number, y: number, size: number, turn: number, long: number, params: RaycastParams, ray: (() -> ())?): (CFrame?, number, number)
	for _, try in { { 0, 0, 1 }, { 7, 4, 0.8 }, { -6, 7, 0.8 }, { 3, -8, 0.6 }, { 0, 0, 0.5 } } do
		local hit = workspace:Raycast(Vector3.new(x + try[1], y + OVER, z + try[2]), Vector3.new(0, -60, 0), params)
		if hit and hit.Normal.Y > 0.97 and Surface.Open(hit.Position, params) then
			local frame, fits = On(hit, turn), size * try[3]
			if not Surface.Whole(frame, fits, params, false, 1, ray) then continue end
			if long > 1.3 then
				local askew = 0.22 * math.sin(turn * 5)
				for i = 0, 1 do
					local rift = On(hit, askew + (i + (if turn > math.pi then 1 else 0)) * math.pi / 2)
					if Surface.Whole(rift, fits * 0.8, params, false, long * 1.25, ray) then return rift, fits * 0.8, long * 1.25 end
				end
			end
			return frame, fits, 1
		end
	end
	return nil, 0, 1
end


local WALL = 14
local NOT_WALL = { "door", "gate", "shutter", "window", "glass", "sign", "poster", "screen", "atm" }
local function IsWall(thing: Instance): boolean
	if not thing:IsA("BasePart") or thing.Transparency > 0.1 or thing.Material == Enum.Material.Glass then return false end
	local size, frame = thing.Size, thing.CFrame
	if math.abs(frame.RightVector.Y) * size.X + math.abs(frame.UpVector.Y) * size.Y + math.abs(frame.LookVector.Y) * size.Z < WALL then return false end
	local name = (thing.Name .. " " .. (if thing.Parent then thing.Parent.Name else "")):lower()
	for _, word in NOT_WALL do
		if name:find(word, 1, true) then return false end
	end
	return true
end

function Surface.Wall(x: number, z: number, y: number, size: number, turn: number, params: RaycastParams, ray: (() -> ())?): (CFrame?, number)
	local down = workspace:Raycast(Vector3.new(x, y + OVER, z), Vector3.new(0, -60, 0), params)
	if not down or not Surface.Open(down.Position, params) then return nil, 0 end
	for i = 1, 8 do
		local way = CFrame.Angles(0, turn + i * math.pi / 4, 0).LookVector
		local hit = workspace:Raycast(down.Position + Vector3.new(0, 1 + size * 0.5, 0), way * 40, params)
		if hit and math.abs(hit.Normal.Y) < 0.03 and IsWall(hit.Instance) then
			local frame = On(hit, turn)
			for _, share in { 1, 0.7 } do
				if Surface.Whole(frame, size * share, params, true, 1, ray) then return frame, size * share end
			end
		end
	end
	return nil, 0
end

return Surface
