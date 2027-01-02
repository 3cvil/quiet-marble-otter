--!strict



local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MapMarkers = require(script.Parent:WaitForChild("MapMarkers")) :: any
local MapWorld = require(script.Parent:WaitForChild("MapWorld")) :: any
local New = require(ReplicatedStorage:WaitForChild("UIStyle")).Make

local MapWay = {}

type Options = {
	Name: string, ZIndex: number, Wide: number, Lead: boolean,
	Colour: () -> Color3, Icon: () -> string,
	Badge: (Color3, string, boolean, number) -> GuiObject, ToCanvas: (number, number) -> Vector2,
	Say: (string) -> (), Big: Instance, Mini: () -> Instance, Changed: () -> (),
}

local CLOSE = 18
local BEAM_HEIGHT, BEAM_SINK = 170, 8
local BEAM_CLEAR = 0.55
local BEAM_GONE, BEAM_FULL = 25, 70
local BEAM_EVERY = 3
local THERE, THERE_NEAR = 5, 35
local JUMP = 150
local OFF_ROUTE = 30
local WALK = 0.55
local RETRY = 3


local SLOW, STUCK = 15, 120



local function GroundAt(pos: Vector2): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { workspace.CurrentCamera }
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(ignore, player.Character) end
	end
	params.FilterDescendantsInstances = ignore
	local origin = Vector3.new(pos.X, 800, pos.Y)
	local lowest: number?, top: number? = nil, nil
	for _ = 1, 12 do
		local hit = workspace:Raycast(origin, Vector3.new(0, -1200, 0), params)
		if not hit then break end
		local part = hit.Instance
		if part:IsA("Terrain") or (part.CanCollide and part.Transparency < 1) then

			top = top or hit.Position.Y
			if hit.Position.Y < (top :: number) - 60 then break end
			lowest = hit.Position.Y
		end
		if part:IsA("Terrain") then break end
		table.insert(ignore, part)
		params.FilterDescendantsInstances = ignore
		origin = Vector3.new(pos.X, hit.Position.Y - 0.05, pos.Y)
	end
	return lowest
end



local function WayOut(from: Vector3): { Vector2 }?
	if MapWorld.Open(MapMarkers.Grid, from.X, from.Z) then return nil end
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { Players.LocalPlayer.Character :: Instance }
	local under = workspace:Raycast(from, Vector3.new(0, -12, 0), params)
	local at: Instance? = under and under.Instance
	while at and at ~= workspace do
		local door = at:GetAttribute("FrontDoor") or at:GetAttribute("DoorPoint")
		if typeof(door) == "Vector3" then
			local path = PathfindingService:CreatePath({ AgentRadius = 1 })
			pcall(path.ComputeAsync, path, from, door)
			local way = {}
			for _, step in path:GetWaypoints() do table.insert(way, Vector2.new(step.Position.X, step.Position.Z)) end
			return if #way > 0 then way else { Vector2.new(from.X, from.Z), Vector2.new(door.X, door.Z) }
		end
		at = at.Parent
	end
	return nil
end


local function Driving(): boolean
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.SeatPart ~= nil
end

function MapWay.new(o: Options)

	local way = { At = nil :: Vector2?, Points = nil :: { Vector2 }?, Straight = nil :: { Vector2 }?, Leg = 1, Away = 0,
		Folder = "Way" .. o.Name, Colour = o.Colour, Big = nil :: any, Mini = nil :: any }
	local reach = CLOSE
	local token, tried, searching = 0, 0, false
	local far = 0
	local driving, walk = false, math.huge
	local last: Vector2? = nil
	local maps: { Big: any, Mini: any }? = nil


	local lines: { [Instance]: { Frame } } = {}
	local drawnRoute: { Vector2 }?, drawnLeg = nil, 1
	local beam: BasePart?, beamAt = nil, 0

	function way.Thick(zoom: number): number return (5 + o.Wide) / zoom end

	local function Draw(canvas: any, points: { Vector2 }?, thickness: number, show: boolean)
		local pieces = lines[canvas] or {}
		lines[canvas] = pieces
		local count = if points then #points - 1 else 0
		for i = 1, count do
			local from, to = (points :: { Vector2 })[i], (points :: { Vector2 })[i + 1]
			local a, b = o.ToCanvas(from.X, from.Y), o.ToCanvas(to.X, to.Y)
			local mid, d = (a + b) / 2, b - a
			local line = pieces[i]
			if not line then
				line = New("Frame", { Name = tostring(i), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = o.ZIndex, Parent = canvas[way.Folder] },
					{ New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
				pieces[i] = line
			end
			line.Position, line.Size = UDim2.fromOffset(mid.X, mid.Y), UDim2.fromOffset(d.Magnitude + thickness, thickness)
			line.Rotation, line.BackgroundColor3, line.Visible = math.deg(math.atan2(d.Y, d.X)), o.Colour(), show
			line.BackgroundTransparency = if i >= walk then WALK else 0
		end
		for i = count + 1, #pieces do pieces[i].Visible = false end
	end
	local function Show(points: { Vector2 }?)
		way.Points, way.Leg, walk = points, 1, math.huge
		if points and driving then
			walk = #points
			while walk > 1 and not MapWorld.OnRoad(MapMarkers.Grid, points[walk]) do walk -= 1 end
		end
		if maps then Draw(maps.Mini, points, 7 + o.Wide, false) end
	end


	function way.Attach(big: any, mini: any)
		maps = { Big = big, Mini = mini }
		for _, canvas in { big, mini } do
			New("Frame", { Name = way.Folder, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = o.ZIndex, Parent = canvas })
		end
		Show(way.Points)
	end


	function way.Look()
		if way.Big then way.Big:Destroy() end
		if way.Mini then way.Mini:Destroy() end
		way.Big, way.Mini = o.Badge(o.Colour(), o.Icon(), true, o.ZIndex + 60), o.Badge(o.Colour(), o.Icon(), false, o.ZIndex - 40)
		way.Big.Visible, way.Mini.Visible = way.At ~= nil, false
		way.Big.Parent, way.Mini.Parent = o.Big, o.Mini()
		if beam then beam.Color = o.Colour() end
		for _, pieces in lines do
			for _, line in pieces do line.BackgroundColor3 = o.Colour() end
		end
	end

	local function PlaceBeam()
		local at = way.At
		if not beam or not at then return end
		beamAt = os.clock()
		beam.CFrame = CFrame.new(at.X, (GroundAt(at) or 231.5) - BEAM_SINK + BEAM_HEIGHT / 2, at.Y) * CFrame.Angles(0, 0, math.rad(90))
	end
	RunService.RenderStepped:Connect(function()
		local at = way.At
		if not beam or not at then return end
		if os.clock() - beamAt > BEAM_EVERY then PlaceBeam() end
		local eye = workspace.CurrentCamera.CFrame.Position
		local away = (Vector2.new(eye.X, eye.Z) - at).Magnitude
		beam.Transparency = 1 - (1 - BEAM_CLEAR) * math.clamp((away - BEAM_GONE) / (BEAM_FULL - BEAM_GONE), 0, 1)
	end)

	function way.Reroute()
		local here, there = MapMarkers.Here(), way.At
		if not (there and here and MapMarkers.Grid) then return end
		token += 1
		local mine = token
		tried, searching, far = os.clock(), true, (Vector2.new(here.X, here.Z) - there).Magnitude
		local seated = Driving()
		if not way.Straight then o.Say("Routing") end
		task.spawn(function()
			local out = WayOut(here)
			local start = if out then Vector3.new(out[#out].X, 0, out[#out].Y) else here
			local points = MapWorld.FindPath(MapMarkers.Grid, start, Vector3.new(there.X, 0, there.Y), seated, function() return mine ~= token end)
			if out and points then points = table.move(points, 2, #points, #out + 1, out) end
			if mine ~= token then return end
			searching, driving = false, seated
			way.Straight = if points then nil else { Vector2.new(here.X, here.Z), there }
			Show(points)
			o.Say(if points then "" else "No road")
		end)
	end

	function way.Set(at: Vector2?, near: number?)
		way.At, reach, last = at, near or CLOSE, nil
		local from = MapMarkers.Here()
		way.Away = if at and from then (Vector2.new(from.X, from.Z) - at).Magnitude else 0
		way.Straight, searching = nil, false
		if o.Lead then
			MapMarkers.Was = nil
			if at then MapMarkers.Arrived = false end
		end
		token += 1
		Show(nil)
		if beam then beam:Destroy() beam = nil end
		if at then
			beam = New("Part", { Name = "WaypointBeacon", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
				CastShadow = false, Material = Enum.Material.Neon, Color = o.Colour(), Transparency = BEAM_CLEAR, Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(BEAM_HEIGHT, 1.6, 1.6), Parent = workspace.CurrentCamera })
			PlaceBeam()
		end
		if way.Big then way.Big.Visible = at ~= nil end
		o.Say("")
		o.Changed()
		way.Reroute()
	end

	function way.Move(to: Vector2)
		local was = MapMarkers.Was or way.At
		way.Set(to, reach)
		if o.Lead then MapMarkers.Was = was end
	end

	function way.DrawBig(zoom: number)
		if not maps then return end
		local points = way.Points
		if drawnRoute ~= points then
			drawnRoute, drawnLeg = points, 1
			Draw(maps.Big, points, way.Thick(zoom), true)
		end
		if points and drawnLeg ~= way.Leg then
			drawnLeg = way.Leg
			for i, line in lines[maps.Big] do line.Visible = i >= drawnLeg and i < #points end
		end
	end



	function way.Follow(here: Vector2, near: number)
		local at = way.At
		if not at then return end
		local straight = (here - at).Magnitude
		local function Arrive()
			if o.Lead then MapMarkers.Arrived = true end
			way.Set(nil)
		end

		local from = if last and (here - last).Magnitude < JUMP then last else here
		local went = here - from
		local t = if went.Magnitude > 0 then math.clamp((at - from):Dot(went) / went:Dot(went), 0, 1) else 0
		last = here
		if (from + went * t - at).Magnitude < reach then return Arrive() end
		way.Away = straight
		local due = os.clock() - tried > if not searching then RETRY elseif straight < far / 2 then SLOW else STUCK
		local points = way.Points
		if not points then
			if due then way.Reroute() end
			return
		end
		local best, leg, left = math.huge, 1, 0
		local off = {}
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local ab = b - a
			local t = if ab.Magnitude > 0 then math.clamp((here - a):Dot(ab) / ab:Dot(ab), 0, 1) else 0
			local d = (a + ab * t - here).Magnitude
			off[i] = d
			if d < best then best, leg, left = d, i, (1 - t) * ab.Magnitude end
		end
		for i = leg + 1, #points - 1 do left += (points[i + 1] - points[i]).Magnitude end

		if not o.Lead and left < THERE and best < THERE and straight < THERE_NEAR then return Arrive() end
		way.Leg, way.Away = leg, math.max(left, straight)
		if maps then
			for i, line in lines[maps.Mini] do line.Visible = i >= leg and i < #points and off[i] < near end
		end
		if due and (best > OFF_ROUTE or driving ~= Driving()) then way.Reroute() end
	end

	return way
end

return MapWay
