--!strict



local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CarDents = require(script.Parent.CarDents)

local CarHoles = {}

local METAL = "rbxassetid://107487732894543"
local GLASS = "rbxassetid://101858425951088"
local METAL_WIDE, GLASS_WIDE = 6, 13
local LASTS = 120

local LOOK = 0.4

local PROUD = CFrame.new(0.04, 0, 0)

type Hole = { Parts: { BasePart }, Rest: CFrame, From: CFrame, On: BasePart, Car: Instance, Dents: string, At: number, Corners: CarDents.Corners?, Asked: boolean? }
local holes: { Hole } = {}
local most = if UserInputService.TouchEnabled then 20 else 60
local running: RBXScriptConnection? = nil


function CarHoles.Car(part: Instance): Instance?
	local at: Instance? = part
	while at and at ~= workspace do
		local parent: Instance? = at.Parent
		if parent and parent.Name == "Spawned Cars" then return at end
		at = parent
	end
	return nil
end

local function Remove(index: number)
	for _, part in (table.remove(holes, index) :: Hole).Parts do part:Destroy() end
end


type Drawn = { At: number, Params: RaycastParams }
local drawn: { [Instance]: Drawn } = {}
local function Metal(car: Instance, at: Vector3, facing: Vector3): RaycastResult?
	local now = os.clock()
	local known = drawn[car]
	if not known or now - known.At > 5 then
		for other, had in drawn do if now - had.At > 5 then drawn[other] = nil end end
		local parts: { Instance } = {}
		for _, part in car:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then table.insert(parts, part) end
		end
		local params = RaycastParams.new()
		params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Include, parts
		known = { At = now, Params = params }
		drawn[car] = known
	end
	return workspace:Raycast(at + facing * 1.5, -facing * 4, known.Params)
end


local function Settle(hole: Hole, dents: string)
	hole.Dents = dents
	local on, rest, corners = hole.On.CFrame, hole.Rest, hole.Corners
	local cage = CarDents.CageOf(hole.Car, hole.On)
	if cage then
		task.spawn(function()
			local ok, to = pcall(cage.GetDeformedCFrameAsync, cage, rest)
			if ok and hole.Dents == dents then hole.From = to * PROUD end
		end)
		return
	end
	if not corners then
		hole.From = rest - rest.Position + on:PointToObjectSpace(CarDents.Moved(hole.Car, { on * rest.Position })[1])
		return
	end
	local before = {}
	for i, at in corners.At do before[i] = on * at end
	local now = CarDents.Moved(hole.Car, before)
	local share = corners.Share
	local flat = (now[2] - now[1]):Cross(now[3] - now[1])
	if flat.Magnitude < 1e-6 then return end
	local out = on:VectorToWorldSpace(rest.XVector)
	if (before[2] - before[1]):Cross(before[3] - before[1]):Dot(out) < 0 then flat = -flat end
	local at = now[1] * share.X + now[2] * share.Y + now[3] * share.Z
	hole.From = on:ToObjectSpace(CFrame.lookAlong(at, flat.Unit) * CFrame.Angles(0, math.pi / 2, 0)) * PROUD
end


local function Ask(on: BasePart)
	local these: { Hole }, spots: { Vector3 } = {}, {}
	for _, hole in holes do
		if hole.On ~= on or hole.Asked then continue end
		hole.Asked = true
		table.insert(these, hole)
		table.insert(spots, hole.Rest.Position)
	end
	if #these == 0 or not on:IsA("MeshPart") or not CarDents.Ours(on) then return end
	task.spawn(function()
		local ok, found = pcall(CarDents.Corners, on, spots)
		if not ok then return end
		for i, hole in these do
			hole.Corners = found[i]
			if hole.Dents ~= "" and hole.On:IsDescendantOf(workspace) then Settle(hole, hole.Dents) end
		end
	end)
end

local looked = 0
local function Follow()
	local now = os.clock()
	local look = now - looked > LOOK
	if look then looked = now end
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for index = #holes, 1, -1 do
		local hole = holes[index]
		if now - hole.At > LASTS or not hole.On:IsDescendantOf(workspace) then
			Remove(index)
			continue
		end
		if look then
			local _, dents = CarDents.Moved(hole.Car, {})
			if dents == "" and hole.Dents ~= "" then
				Remove(index)
				continue
			elseif dents ~= hole.Dents then
				Settle(hole, dents)
			end
			if dents ~= "" and not hole.Asked then Ask(hole.On) end
		end
		local place = hole.On.CFrame * hole.From
		for _, part in hole.Parts do
			table.insert(parts, part)
			table.insert(places, place)
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged) end
	if #holes == 0 and running then
		running:Disconnect()
		running = nil
	end
end



type Doubt = { Hole: Hole, Pane: MeshPart, At: Vector3, Out: Vector3, Wide: number }
local doubts: { Doubt } = {}
local BEHIND = 0.45
local NEAR = 0.12

local function Glaze(doubt: Doubt, corners: CarDents.Corners)
	local hole, pane, share = doubt.Hole, doubt.Pane, corners.Share
	local a, b, c = corners.At[1], corners.At[2], corners.At[3]
	local at = a * share.X + b * share.Y + c * share.Z
	local flat = (b - a):Cross(c - a)
	if not ((at - doubt.At).Magnitude < NEAR) or flat.Magnitude < 1e-6 then return end
	if flat:Dot(doubt.Out) < 0 then flat = -flat end
	hole.On, hole.Corners, hole.Asked, hole.Dents = pane, corners, true, ""
	hole.Rest = CFrame.lookAlong(at, flat.Unit) * CFrame.Angles(0, math.pi / 2, 0)
	hole.From = hole.Rest
	for _, part in hole.Parts do
		part.Size = Vector3.new(0.03, doubt.Wide, doubt.Wide)
		local picture = part:FindFirstChildOfClass("Texture") :: Texture
		picture.Texture, picture.OffsetStudsU, picture.OffsetStudsV = GLASS, 0, 0
		picture.StudsPerTileU, picture.StudsPerTileV = doubt.Wide, doubt.Wide
	end
	looked = 0
end

local function AskPanes()
	local all = doubts
	doubts = {}
	local byPane: { [MeshPart]: { Doubt } } = {}
	for _, doubt in all do
		byPane[doubt.Pane] = byPane[doubt.Pane] or {}
		table.insert(byPane[doubt.Pane], doubt)
	end
	for pane, these in byPane do
		local spots = {}
		for i, doubt in these do spots[i] = doubt.At end
		local ok, found = pcall(CarDents.Corners, pane, spots)
		if not ok then continue end
		for i, doubt in these do
			if doubt.Hole.Parts[1].Parent and pane:IsDescendantOf(workspace) then Glaze(doubt, found[i]) end
		end
	end
end

local function Doubted(hole: Hole, car: Instance, at: Vector3, out: Vector3, wide: number)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local panes: { Instance } = {}
	for _, part in drawn[car].Params.FilterDescendantsInstances do
		if part:IsA("MeshPart") and part.Material == Enum.Material.Glass then table.insert(panes, part) end
	end
	if #panes == 0 then return end
	params.FilterDescendantsInstances = panes
	local met = workspace:Raycast(at + out * 0.05, -out * BEHIND, params)
	local pane = met and met.Instance :: MeshPart
	if not met or not pane or not CarDents.Ours(pane) then return end
	if #doubts == 0 then task.delay(0.12, AskPanes) end
	table.insert(doubts, { Hole = hole, Pane = pane, At = pane.CFrame:PointToObjectSpace(met.Position), Out = pane.CFrame:VectorToObjectSpace(out), Wide = wide })
end


function CarHoles.Add(car: Instance, at: Vector3, facing: Vector3, width: number, folder: Instance)
	local met = Metal(car, at, facing)
	if not met then return end
	local on = met.Instance :: BasePart
	if #holes >= most then Remove(1) end
	local face = CFrame.lookAt(met.Position, met.Position + met.Normal) * CFrame.Angles(0, math.pi / 2, 0)
	local glass = on.Material == Enum.Material.Glass or string.find(string.lower(on.Name), "glass") ~= nil
	face *= CFrame.Angles(math.random(0, 3) * math.pi / 2, 0, 0)
	local wide = width * (if glass then GLASS_WIDE else METAL_WIDE)
	local part = Instance.new("Part")
	part.Name, part.Transparency = "CarHole", 1
	part.Size = Vector3.new(0.03, wide, wide)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.CFrame = face
	local picture = Instance.new("Texture")
	picture.Face, picture.Texture = Enum.NormalId.Right, if glass then GLASS else METAL
	local tile = if glass then wide else wide * 2
	picture.StudsPerTileU, picture.StudsPerTileV = tile, tile
	if not glass then picture.OffsetStudsU, picture.OffsetStudsV = math.random(0, 1) * wide, math.random(0, 1) * wide end
	picture.Parent = part
	part.Parent = folder
	local rest = on.CFrame:ToObjectSpace(face)
	local hole: Hole = { Parts = { part }, Rest = rest, From = rest, On = on, Car = car, Dents = "", At = os.clock() }
	table.insert(holes, hole)
	if not glass then Doubted(hole, car, met.Position, met.Normal, width * GLASS_WIDE) end
	looked = 0
	running = running or RunService.RenderStepped:Connect(Follow)
end

return CarHoles
