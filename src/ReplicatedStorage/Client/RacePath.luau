

local MapWorld = require(script.Parent:WaitForChild("MapWorld"))

local NOW, REST = Color3.fromRGB(255, 190, 60), Color3.fromRGB(245, 245, 245)
local THICKNESS = 9

local RacePath = {}

local canvases: { { Folder: Frame, ToCanvas: (number, number) -> Vector2 } } = {}
local grid
local legs: { { Vector2 } } = {}
local now = 0
local looped = false
local token = 0

local function Colour()
	for _, canvas in canvases do
		for _, line in canvas.Folder:GetChildren() do
			local current = line:GetAttribute("Leg") == now
			line.BackgroundColor3 = if current then NOW else REST
			line.BackgroundTransparency = if current then 0 else 0.35
			line.ZIndex = if current then 92 else 91
		end
	end
end

local function Draw()
	for _, canvas in canvases do
		canvas.Folder:ClearAllChildren()
		for leg, points in legs do
			for i = 1, #points - 1 do
				local a, b = canvas.ToCanvas(points[i].X, points[i].Y), canvas.ToCanvas(points[i + 1].X, points[i + 1].Y)
				local mid, d = (a + b) / 2, b - a
				local line = Instance.new("Frame")
				line.BorderSizePixel = 0
				line.AnchorPoint = Vector2.new(0.5, 0.5)
				line.Position, line.Size = UDim2.fromOffset(mid.X, mid.Y), UDim2.fromOffset(d.Magnitude + THICKNESS, THICKNESS)
				line.Rotation = math.deg(math.atan2(d.Y, d.X))
				line:SetAttribute("Leg", leg)
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0.5, 0)
				corner.Parent = line
				line.Parent = canvas.Folder
			end
		end
	end
	Colour()
end

function RacePath.Attach(canvas: Frame, toCanvas)
	local folder = Instance.new("Frame")
	folder.Name, folder.BackgroundTransparency, folder.Size, folder.ZIndex = "Race", 1, UDim2.fromScale(1, 1), 91
	folder.Parent = canvas
	table.insert(canvases, { Folder = folder, ToCanvas = toCanvas })
	if #legs > 0 then Draw() end
end

function RacePath.SetGrid(new) grid = new end


function RacePath.Set(points: { { number } }?, loops: boolean?)
	token += 1
	local mine = token
	legs, now, looped = {}, 1, loops == true
	for i, point in points or {} do
		local to = (points :: any)[i + 1] or (if loops then (points :: any)[1] else nil)
		if to then table.insert(legs, { Vector2.new(point[1], point[2]), Vector2.new(to[1], to[2]) }) end
	end
	Draw()
	if #legs == 0 or not grid then return end

	task.spawn(function()
		for i, leg in legs do
			local a, b = leg[1], leg[2]
			local path = MapWorld.FindPath(grid, Vector3.new(a.X, 0, a.Y), Vector3.new(b.X, 0, b.Y), true)
			task.wait()
			if token ~= mine then return end
			local length = 0
			for k = 1, if path then #path - 1 else 0 do length += (path[k + 1] - path[k]).Magnitude end
			if path and #path > 1 and length < (b - a).Magnitude * 1.5 then
				table.insert(path, 1, a)
				table.insert(path, b)
				legs[i] = path
			end
		end
		Draw()
	end)
end

function RacePath.Leg(index: number)
	now = index
	Colour()
end




local LOOK, BEND = 20, math.rad(35)
local ASIDE = 24
local LOST = 70


local plain: { [any]: { Vector2 } } = setmetatable({}, { __mode = "k" }) :: any
local function Plain(leg: { Vector2 }): { Vector2 }
	local known = plain[leg]
	if known then return known end
	local corners = { leg[1] }
	local function Between(first: number, last: number)
		local a, way = leg[first], leg[last] - leg[first]
		local furthest, off = 0, ASIDE
		for i = first + 1, last - 1 do
			local share = if way.Magnitude > 0 then math.clamp((leg[i] - a):Dot(way) / way.Magnitude ^ 2, 0, 1) else 0
			local aside = (a + way * share - leg[i]).Magnitude
			if aside > off then furthest, off = i, aside end
		end
		if furthest > 0 then
			Between(first, furthest)
			table.insert(corners, leg[furthest])
			Between(furthest, last)
		end
	end
	Between(1, #leg)
	table.insert(corners, leg[#leg])
	plain[leg] = corners
	return corners
end

function RacePath.Turn(at: Vector2, last: boolean): (number, number, Vector2?, Vector2?)
	local leg = legs[now]
	if not leg then return 0, 0, nil end
	leg = Plain(leg)
	local route = table.clone(leg)
	local after = if last then nil else legs[now + 1] or (if looped then legs[1] else nil)
	for _, point in if after then Plain(after) else {} do table.insert(route, point) end

	local along, here, nearest = { 0 }, 0, math.huge
	for i = 2, #route do
		local a, way = route[i - 1], route[i] - route[i - 1]
		along[i] = along[i - 1] + way.Magnitude
		if i <= #leg and way.Magnitude > 0 then
			local share = math.clamp((at - a):Dot(way) / way.Magnitude ^ 2, 0, 1)
			local off = (a + way * share - at).Magnitude
			if off < nearest then nearest, here = off, along[i - 1] + way.Magnitude * share end
		end
	end
	local total = along[#route]
	local function Place(s: number): Vector2
		s = math.clamp(s, 0, total)
		for i = 2, #route do
			if along[i] >= s and along[i] > along[i - 1] then return route[i - 1]:Lerp(route[i], (s - along[i - 1]) / (along[i] - along[i - 1])) end
		end
		return route[#route]
	end
	local ahead = Place(here + LOOK) - Place(here)
	local back = if nearest > LOST then Place(here) else nil
	for i = 2, #route - 1 do
		local s = along[i]
		if s < here or s > total - LOOK then continue end
		local before, next = Place(s) - Place(s - LOOK), Place(s + LOOK) - Place(s)
		local angle = math.atan2(before.X * next.Y - before.Y * next.X, before:Dot(next))
		if math.abs(angle) > BEND then return math.sign(angle), s - here, ahead, back end
	end
	return 0, along[#leg] - here, ahead, back
end

return RacePath
