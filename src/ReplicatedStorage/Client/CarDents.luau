

















local AssetService = game:GetService("AssetService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent
local CarNet = require(Client:WaitForChild("CarNet"))
local CarSense = require(Client:WaitForChild("CarSense"))
local DentRules = require(Client:WaitForChild("DentRules"))
local EngineBay = require(Client:WaitForChild("EngineBay"))

local CarDents = {}
CarDents.WorkedAt = -math.huge
CarDents.Coats = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any

local BUDGET = { Full = 6, Low = 3 }
local RANGE = { Full = 170, Low = 80 }
local STAY = 1.25
local LOOK_EVERY = 0.35
local SEEN = 0.035
local SLICE, SOON = 0.003, 0.008
local LOADED = 8
local WAIT = 90
local AGAIN = 20
local OWN_FOR = 2.5
local OVER = 0.12
local READY = 12
local MEND = { 0.6, 0.25 }
local WHEEL_NAMES = { FL = true, FR = true, RL = true, RR = true }
local CRAZED, BROKEN = 0.28, 1.5
local COPIED = { Color = true, Material = true, MaterialVariant = true, Reflectance = true, Transparency = true, TextureID = true, CastShadow = true }

local GAIN, JAG = Vector3.new(1.25, 1.1, 1.15), 0.45
type Cage = { At: CFrame, Scale: number }
type Stand = { Part: BasePart, Copy: BasePart, Weld: Weld, Look: RBXScriptConnection, Cage: any, Ready: boolean? }
type Piece = { Part: MeshPart, Frame: CFrame, Low: Vector3, High: Vector3, Cage: Cage?, Stand: Stand? }
type Loose = { Part: BasePart, Frame: CFrame, Middle: CFrame, Size: Vector3, Stand: Stand? }
type Pane = { Part: BasePart, Low: Vector3, High: Vector3, State: number }
type Bent = {
	Car: Model, Root: BasePart, Body: DentRules.Body, Text: string, Pieces: { Piece }, Loose: { Loose }, Panes: { Pane },
	Links: { RBXScriptConnection }, Run: number, Shown: boolean, Drawn: boolean, Busy: boolean, Guess: boolean?, Net: any, Bay: { BasePart }?,
}

local bent: { [Model]: Bent } = {}
local own: { [Model]: { At: number, Text: string, Was: string } } = {}
local failed: { [Model]: number } = {}
local knownAt: { [Model]: number } = {}
local seenBefore: { [Model]: string } = {}
local warned = false

local function Problem(what: any)
	if warned then return end
	warned = true
	warn("[CarDents] Can't bend cars here: " .. tostring(what))
end



local cages: { [string]: { Cage } } = {}
local ours: { [string]: boolean } = {}
local known = false
local function Known(): boolean
	if known then return true end
	local holder = ReplicatedStorage:FindFirstChild("CarCages")
	local list = holder and holder:GetAttribute("Ours")
	if not holder or type(list) ~= "string" then
		Problem("there is no ReplicatedStorage.CarCages in the place")
		return false
	end
	for id in list:gmatch("%d+") do ours[id] = true end
	for _, target in holder:GetChildren() do
		local at, scale = target:GetAttribute("At"), target:GetAttribute("Scale")
		if not at or not scale then continue end
		cages[target.Name] = cages[target.Name] or {}
		table.insert(cages[target.Name], { At = at :: CFrame, Scale = scale :: number })
	end
	known = true
	return true
end

local function IdOf(part: MeshPart): string
	return part.MeshId:match("%d+") or ""
end
local function CageFor(part: MeshPart, frame: CFrame): Cage?
	for _, cage in cages[IdOf(part)] or {} do
		local off = cage.At:ToObjectSpace(frame)
		if off.Position.Magnitude < 0.12 and off.LookVector.Z < -0.999 and off.UpVector.Y > 0.999 then return cage end
	end
	return nil
end



local frameBegan, frames = 0, 0
RunService.Heartbeat:Connect(function() frames += 1 end)
local lastFrame = -1
local hurry: Bent? = nil
local function Share(): number

	local yours = next(own) ~= nil or (hurry ~= nil and hurry.Guess and hurry.Busy and bent[hurry.Car] == hurry)
	return if yours then SOON else SLICE
end

local function Breathe()
	while true do
		if lastFrame ~= frames then
			lastFrame, frameBegan = frames, os.clock()
			CarDents.WorkedAt = frameBegan
			return
		elseif os.clock() - frameBegan <= Share() then
			return
		end
		RunService.Heartbeat:Wait()
	end
end

local open = 0
local function Load(id: string): any
	local began = os.clock()
	local most = LOADED
	while true do
		while open >= most do
			RunService.Heartbeat:Wait()
			if os.clock() - began > WAIT then error("too many meshes at once") end
		end
		open += 1
		local ok, mesh = pcall(function() return (AssetService :: any):CreateEditableMeshAsync((Content :: any).fromAssetId(tonumber(id))) end)
		if ok and mesh then return mesh end
		open -= 1
		if not ok or open == 0 then error(if ok then "no memory for a mesh" else mesh) end
		most = open
	end
end


local function Shape(mesh: any, ids: { number }, points: { Vector3 }, Move: (Vector3) -> Vector3, lit: boolean)
	local places, which = table.create(#ids), {}
	for i, at in points do
		places[i] = Move(at)
		if places[i] ~= at then table.insert(which, ids[i]) end
		if i % 64 == 0 then Breathe() end
	end
	mesh:BatchSetValues(ids, places)
	if #which == 0 or not lit then return end

	local normals, seen = {}, {}
	local count = 0
	for _, list in mesh:BatchGetVertexAttributes(Enum.MeshAttribute.Normal, which) do
		count += 1
		if count % 64 == 0 then Breathe() end
		for _, normal in list do
			if seen[normal] then continue end
			seen[normal] = true
			table.insert(normals, normal)
		end
	end
	mesh:BatchSetValues(normals, nil)
end


local function Bake(id: string, Move: (Vector3) -> Vector3, Lay: ((Vector3) -> Vector2)?): any
	local mesh = Load(id)
	local ok, content = pcall(function()
		local ids = mesh:GetVertices()
		local points = mesh:BatchGetValues(ids)
		if Lay then

			local uvs, places = {}, {}
			for i, list in mesh:BatchGetVertexAttributes(Enum.MeshAttribute.UV, ids) do
				local place = Lay(points[i])
				for _, uv in list do
					table.insert(uvs, uv)
					table.insert(places, place)
				end
				if i % 64 == 0 then Breathe() end
			end
			mesh:BatchSetValues(uvs, places)
		end
		Shape(mesh, ids, points, Move, true)
		local result, made = (AssetService :: any):CreateDataModelContentAsync((Content :: any).fromObject(mesh))
		if result ~= Enum.CreateContentResult.Success then error(tostring(result)) end
		return made
	end)
	mesh:Destroy()
	open -= 1
	return if ok then content else error(content)
end



local folder: Folder? = nil
local function Folder(): Folder
	if folder and folder.Parent then return folder end
	local new = Instance.new("Folder")
	new.Name, new.Parent = "CarDents", Workspace
	folder = new
	return new
end

local function Match(stand: Stand, what: string)
	(stand.Copy :: any)[what] = (stand.Part :: any)[what]
	if what ~= "Color" then return end
	local from, to = stand.Part:FindFirstChildOfClass("SurfaceAppearance"), stand.Copy:FindFirstChildOfClass("SurfaceAppearance")
	if from and to then to.Color = from.Color end
end

local function StandIn(part: BasePart, root: BasePart, at: CFrame): Stand
	local copy = part:Clone()
	for _, child in copy:GetDescendants() do
		if not (child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("WrapTextureTransfer")) then child:Destroy() end
	end
	copy.Name, copy.Anchored, copy.Massless, copy.RootPriority = "Dent", false, true, -127
	copy.CanCollide, copy.CanTouch, copy.CanQuery = false, false, false
	copy.LocalTransparencyModifier = 0
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0, weld.Parent = root, copy, at, copy
	copy.CFrame = root.CFrame * at
	local stand = { Part = part, Copy = copy, Weld = weld } :: any
	stand.Look = part.Changed:Connect(function(what)
		if not COPIED[what] then return end
		local broken = copy:GetAttribute("Broken")
		if not broken or (what == "Transparency" and part.Transparency > math.max(broken :: any, 0.8)) then Match(stand, what) end
	end)
	return stand
end


local function SeeThrough(car: Model, part: BasePart): boolean
	return part:GetAttribute("Gone") == true or car:GetAttribute("SeeOut") == true and part:GetAttribute("Glass") == true
end
local function Hide(car: Model, stand: Stand)
	if stand.Part.LocalTransparencyModifier ~= 1 then stand.Part.LocalTransparencyModifier = 1 end
	local clear = if SeeThrough(car, stand.Part) then 1 else 0
	if stand.Copy.LocalTransparencyModifier ~= clear then stand.Copy.LocalTransparencyModifier = clear end
end
local function PutBack(car: Model, item: { Stand: Stand? })
	local stand = item.Stand
	if not stand then return end
	item.Stand = nil
	stand.Look:Disconnect()
	stand.Copy:Destroy()
	stand.Part.LocalTransparencyModifier = if SeeThrough(car, stand.Part) then 1 else 0
end



local function Reach(frame: CFrame, size: Vector3): Vector3
	local half = size / 2
	return frame.XVector:Abs() * half.X + frame.YVector:Abs() * half.Y + frame.ZVector:Abs() * half.Z
end


function CarDents.Root(car: Model): BasePart?
	local rig = car:FindFirstChild("Car Rig")
	local root = if rig then rig:FindFirstChild("Chassis") else car.PrimaryPart
	return if root and root:IsA("BasePart") then root else nil
end

local function Wheels(car: Model, root: BasePart, bike: boolean): { DentRules.Wheel }
	local rig = car:FindFirstChild("Car Rig")
	local hubs = rig and rig:FindFirstChild("Wheels")
	local wheels, out = {}, 0
	for _, name in if hubs then { "WheelFL", "WheelFR", "WheelRL", "WheelRR" } else {} do
		local hub = (hubs :: Instance):FindFirstChild(name)
		hub = hub and hub:FindFirstChild("Wheel")
		if not hub or not hub:IsA("BasePart") then continue end
		local at = root.CFrame:PointToObjectSpace(hub.Position)
		if not (at.Magnitude < 40) then continue end
		out = math.max(out, math.abs(at.X))
		table.insert(wheels, { At = at, Radius = hub.Size.Y / 2, Wide = if bike then 0.3 else 0.62 })
	end
	for _, wheel in wheels do
		wheel.At = Vector3.new(if bike then 0 else math.sign(wheel.At.X) * out, wheel.At.Y, wheel.At.Z)
	end
	return wheels
end


local function Measure(car: Model, root: BasePart): (DentRules.Body?, { Piece }, { Loose }, { Pane })
	local pieces: { Piece }, loose: { Loose }, panes: { Pane } = {}, {}, {}
	local far = Vector3.one * math.huge
	local low, high, glassLow, glassHigh = far, -far, far, -far
	local bike = car:GetAttribute("Bike") == true
	local function Look(part: Instance, middle: CFrame?)
		if not part:IsA("BasePart") or part.Transparency >= 1 or part.Name == "Hull" or part:IsA("Seat") or part:IsA("VehicleSeat") then return end
		local frame = root.CFrame:ToObjectSpace(part.CFrame)
		if not (frame.Position.Magnitude < 40) then return end
		local reach = Reach(frame, part.Size)
		local from, to = frame.Position - reach, frame.Position + reach
		local cage = if part:IsA("MeshPart") and not middle then CageFor(part, frame) else nil
		if cage or (part:IsA("MeshPart") and not middle and ours[IdOf(part)]) then
			table.insert(pieces, { Part = part :: MeshPart, Frame = frame, Low = from, High = to, Cage = cage })
		else
			table.insert(loose, { Part = part, Frame = frame, Middle = middle or frame, Size = part.Size })
		end
		if middle then return end
		low, high = low:Min(from), high:Max(to)

		if (part:GetAttribute("Glass") or part.Material == Enum.Material.Glass) and to.Y - from.Y > 0.9 and not part.Name:lower():find("light") then
			table.insert(panes, { Part = part, Low = from, High = to, State = 0 })
			glassLow, glassHigh = glassLow:Min(from), glassHigh:Max(to)
		end
	end
	local body = car:FindFirstChild("Model")
	local wheels = body and body:FindFirstChild("Wheels")
	for _, part in if body then body:GetDescendants() else car:GetChildren() do
		if (wheels and part:IsDescendantOf(wheels)) or WHEEL_NAMES[part.Name] then continue end
		Look(part)
	end
	for _, extra in if body then car:GetChildren() else {} do
		if extra == body or extra.Name == "Car Rig" or not (extra:IsA("Model") or extra:IsA("Folder")) then continue end

		local lumps: { { Low: Vector3, High: Vector3, Parts: { BasePart } } } = {}
		for _, part in extra:GetDescendants() do
			if not part:IsA("BasePart") or part.Transparency >= 1 then continue end
			local frame = root.CFrame:ToObjectSpace(part.CFrame)
			if not (frame.Position.Magnitude < 40) then continue end
			local reach = Reach(frame, part.Size) + Vector3.one * 0.05
			local lump = { Low = frame.Position - reach, High = frame.Position + reach, Parts = { part } }
			for i = #lumps, 1, -1 do
				local other = lumps[i]
				local over = lump.High:Min(other.High) - lump.Low:Max(other.Low)
				if math.min(over.X, over.Y, over.Z) < 0 then continue end
				lump.Low, lump.High = lump.Low:Min(other.Low), lump.High:Max(other.High)
				table.move(other.Parts, 1, #other.Parts, #lump.Parts + 1, lump.Parts)
				table.remove(lumps, i)
			end
			table.insert(lumps, lump)
		end
		for _, lump in lumps do
			local middle = CFrame.new((lump.Low.X + lump.High.X) / 2, lump.Low.Y, (lump.Low.Z + lump.High.Z) / 2)
			for _, part in lump.Parts do Look(part, middle) end
		end
	end
	if low.X > high.X then return nil, pieces, loose, panes end
	return {
		Low = low, High = high, Wheels = Wheels(car, root, bike),
		Cabin = if not bike and glassLow.X < glassHigh.X then { Low = glassLow, High = glassHigh } else nil,
	}, pieces, loose, panes
end


local function Carried(body: DentRules.Body, hits: { DentRules.Hit }, at: CFrame, size: Vector3): CFrame
	local arm = math.clamp(math.max(size.X, size.Y, size.Z) / 2, 0.25, 1.5)
	local middle = DentRules.Move(body, hits, at.Position)
	local right = DentRules.Move(body, hits, at * Vector3.new(arm, 0, 0)) - DentRules.Move(body, hits, at * Vector3.new(-arm, 0, 0))
	local up = DentRules.Move(body, hits, at * Vector3.new(0, arm, 0)) - DentRules.Move(body, hits, at * Vector3.new(0, -arm, 0))
	local to = if right.Magnitude > 0.05 and right:Cross(up).Magnitude > 0.01
		then CFrame.fromMatrix(middle, right.Unit, right:Cross(up):Cross(right).Unit) else at.Rotation + middle
	if body.Cabin then return to end

	return at:Lerp(to - Vector3.yAxis * math.max(to.Y - at.Y, 0), 0.5)
end



local SHARD = Color3.fromRGB(196, 208, 214)


local CRACKED = "CrackedGlass"
if not game:GetService("MaterialService"):FindFirstChild(CRACKED) then warn("[CarDents] no CrackedGlass in MaterialService") end
local function Shatter(part: BasePart, at: Vector3)
	local spot = Instance.new("Attachment")
	spot.WorldPosition = at
	spot.Parent = Workspace.Terrain
	local shards = Instance.new("ParticleEmitter")
	shards.Texture, shards.Enabled = "rbxasset://textures/particles/sparkles_main.dds", false
	shards.Color, shards.LightInfluence = ColorSequence.new(SHARD), 1
	shards.Lifetime, shards.Speed = NumberRange.new(0.4, 0.9), NumberRange.new(5, 16)
	shards.Size, shards.SpreadAngle = NumberSequence.new(0.22, 0.05), Vector2.new(180, 180)
	shards.Acceleration, shards.Rotation, shards.RotSpeed = Vector3.new(0, -45, 0), NumberRange.new(0, 360), NumberRange.new(-400, 400)
	shards.Parent = spot
	shards:Emit(36)
	task.delay(1.2, spot.Destroy, spot)
end


local function PaneState(pane: Pane, hits: { DentRules.Hit }): (number, Vector3)
	local hard, where = 0, Vector3.zero
	for _, hit in hits do
		local at = hit.At + hit.Way * hit.Deep
		local near = at:Max(pane.Low):Min(pane.High)
		local felt = hit.Deep - (at - near).Magnitude * 0.42
		if felt > hard then hard, where = felt, near end
	end

	return if hard >= BROKEN and pane.High.Z - pane.Low.Z < 6 then 2 elseif hard >= CRAZED then 1 else 0, where
end


local function Guessed(b: Bent, text: string): boolean
	if not b.Guess or not b.Drawn then return false end
	local was, now = DentRules.Unpack(b.Text), DentRules.Unpack(text)
	if not DentRules.Alike(was, now) then return false end
	for _, pane in b.Panes do
		if PaneState(pane, was) ~= PaneState(pane, now) then return false end
	end
	return true
end

local function Break(stand: Stand, state: number)
	local copy = stand.Copy
	if state == 0 then
		copy:SetAttribute("Broken", nil)
		for what in COPIED do Match(stand, what) end
		return
	end

	local solid = stand.Part.Transparency < 0.05
	copy:SetAttribute("Broken", stand.Part.Transparency)
	copy.Reflectance = 0
	local grime = copy:FindFirstChild("Grime")
	if grime then grime:Destroy() end
	if state == 1 then
		copy.Material, copy.MaterialVariant, copy.Color, copy.Transparency = Enum.Material.SmoothPlastic, CRACKED, Color3.fromRGB(215, 222, 226), if solid then 0 else 0.25
	else
		copy.Material, copy.MaterialVariant, copy.Color, copy.Transparency = Enum.Material.SmoothPlastic, "", Color3.fromRGB(4, 4, 5), if solid then 0 else 1
	end
end



local function Low(): boolean
	return CarSense.Quality() < 1
end

local function ClearBay(b: Bent)
	for _, part in b.Bay or {} do part:Destroy() end
	b.Bay = nil
end

local function Drop(b: Bent)
	b.Run += 1
	ClearBay(b)
	if bent[b.Car] == b then bent[b.Car] = nil end
	for _, link in b.Links do link:Disconnect() end
	for _, piece in b.Pieces do PutBack(b.Car, piece) end
	for _, item in b.Loose do PutBack(b.Car, item) end
	if b.Net then task.delay(3, function() b.Net.Mesh:Destroy() end) end
end

local function HideAll(b: Bent)
	if not b.Shown then return end
	for _, piece in b.Pieces do if piece.Stand then Hide(b.Car, piece.Stand) end end
	for _, item in b.Loose do if item.Stand then Hide(b.Car, item.Stand) end end
end


function CarDents.Copies(car: any): { Instance }?
	local b = bent[car]
	if not b then return nil end
	local copies: { Instance } = {}
	for _, piece in b.Pieces do if piece.Stand then table.insert(copies, piece.Stand.Copy) end end
	for _, item in b.Loose do if item.Stand then table.insert(copies, item.Stand.Copy) end end
	for _, part in b.Bay or {} do table.insert(copies, part) end
	return copies
end


function CarDents.Moved(car: any, spots: { Vector3 }): ({ Vector3 }, string)
	local b = bent[car]
	if not b or not b.Shown then return spots, "" end
	local frame, hits = b.Root.CFrame, DentRules.Unpack(b.Text)
	local moved = {}
	for i, at in spots do moved[i] = frame:PointToWorldSpace(DentRules.Move(b.Body, hits, frame:PointToObjectSpace(at))) end
	return moved, b.Text
end


function CarDents.CageOf(car: any, part: BasePart): any
	local b = bent[car]
	for _, piece in if b and b.Shown then b.Pieces else {} do
		if piece.Part == part then return piece.Stand and piece.Stand.Cage end
	end
	return nil
end



export type Corners = { At: { Vector3 }, Share: Vector3 }
function CarDents.Corners(part: MeshPart, spots: { Vector3 }): { Corners }
	local mesh = Load(IdOf(part))
	local scale = part.Size / part.MeshSize
	local ok, list = pcall(function()
		local found = {}
		for i, at in spots do
			local face, _, share = mesh:FindClosestPointOnSurface(at / scale)
			local corners = {}
			for k, id in mesh:GetFaceVertices(face) do corners[k] = mesh:GetPosition(id) * scale end
			found[i] = { At = corners, Share = share }
			Breathe()
		end
		return found
	end)
	mesh:Destroy()
	open -= 1
	return if ok then list else error(list)
end

local function Begin(car: Model): Bent?
	local root = CarDents.Root(car)
	if not root or not Known() then return nil end
	local body, pieces, loose, panes = Measure(car, root)
	if not body then return nil end
	local b: Bent = { Car = car, Root = root, Body = body, Text = "", Pieces = pieces, Loose = loose, Panes = panes, Links = {}, Run = 0, Shown = false, Drawn = false, Busy = false }

	local function Changed(part: Instance)
		if part:IsA("BasePart") and bent[car] == b then task.defer(function() if bent[car] == b then Drop(b) end end) end
	end
	table.insert(b.Links, car.DescendantAdded:Connect(Changed))
	table.insert(b.Links, car.DescendantRemoving:Connect(Changed))
	table.insert(b.Links, car:GetAttributeChangedSignal("SeeOut"):Connect(function() HideAll(b) end))
	bent[car] = b
	return b
end


local function Reaches(b: Bent, hits: { DentRules.Hit }, piece: Piece): boolean
	local size = piece.High - piece.Low
	local nx, ny, nz = math.ceil(size.X) + 1, math.ceil(size.Y) + 1, math.ceil(size.Z) + 1
	for x = 0, nx do
		for y = 0, ny do
			for z = 0, nz do
				local p = piece.Low + size * Vector3.new(x / nx, y / ny, z / nz)
				if (DentRules.Move(b.Body, hits, p) - p).Magnitude > SEEN then return true end
			end
		end
		Breathe()
	end
	return false
end

local function BakePiece(b: Bent, hits: { DentRules.Hit }, piece: Piece): MeshPart
	local frame, scale = piece.Frame, piece.Part.Size / piece.Part.MeshSize
	local net = if piece.Part:GetAttribute("Paint") and piece.Part.TextureID == "" then CarNet.Plan(b.Body, 1) else nil
	local content = Bake(IdOf(piece.Part), function(at)
		local p = frame * (at * scale)
		local to = DentRules.Move(b.Body, hits, p)
		return if (to - p).Magnitude > 0.004 then frame:PointToObjectSpace(to) / scale else at
	end, if net then function(at) return CarNet.Place(net, frame * (at * scale)) end else nil)
	return (AssetService :: any):CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
end

local function BendCage(b: Bent, hits: { DentRules.Hit }, cage: Cage)
	local rest = CarNet.Plan(b.Body, cage.Scale)
	if not b.Net then
		local mesh = CarNet.Make(rest, Breathe)

		if b.Net or bent[b.Car] ~= b then mesh:Destroy() else b.Net = { Rest = rest, Mesh = mesh } end
	end
	if not b.Net then return end
	Shape(b.Net.Mesh, rest.Ids, rest.Points, function(at)
		local p = rest.Middle + at * rest.Scale
		local by = DentRules.Coarse(b.Body, p, DentRules.Move(b.Body, hits, p) - p, GAIN, JAG)
		return if by.Magnitude > 0.004 then at + by / rest.Scale else at
	end, false)
end


local function WaitFor(b: Bent, stands: { Stand })
	local run = b.Run
	local left, began = #stands, os.clock()
	for _, stand in stands do
		local deformer = stand.Cage
		task.spawn(function()
			repeat
				local ok = pcall(deformer.GetDeformedCFrameAsync, deformer, CFrame.identity)
				if not ok then task.wait(0.1) end
				stand.Ready = ok
			until ok or b.Run ~= run or os.clock() - began > READY
			left -= 1
		end)
	end
	while left > 0 and b.Run == run and os.clock() - began < READY do RunService.Heartbeat:Wait() end
	if b.Run == run and os.clock() - began >= READY then error("a cage didn't load") end
end



local function Render(b: Bent, hits: { DentRules.Hit }, glass: { [BasePart]: number }): boolean
	local run = b.Run
	local made: { [Piece]: any }, left, problem = {}, 1, nil :: any
	local caged = false
	local function Do(what: () -> ())
		left += 1
		task.spawn(function()
			local ok, err = pcall(what)
			if not ok then problem = err end
			left -= 1
		end)
	end
	local needed: { [Piece]: boolean } = {}
	for _, piece in b.Pieces do
		if (glass[piece.Part] or 0) > 0 or Reaches(b, hits, piece) then needed[piece] = true end
	end
	if b.Run ~= run then return false end
	for piece in needed do
		local cage = piece.Cage
		if not cage then
			Do(function() made[piece] = BakePiece(b, hits, piece) end)
		elseif not caged then
			caged = true
			Do(function() BendCage(b, hits, cage) end)
		end
	end
	left -= 1
	while left > 0 do RunService.Heartbeat:Wait() end
	if b.Run ~= run then return false end
	if problem then error(problem) end
	local new: { Stand }, count = {}, 0
	for _, piece in b.Pieces do
		if not needed[piece] then
			PutBack(b.Car, piece)
			continue
		end
		local stand = piece.Stand
		if not stand or not piece.Cage then
			if stand then
				stand.Look:Disconnect()
				Debris:AddItem(stand.Copy, OVER)
			end
			stand = StandIn(piece.Part, b.Root, piece.Frame)
			piece.Stand = stand
			local copy = stand.Copy :: MeshPart
			if piece.Cage then
				if not copy:FindFirstChildOfClass("WrapTarget") and not CarNet.Wrap(copy, b.Net.Rest, piece.Frame) then error("no cage in the place for a mesh of " .. b.Car.Name) end
				local deformer = Instance.new("WrapDeformer") :: any
				copy.Size = copy.MeshSize * piece.Cage.Scale
				deformer:SetCageMeshContent((Content :: any).fromObject(b.Net.Mesh), CarNet.Origin(b.Net.Rest, piece.Frame))
				deformer.Parent = copy
				stand.Cage = deformer
			else
				local mesh = made[piece] :: MeshPart
				copy:ApplyMesh(mesh)
				copy.Size = mesh.MeshSize * (piece.Part.Size / piece.Part.MeshSize)
				if piece.Part.TextureID ~= "" then copy.TextureID = piece.Part.TextureID end
			end
			local grime = copy:FindFirstChild("Grime")
			if grime and grime:IsA("Decal") then
				if piece.Cage then CarNet.Follow(copy, grime) else grime:Destroy() end
			end
			if not piece.Cage and CarDents.Coats[piece.Part] then (copy :: any).TextureContent = CarDents.Coats[piece.Part] end
			copy.Parent = Folder()
			if stand.Cage then
				count += 1
				if count % 3 == 0 then RunService.Heartbeat:Wait() end
				if b.Run ~= run then return false end
			end
		end
		if stand.Cage and not stand.Ready then table.insert(new, stand) end
		local broken = glass[piece.Part] or 0
		if broken > 0 or stand.Copy:GetAttribute("Broken") then Break(stand, broken) end
	end
	for _, item in b.Loose do
		local to = Carried(b.Body, hits, item.Middle, item.Size)
		if (to.Position - item.Middle.Position).Magnitude < SEEN and to.UpVector:Dot(item.Middle.UpVector) > 0.9995 then
			PutBack(b.Car, item)
			continue
		end
		local at = to * item.Middle:ToObjectSpace(item.Frame)
		local stand = item.Stand
		if not stand then
			stand = StandIn(item.Part, b.Root, at)
			item.Stand = stand
			stand.Copy.Parent = Folder()
		end
		stand.Weld.C0 = at
	end
	ClearBay(b)
	b.Bay = EngineBay.Fit(b.Root, b.Body, hits, Folder())
	if #new > 0 then WaitFor(b, new) end
	task.wait(OVER)
	if b.Run ~= run then return false end
	b.Shown = true
	HideAll(b)
	return true
end


local function Bend(b: Bent, text: string, fresh: boolean)
	b.Run += 1
	b.Text, b.Drawn = text, false
	local hits = DentRules.Unpack(text)
	local glass: { [BasePart]: number } = {}
	for _, pane in if b.Car:GetAttribute("Bike") then {} else b.Panes do
		local state, where = PaneState(pane, hits)
		if state == 2 and pane.State < 2 and fresh then Shatter(pane.Part, b.Root.CFrame * where) end
		pane.State = state
		glass[pane.Part] = state
	end
	b.Busy = true
	if Render(b, hits, glass) then b.Drawn = true end
	b.Busy = false
end


local function Mend(b: Bent, slowly: boolean)
	b.Run += 1
	if not slowly then return Drop(b) end
	local hits = DentRules.Unpack(b.Text)
	b.Text = ""
	task.spawn(function()
		for _, share in MEND do
			local less = {}
			for i, hit in hits do
				less[i] = table.clone(hit)
				less[i].Deep = hit.Deep * share
			end
			local ok, done = pcall(Render, b, less, {})
			if not ok then break end
			if not done then return end
		end
		Drop(b)
	end)
end



local Folders: { Instance } = {}
local places: { [Instance]: boolean } = {}
function CarDents.Watch(place: Instance)
	if places[place] then return end
	places[place] = true
	table.insert(Folders, place)
	place.ChildRemoved:Connect(function(car: any)
		if car:HasTag("Fading") then task.wait(1) end
		if bent[car] then Drop(bent[car]) end
		own[car], failed[car], knownAt[car], seenBefore[car] = nil, nil, nil, nil
	end)
end

local function TextOf(car: Model): string
	local text = car:GetAttribute("Dents")
	text = if type(text) == "string" then text else ""
	local mine = own[car]
	if not mine then return text end
	if os.clock() - mine.At > OWN_FOR or text ~= mine.Was then
		own[car] = nil
		return text
	end
	return mine.Text
end

local lookedAt = -math.huge
function CarDents.Look()
	lookedAt = os.clock()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local low = Low()
	local range, most = if low then RANGE.Low else RANGE.Full, if low then BUDGET.Low else BUDGET.Full
	local eye = camera.CFrame.Position
	local list = {}
	for _, place in Folders do
		for _, car in place:GetChildren() do
			if not car:IsA("Model") or (failed[car] and os.clock() < failed[car]) then continue end
			local text = TextOf(car)
			local b = bent[car]
			if text == "" then
				if b and b.Text ~= "" then Mend(b, not low and (b.Root.Position - eye).Magnitude < 60) end
				seenBefore[car] = ""
				continue
			end
			local root = CarDents.Root(car)
			if not root then continue end
			local away = (root.Position - eye).Magnitude
			if not (away < range * (if b then STAY else 1)) then
				if b then Drop(b) end
				continue
			end
			table.insert(list, { Car = car, Text = text, Away = if own[car] then 0 elseif b then away * 0.8 else away })
		end
	end
	table.sort(list, function(a, b) return a.Away < b.Away end)
	for i = most + 1, #list do
		local b = bent[list[i].Car]
		if b then Drop(b) end
	end
	for i = 1, math.min(#list, most) do
		local car, text = list[i].Car, list[i].Text
		local b = bent[car]
		if b and not b.Root:IsDescendantOf(Workspace) then
			Drop(b)
			b = nil
		end
		if b and (b.Text == text or b.Busy) then continue end
		local guess = own[car] ~= nil
		if b and not guess and Guessed(b, text) then
			b.Text, b.Guess, seenBefore[car] = text, nil, text
			continue
		end
		local before = seenBefore[car]
		local fresh = before ~= nil and text ~= before and #text >= #before and (own[car] ~= nil or os.clock() - (knownAt[car] or -math.huge) > OWN_FOR)
		task.spawn(function()
			local ok, problem = pcall(function()
				b = b or Begin(car)
				if not b then return end
				seenBefore[car], b.Guess = text, guess
				if guess then hurry = b end
				Bend(b, text, fresh)
			end)
			if ok then return end
			failed[car] = os.clock() + AGAIN
			Problem(problem)
			if bent[car] then pcall(Drop, bent[car]) end
		end)
	end
end



local BOUNCE = 0.5
local feel = RaycastParams.new()
feel.FilterType, feel.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
function CarDents.Knock(car: Model, lost: Vector3)
	local root = CarDents.Root(car)
	if not root or not (lost.Magnitude >= DentRules.Bend) then return end
	local text = car:GetAttribute("Dents")
	text = if type(text) == "string" then text else ""
	local hits = DentRules.Unpack(if own[car] then own[car].Text else text)
	local b = bent[car]
	local body = if b then b.Body else (Measure(car, root))
	if not body then return end
	local frame = root.CFrame
	feel.FilterDescendantsInstances = { car, Players.LocalPlayer.Character :: any }
	local hit = DentRules.Crash(body.Low, body.High, frame:VectorToObjectSpace(lost), lost.Magnitude * BOUNCE, 5, function(from, along, wide, tall)
		local shape = CFrame.lookAlong(frame:PointToWorldSpace(from), frame:VectorToWorldSpace(along), frame.UpVector)
		local met = Workspace:Blockcast(shape, Vector3.new(wide, tall, 0.2), frame:VectorToWorldSpace(along), feel)
		return if met and met.Normal.Y <= DentRules.Road then met.Distance else nil
	end)
	if not hit or not DentRules.Add(hits, hit, body.High - body.Low) then return end
	own[car] = { At = os.clock(), Text = DentRules.Pack(hits), Was = text }
	knownAt[car] = os.clock()
	seenBefore[car] = seenBefore[car] or text
	CarDents.Look()
end

function CarDents.Start()
	RunService.Heartbeat:Connect(function()
		if os.clock() - lookedAt < LOOK_EVERY then return end
		CarDents.Look()
		for _, b in bent do
			if not b.Car:HasTag("Fading") then HideAll(b) end
		end
	end)
end


function CarDents.Ours(part: MeshPart): boolean
	return Known() and ours[IdOf(part)] == true
end

CarDents.Bent = bent
function CarDents.Measure(car: Model, root: BasePart): (DentRules.Body?, { Piece }, { Loose }, { Pane })
	Known()
	return Measure(car, root)
end
return CarDents
