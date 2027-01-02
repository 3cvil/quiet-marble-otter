--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Parent.Kit)
local First = require(script.Parent.Parent.Plan)
local Plan = require(script.Parent.Plan)

local Stage = {}
Stage.__index = Stage

local At, Ramp, Hump = Plan.At, First.Ramp, First.Hump
local Make, Part, Fades, Flat, Lay, Show = Kit.Make, Kit.Part, Kit.Fades, Kit.Flat, Kit.Lay, Kit.Show
local rgb, V = Color3.fromRGB, Vector3.new
local ICE, WHITE, BLUE, EMBER = rgb(150, 190, 255), rgb(236, 243, 255), rgb(70, 120, 255), rgb(255, 120, 34)
Stage.Pictures = { Kit.PUFFS, Kit.SOFT, Kit.RING, Kit.CLOUD_RING, Kit.SWIRL, Kit.BOLT, Kit.CRACKLE, Kit.BURSTS, Kit.BURN }

local COAL = rgb(22, 19, 19)
local MAIN = 14
local FORKS = 5
local NEAR = 60
local NEARER = 0.6
local GOD_TALL = 520 * NEARER
local HAND, EYES = V(-0.15, 0.42, -0.02), V(0.003, 0.33, -0.09)


function Stage.new(parent: Instance, spot: CFrame, low: boolean)
	local self = setmetatable({ Spot = spot, Low = low, Last = -1, Bodies = {} :: { any }, Emitters = {} :: { [string]: ParticleEmitter } }, Stage)
	self.Folder = Make("Folder", { Name = "BanStage" }, parent)
	self.Rng = Random.new(math.floor(spot.X * 13 + spot.Z * 7))
	self.Params = Kit.GroundRays(self.Folder)
	self.Anchor = Part("Anchor", Vector3.one, self.Folder)
	self.Anchor.CFrame = spot
	for _, make in { self.MakeSky, self.MakeBolts, self.MakeGround, self.MakeSmoke } do
		make(self)
		task.wait()
	end
	return self
end

function Stage.MakeSky(self: any)
	self.Swirls = {}
	for i, ring in { { 620, 0, 0.55, rgb(150, 172, 214) }, { 1050, 46, 0.3, rgb(92, 106, 140) }, { 1900, 100, 0.14, rgb(58, 66, 88) } } do
		local flat = Flat("Swirl" .. i, ring[1] :: number, Kit.SWIRL, Enum.NormalId.Bottom, 1.2, self.Folder)
		flat.Image.ImageColor3 = ring[4] :: Color3
		table.insert(self.Swirls, { Flat = flat, Size = ring[1], Up = Plan.SKY + (ring[2] :: number), Turn = ring[3] })
	end
	self.Core = Flat("Core", 200, Kit.SOFT, Enum.NormalId.Bottom, 2.4, self.Folder)
	self.Core.Image.ImageColor3 = ICE

	self.Banks = {}
	for i = 1, if self.Low then 6 else 11 do
		local angle, far = i / (if self.Low then 6 else 11) * 2 * math.pi, 150 + 70 * Kit.Chance(i)
		local gui = Make("BillboardGui", { Adornee = Make("Attachment", {}, self.Anchor), Size = UDim2.fromScale(230 + 110 * Kit.Chance(i + 40), 120 + 50 * Kit.Chance(i + 60)), LightInfluence = 0, Brightness = 1.3, MaxDistance = 6000, Enabled = false }, self.Anchor)
		local cloud = Kit.Puff(gui, i * 5, 0.5, 0.5, 1, 1)
		table.insert(self.Banks, { Gui = gui, Cloud = cloud, Angle = angle, Far = far, Up = -20 + 60 * Kit.Chance(i + 20) })
	end
	self.Shaft = Make("Beam", { Attachment0 = Make("Attachment", { Position = V(0, -60, 0) }, self.Anchor), Attachment1 = Make("Attachment", { Position = V(0, Plan.SKY + 40, 0) }, self.Anchor), Texture = Kit.SOFT,
		TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Segments = 1, Color = ColorSequence.new(ICE), Width0 = 34, Width1 = 74, Enabled = false }, self.Anchor)


	local function Board(size: number, bright: number): BillboardGui
		return Make("BillboardGui", { Adornee = Make("Attachment", {}, self.Anchor), Size = UDim2.fromScale(size, size), LightInfluence = 0, Brightness = bright, MaxDistance = 6000, Enabled = false }, self.Anchor)
	end
	local function Dot(board: BillboardGui, x: number, y: number, wide: number, high: number, colour: Color3, picture: string?): ImageLabel
		return Make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(wide, high), Image = picture or Kit.SOFT, ImageColor3 = colour, ImageTransparency = 1 }, board)
	end
	self.God = Kit.Clone("God", self.Folder, { Name = "God", Material = Enum.Material.Neon, Color = rgb(7, 10, 20), Transparency = 1 })
	if self.God then self.God.Size *= GOD_TALL / self.God.Size.Y end
	self.Behind = Board(GOD_TALL * 1.5, 2)
	self.Glow = Dot(self.Behind, 0.5, 0.5, 1, 1, ICE)
	self.Eyes = Board(GOD_TALL * 0.07, 6)
	self.EyeDots = { Dot(self.Eyes, 0.33, 0.5, 0.3, 0.16, WHITE), Dot(self.Eyes, 0.67, 0.5, 0.3, 0.16, WHITE), Dot(self.Eyes, 0.5, 0.5, 1.1, 0.55, BLUE) }
	self.Held = Board(GOD_TALL * 0.3, 4)
	self.HeldDots = { Dot(self.Held, 0.5, 0.5, 1, 1, ICE), Dot(self.Held, 0.5, 0.5, 0.3, 0.3, WHITE) }

	self.Skirt = Board(GOD_TALL * 0.9, 1)
	self.Hems = {}
	for i = 1, if self.Low then 5 else 8 do
		self.Hems[i] = Kit.Puff(self.Skirt, i * 3, 0.5 + (i % 4 - 1.5) * 0.2, 0.36 + 0.22 * math.floor(i / 4) + 0.1 * Kit.Chance(i), 0.75, 0.6)
		self.Hems[i].ImageColor3 = rgb(40, 48, 66)
	end
	for i = 1, 4 do table.insert(self.Hems, 1, Dot(self.Skirt, 0.5 + (i % 2 - 0.5) * 0.22, 0.44 + 0.14 * i, 1, 0.55, rgb(14, 18, 30))) end
end

function Stage.MakeBolts(self: any)
	self.Bolts = {}
	for i = 1, 2 do
		local bolt = { Plain = Kit.Wire(self.Anchor, MAIN, ICE, true), Main = Kit.Arc(self.Anchor, Kit.BOLT, WHITE, 6), Side = Kit.Arc(self.Anchor, Kit.BOLT, ICE, 4), Hair = Kit.Arc(self.Anchor, Kit.CRACKLE, ICE, 3), Forks = {} }
		bolt.Haze = Make("Beam", { Attachment0 = Make("Attachment", {}, self.Anchor), Attachment1 = Make("Attachment", {}, self.Anchor), Texture = Kit.SOFT, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, FaceCamera = true,
			LightEmission = 1, LightInfluence = 0, Segments = 1, Color = ColorSequence.new(BLUE), Brightness = 1.6, Enabled = false }, self.Anchor)
		for n = 1, if self.Low then 2 else FORKS do bolt.Forks[n] = Kit.Arc(self.Anchor, Kit.BOLT, ICE, 3) end
		self.Bolts[i] = bolt
	end

	self.Metal, self.Arcs = {}, {}
	local over = OverlapParams.new()
	over.FilterDescendantsInstances = { self.Folder }
	over.MaxParts = 4000
	local seen: { Vector3 } = {}
	for _, part in workspace:GetPartBoundsInRadius(self.Spot.Position + V(0, 8, 0), NEAR, over) do
		if #self.Metal >= (if self.Low then 3 else 5) then break end
		local kind = part.Material
		if kind ~= Enum.Material.Metal and kind ~= Enum.Material.DiamondPlate and kind ~= Enum.Material.CorrodedMetal and kind ~= Enum.Material.Foil then continue end
		local at = self.Spot:PointToObjectSpace(part.CFrame.Position)
		if at.Y < 2 or at.Y > 30 or V(at.X, 0, at.Z).Magnitude < 12 or part.Size.Magnitude < 2 then continue end
		local apart = true
		for _, other in seen do apart = apart and (other - at).Magnitude > 22 end
		if apart then
			table.insert(seen, at)
			table.insert(self.Metal, at)
			table.insert(self.Arcs, Kit.Arc(self.Anchor, Kit.CRACKLE, ICE, 4))
		end
	end
end

function Stage.MakeGround(self: any)
	self.Hairs = {}
	for i = 1, if self.Low then 5 else 10 do table.insert(self.Hairs, Kit.Arc(self.Anchor, if i % 3 == 0 then Kit.BOLT else Kit.CRACKLE, ICE, 5)) end
	self.Ring, self.Dust = Flat("Ring", 1, Kit.RING, Enum.NormalId.Top, 2.4, self.Folder), Flat("DustRing", 1, Kit.CLOUD_RING, Enum.NormalId.Top, 1, self.Folder)
	self.Ring.Image.ImageColor3, self.Dust.Image.ImageColor3 = ICE, rgb(150, 160, 180)
	self.Pool = Flat("Pool", 1, Kit.SOFT, Enum.NormalId.Top, 2, self.Folder)
	self.Pool.Image.ImageColor3 = ICE

	self.Stones = {}
	local assets = ReplicatedStorage:FindFirstChild("BanShow")
	local rocks = assets and assets:FindFirstChild("Rocks")
	local kinds = if rocks then rocks:GetChildren() else {}
	for i = 1, if #kinds == 0 then 0 elseif self.Low then 5 else 12 do
		local stone = kinds[self.Rng:NextInteger(1, #kinds)]:Clone() :: BasePart
		local size = self.Rng:NextNumber(0.6, 2.2)
		stone.Name, stone.Size, stone.Material, stone.Color = "Stone", V(size, size * 0.6, size * 0.8), Enum.Material.Asphalt, rgb(44, 44, 48)
		stone.Anchored, stone.CanCollide, stone.CanQuery, stone.CanTouch, stone.CastShadow = true, false, false, false, false
		stone.CFrame = self.Spot * CFrame.new(0, -40, 0)
		stone.Parent = self.Folder
		table.insert(self.Stones, { Part = stone, Angle = self.Rng:NextNumber(0, 2 * math.pi), Out = self.Rng:NextNumber(8, 34), High = self.Rng:NextNumber(34, 78), Late = self.Rng:NextNumber(0, 0.12),
			Spin = V(self.Rng:NextNumber(-9, 9), self.Rng:NextNumber(-9, 9), self.Rng:NextNumber(-9, 9)), Whose = i })
	end
end

function Stage.MakeSmoke(self: any)
	self.Air = Part("Air", V(110, 50, 110), self.Folder)
	self.Emitters.Lifted = Kit.Emitter("Lifted", self.Air, 22, self.Low, { Texture = Kit.SOFT, Color = ColorSequence.new(rgb(176, 196, 220)), LightEmission = 0.3, Size = Fades(0, 0.08, 0.5, 0.2, 1, 0.06), Lifetime = NumberRange.new(3, 5),
		Transparency = Fades(0, 1, 0.3, 0.35, 0.8, 0.5, 1, 1), Speed = NumberRange.new(0.5, 2), Acceleration = V(0, 2.2, 0), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
end



function Stage.Take(self: any, model: Model)
	local body: any = Kit.Body(model)
	if not body then return end
	body.At = (body.Spot or self.Spot) :: CFrame
	body.Local = self.Spot:ToObjectSpace(body.At)
	body.Arcs = {}
	for i = 1, if self.Low then 2 else 5 do body.Arcs[i] = Kit.Arc(self.Anchor, Kit.CRACKLE, ICE, 3.4) end

	body.Crawl = {}
	local pieces = { body.Torso }
	for _, limb in body.Limbs do table.insert(pieces, limb.Part) end
	for i, part in pieces do
		if self.Low and i % 2 == 0 then continue end
		table.insert(body.Crawl, Kit.Emitter("Crawl", part, 9, self.Low, { Texture = Kit.CRACKLE,
			Color = ColorSequence.new(WHITE, ICE), LightEmission = 1, Brightness = 4, Size = Fades(0, 1.7, 1, 2.6), Lifetime = NumberRange.new(0.28, 0.5), Transparency = Fades(0, 1, 0.25, 0.1, 0.6, 0.25, 1, 1), Speed = NumberRange.new(0), LockedToPart = true,
			Rotation = NumberRange.new(0, 360), ZOffset = 0.6, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }))
	end
	body.Light = Make("PointLight", { Color = ICE, Range = 46, Brightness = 0, Shadows = false }, Make("Attachment", { Position = body.Local.Position + V(0, 5, 0) }, self.Anchor))
	body.Scorch = Flat("Scorch", 26, Kit.SOFT, Enum.NormalId.Top, 1, self.Folder)
	body.Scorch.Image.ImageColor3 = rgb(6, 5, 5)

	body.Roots = {}
	for i = 1, if self.Low then 5 else 9 do
		local angle = (i + 0.6 * Kit.Chance(i + body.Index * 7)) / (if self.Low then 5 else 9) * 2 * math.pi
		table.insert(body.Roots, { Arc = Kit.Arc(self.Anchor, if i % 4 == 0 then Kit.CRACKLE else Kit.BOLT, WHITE, 3), Way = V(math.cos(angle), 0, math.sin(angle)), Long = 18 + 22 * Kit.Chance(i * 5 + body.Index), Bend = 9 * Kit.Chance(i * 9) - 4.5 })
	end

	body.Lumps = {}
	local store = ReplicatedStorage:FindFirstChild("BanShow")
	local rocks = store and store:FindFirstChild("Rocks")
	local kinds = if rocks then rocks:GetChildren() else {}
	for i = 1, if #kinds == 0 then 0 elseif self.Low then 6 else 16 do
		local lump = kinds[1 + i % #kinds]:Clone() :: BasePart
		local size = 0.3 + 0.55 * Kit.Chance(i * 3 + 1)
		lump.Name, lump.Size, lump.Material, lump.Color, lump.Transparency = "Lump", V(size, size * 0.7, size * 0.9), Enum.Material.Basalt, COAL, 1
		lump.Anchored, lump.CanCollide, lump.CanQuery, lump.CanTouch, lump.CastShadow = true, false, false, false, false
		lump.CFrame = body.At * CFrame.new(0, -40, 0)
		lump.Parent = self.Folder
		table.insert(body.Lumps, { Part = lump, From = V(3 * Kit.Chance(i) - 1.5, 1.6 + 3 * Kit.Chance(i + 20), 0.9 * Kit.Chance(i + 40) - 0.45), At = At.Crumble + 0.1 + 0.05 * body.Index + 0.9 * Kit.Chance(i + 60) })
	end
	local holder = Part("Burning", V(2.6, 4.6, 1.6), self.Folder)
	holder.CFrame = body.At * CFrame.new(0, 3, 0)
	body.Burning = holder
	local low = self.Low
	local Emitter = Kit.Emitter
	body.Smoke = Emitter("Smoke", holder, 16, low, { Texture = Kit.SMOKE, Color = ColorSequence.new(rgb(38, 36, 38), rgb(84, 84, 90)), Size = Fades(0, 1, 0.3, 2.6, 1, 7), Lifetime = NumberRange.new(1.8, 3.2), LightInfluence = 0.3,
		Transparency = Fades(0, 1, 0.12, 0.42, 0.6, 0.72, 1, 1), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(14, 14), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Acceleration = V(1.4, 1.5, 0) })
	body.Sparks = Emitter("Sparks", holder, 0, low, { Texture = Kit.SOFT, Color = ColorSequence.new(WHITE, rgb(110, 160, 255)), LightEmission = 1, Brightness = 5, Size = Fades(0, 0.4, 1, 0.05), Lifetime = NumberRange.new(0.6, 1.7),
		Transparency = Fades(0, 0, 0.7, 0.1, 1, 1), Speed = NumberRange.new(26, 90), SpreadAngle = Vector2.new(85, 85), Acceleration = V(0, -90, 0), Drag = 0.8, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fades(0, 1.6, 1, 0.4) })
	body.Burst = Emitter("Burst", holder, 0, low, { Texture = Kit.BURSTS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Color = ColorSequence.new(WHITE, ICE), LightEmission = 1, Brightness = 5,
		Size = Fades(0, 10, 0.2, 20, 1, 27), Lifetime = NumberRange.new(0.4, 0.55), Transparency = Fades(0, 0, 0.6, 0.1, 1, 1), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), ZOffset = 3 })
	body.Dirt = Emitter("Dirt", holder, 0, low, { Texture = Kit.SMOKE, Color = ColorSequence.new(rgb(116, 122, 134), rgb(64, 66, 74)), LightInfluence = 0.5, Size = Fades(0, 4, 1, 19), Lifetime = NumberRange.new(1.2, 2.6),
		Transparency = Fades(0, 1, 0.08, 0.5, 1, 1), Speed = NumberRange.new(18, 44), SpreadAngle = Vector2.new(88, 88), Drag = 2.4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50) })
	body.Ash = Emitter("Ash", holder, 150, low, { Texture = Kit.SMOKE, Color = ColorSequence.new(rgb(20, 18, 18), rgb(58, 56, 58)), Size = Fades(0, 0.75, 0.4, 0.5, 1, 0.12), Lifetime = NumberRange.new(1.6, 3.4), LightInfluence = 0.3,
		Transparency = Fades(0, 0, 0.7, 0.2, 1, 1), Speed = NumberRange.new(0.5, 4), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), Acceleration = V(7, 1.4, 3), Drag = 0.4,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	body.Embers = Emitter("Embers", holder, 30, low, { Texture = Kit.SOFT, Color = ColorSequence.new(rgb(255, 190, 110), rgb(255, 60, 14)), LightEmission = 1, Brightness = 4, Size = Fades(0, 0.12, 1, 0.03), Lifetime = NumberRange.new(1.4, 3),
		Transparency = Fades(0, 0, 0.7, 0.1, 1, 1), Speed = NumberRange.new(1, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = V(6, 4, 2.4), Drag = 0.5, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	table.insert(self.Bodies, body)
end




local function Veins(body: any, part: BasePart, n: number, low: boolean)
	if part.Name == "Head" then return end
	for i, face in if low then { Enum.NormalId.Front } else { Enum.NormalId.Front, Enum.NormalId.Back } do
		local seed = n * 31 + i * 7 + body.Index
		local gui = Make("SurfaceGui", { Name = "Burn", Face = face, LightInfluence = 0, Brightness = 3, ZOffset = 0.05, ClipsDescendants = true, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60, MaxDistance = 220, Enabled = false }, part)
		local image = Make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.35 + 0.3 * Kit.Chance(seed), 0.4 + 0.2 * Kit.Chance(seed + 1)), Size = UDim2.new(0, 330, 0, 330),
			Image = Kit.BURN, ImageColor3 = rgb(255, 128, 44), ImageTransparency = 1 }, gui)
		table.insert(body.Veins, { Gui = gui, Image = image, N = n })
	end
end


local function Burn(body: any, low: boolean)
	body.Burnt, body.Veins = {}, {}
	for _, thing in body.Model:GetDescendants() do
		if thing:IsA("Clothing") or thing:IsA("ShirtGraphic") or thing:IsA("BodyColors") or thing:IsA("SurfaceAppearance") or thing:IsA("Decal") then
			thing:Destroy()
		elseif thing:IsA("SpecialMesh") then
			thing.TextureId, thing.VertexColor = "", V(0.05, 0.05, 0.05)
		elseif thing:IsA("MeshPart") then
			thing.TextureID = ""
		end
	end
	for _, part in body.Model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Material, part.Color, part.Reflectance = Enum.Material.Basalt, COAL, 0
			table.insert(body.Burnt, { Part = part, Clear = part.Transparency })
		end
	end
	Veins(body, body.Torso, 1, low)
	for i, limb in body.Limbs do Veins(body, limb.Part, i + 1, low) end
end

function Stage.DrawBodies(self: any, t: number)
	for _, body in self.Bodies do
		if not body.Model.Parent then continue end
		local index = body.Index
		if not body.Burnt and Plan.Charred(t, index) then Burn(body, self.Low) end
		local frame, out, shake, limp = Plan.Body(t, index)
		local at = (if body.Home and t < At.Veil then body.Home else body.At * CFrame.new(0, Plan.STAND, 0)) * frame
		Kit.Pose(body, at, 1, function(name, side)
			local jerk = math.noise(t * 17, index * 5 + side, #name) * shake
			if name == "Head" then return CFrame.Angles(math.rad(34 * Hump(t, At.Eye, At.God, Plan.StrikeAt(index) + 0.8, Plan.StrikeAt(index) + 1.5) - 26 * limp + 24 * jerk), 0, 0) end
			if string.find(name, "Arm", 1, true) then return CFrame.Angles(math.rad(30 * jerk + 8 * limp), 0, side * math.rad(82 * out + 26 * jerk + 7 * limp)) end
			return CFrame.Angles(math.rad(24 * jerk), 0, side * math.rad(15 * out + 12 * jerk))
		end)
		if body.Burnt then self:DrawBurnt(body, t) end


		local live = Hump(t, At.Hush - 1.6, At.Hush, At.Hush + 0.1, At.Hush + 0.3) * 0.35 + (if t > Plan.StrikeAt(index) then math.max(Ramp(t, Plan.StrikeAt(index), Plan.StrikeAt(index) + 0.05) * (1 - Ramp(t, At.Stand + 0.4, At.Crumble + 0.3)), 0) else 0)
		for i, arc in body.Arcs do
			local step = math.floor(t * 2.6 + i * 0.37)
			local into = (t * 2.6 + i * 0.37) % 1
			local a, b = body.Limbs[1 + (step * 3 + i) % math.max(#body.Limbs, 1)], body.Limbs[1 + (step * 5 + i * 2 + 1) % math.max(#body.Limbs, 1)]
			if not (a and b) or live < 0.03 then arc:Off() continue end
			local from = self.Spot:PointToObjectSpace(a.Part.CFrame * V(0.6 * a.Side, -0.7, -0.6))
			local to = self.Spot:PointToObjectSpace(if a == b then body.Torso.CFrame * V(-0.8, 0.6, -0.7) else b.Part.CFrame * V(0.5 * b.Side, -0.9, -0.6))
			if (to - from).Magnitude < 0.2 then arc:Off() continue end
			local bow = V(Kit.Chance(step * 7 + i) - 0.5, Kit.Chance(step * 11 + i) - 0.3, Kit.Chance(step * 17 + i) - 0.5) * 1.4
			arc:Set(from, to, 1.5, live * math.sin(into * math.pi), 2.6, bow)
		end
		for _, crawl in body.Crawl do crawl.Enabled, crawl.Rate = live > 0.05, (if self.Low then 4 else 10) * math.min(live, 1) end
	end
end


function Stage.DrawBurnt(self: any, body: any, t: number)
	local heat = Plan.Heat(t, body.Index)
	local ago = t - Plan.StrikeAt(body.Index)
	local colour = COAL:Lerp(WHITE, 0.9 * (1 - Ramp(ago, 0.1, 0.55))):Lerp(EMBER, 0.1 * heat)
	for _, one in body.Burnt do one.Part.Color = colour end
	local beat = 0.85 + 0.15 * math.sin(t * 5 + body.Index)
	for _, vein in body.Veins do
		local whole = 1 - Plan.Crumble(t, body.Index, vein.N)
		local solid = math.min(0.3 + 1.1 * heat, 1) * beat * whole * Ramp(ago, 0.2, 0.6)
		vein.Gui.Enabled, vein.Image.ImageTransparency = solid > 0.02, 1 - solid
	end
	local ground = 0.12
	for i, lump in body.Lumps do
		local fell = t - lump.At
		local on = fell > 0 and t < At.Home
		lump.Part.Transparency = if on then Ramp(t, At.Home - 0.9, At.Home) else 1
		if on then
			local down = math.max(lump.From.Y - 24 * fell * fell, ground)
			local slid = math.min(fell, math.sqrt((lump.From.Y - ground) / 24))
			lump.Part.CFrame = body.At * CFrame.new(lump.From.X * (1 + slid), down, lump.From.Z * (1 + 2 * slid)) * CFrame.Angles(slid * (3 + i % 4), i, slid * (i % 5 - 2) * 2)
		end
	end
	local pieces = { { Part = body.Torso, N = 1 } }
	for i, limb in body.Limbs do table.insert(pieces, { Part = limb.Part, N = i + 1 }) end
	local gone = 0
	for _, piece in pieces do
		local much = Plan.Crumble(t, body.Index, piece.N)
		gone += much / #pieces
		if much > 0 then
			local drop = 1.6 * much * much
			piece.Part.CFrame = (piece.Part.CFrame - V(-0.5 * much, drop, 0)) * CFrame.Angles(0.7 * much * (piece.N % 3 - 1), 0, 0.6 * much * (piece.N % 2 * 2 - 1))
		end
		piece.Part.Transparency = math.max(much * 1.25 - 0.25, 0)
	end

	local worn = math.max(Plan.Crumble(t, body.Index, 1) * 1.6 - 0.2, 0)
	for _, one in body.Burnt do
		if one.Part.Parent ~= body.Model then one.Part.Transparency = math.max(one.Clear, math.min(worn, 1)) end
	end
	body.Gone = gone
end



function Stage.DrawSky(self: any, t: number, count: number, camera: CFrame)
	local spot: CFrame = self.Spot
	local there, open = Plan.Eye(t)
	local flash = Plan.Flash(t, count)
	local pull = 1.6 * Ramp(t, At.Eye, At.Hush)
	for i, swirl in self.Swirls do
		Lay(swirl.Flat, spot * CFrame.new(0, swirl.Up, 0) * CFrame.Angles(0, -t * swirl.Turn - pull * swirl.Turn * 2, 0), swirl.Size * (0.72 + 0.28 * open), there * (0.55 + 0.4 * flash) * (if i == 1 then 1 else 0.85))
	end
	Lay(self.Core, spot * CFrame.new(0, Plan.SKY + 6, 0), 90 + 170 * open + 160 * flash, there * math.min(0.35 + 0.35 * open * (1 - Ramp(t, At.Hush, At.Hush + 0.3)) + flash, 1))
	for i, bank in self.Banks do
		bank.Gui.Enabled = there > 0.02
		if there > 0.02 then
			local angle = bank.Angle - t * 0.12 - pull * 0.3
			bank.Gui.Adornee.Position = V(math.cos(angle) * bank.Far, Plan.SKY + bank.Up, math.sin(angle) * bank.Far)
			bank.Cloud.ImageColor3 = rgb(40, 46, 60):Lerp(rgb(206, 220, 255), math.min(0.22 * open + flash, 1))
			bank.Cloud.ImageTransparency = 1 - 0.75 * there
		end
	end
	local shaft = Plan.Shaft(t)
	self.Shaft.Enabled = shaft > 0.01
	self.Shaft.Transparency = Fades(0, 1, 0.12, 1 - 0.5 * shaft, 0.8, 1 - shaft, 1, 1)

	self:DrawGod(t, camera)
end


function Stage.DrawGod(self: any, t: number, camera: CFrame)
	local god = math.min(Plan.God(t), 1)
	local on = god > 0.02 and self.God ~= nil
	self.Behind.Enabled, self.Eyes.Enabled, self.Held.Enabled, self.Skirt.Enabled = on, on, on, on
	local anchor: CFrame = self.Anchor.CFrame
	local middle: Vector3 = camera.Position:Lerp(anchor * V(0, Plan.SKY + 60, 0), NEARER)
	local to = (camera.Position - middle).Unit
	local up = camera.UpVector - to * camera.UpVector:Dot(to)
	up = if up.Magnitude > 0.05 then up.Unit else camera.RightVector:Cross(to).Unit
	local face = CFrame.fromMatrix(middle, to:Cross(up), up, -to)

	local lean = math.rad(-7 * Ramp(t, At.God, At.Hush) + 16 * Ramp(t, At.Strike - 0.05, At.Strike + 0.2))
	local frame = face * CFrame.new(0, -GOD_TALL * 0.27, 0) * CFrame.Angles(lean, 0, 0)
	self.Throw = anchor:PointToObjectSpace(frame * (HAND * GOD_TALL))
	if not self.God then return end
	self.God.Transparency = if on then 1 - god else 1
	if not on then return end
	self.God.CFrame = frame
	self.Behind.Adornee.Position = anchor:PointToObjectSpace(middle - to * 130)
	self.Glow.ImageTransparency = 1 - 0.85 * god
	self.Eyes.Adornee.Position = anchor:PointToObjectSpace(frame * (EYES * GOD_TALL) + to * 12)
	local look = god * Ramp(t, At.God + 0.25, At.God + 0.55) * (1 - Ramp(t, At.Hush - 0.05, At.Hush + 0.4)) + god * Ramp(t, At.Strike, At.Strike + 0.05)
	for i, dot in self.EyeDots do dot.ImageTransparency = 1 - math.min(look, 1) * (if i == 3 then 0.6 else 1) end
	self.Held.Adornee.Position = self.Throw - anchor:VectorToObjectSpace(to * 20)
	local lit = god * (0.35 + 0.65 * Ramp(t, At.God + 0.3, At.Hush))
	for i, dot in self.HeldDots do dot.ImageTransparency = 1 - lit * (if i == 1 then 0.7 else 1) end
	self.Skirt.Adornee.Position = anchor:PointToObjectSpace(middle - up * GOD_TALL * 0.72 + to * 60)
	for i, hem in self.Hems do hem.ImageTransparency = 1 - 0.95 * god end
end


function Stage.DrawBolt(self: any, bolt: any, since: number, to: Vector3, strong: number, seed: number)
	local solid, thick = Plan.Bolt(since)
	bolt.Haze.Enabled = solid > 0
	if solid <= 0 then
		for _, line in { bolt.Plain, bolt.Main, bolt.Side, bolt.Hair } do line:Off() end
		for _, fork in bolt.Forks do fork:Off() end
		return
	end
	local from = if strong >= 1 and self.Throw then self.Throw else V(to.X * 0.3 + 60 * (Kit.Chance(seed) - 0.5), Plan.SKY + 10, to.Z * 0.3 + 60 * (Kit.Chance(seed + 1) - 0.5))
	local bow = V(Kit.Chance(seed + 2) - 0.5, 0, Kit.Chance(seed + 4) - 0.5) * 60
	local flick = 1 + 0.06 * math.noise(since * 20, seed)
	local function Tip(arc: any, name: string, much: number) arc.Beam[name] *= much end
	if Kit.Got[Kit.BOLT] then
		bolt.Plain:Off()
	else
		bolt.Plain:Set(Kit.Jagged(from, to, MAIN, 0.036, seed), 6 * strong * thick + 0.8, 2.6 * strong * thick + 0.5, solid)
	end
	bolt.Main:Set(to, from, 210 * strong * (0.55 + 0.45 * thick) * flick, solid, 230, bow)
	Tip(bolt.Main, "Width0", 0.3)
	bolt.Side:Set(from, to, 120 * strong * (0.5 + 0.5 * thick), solid * 0.85, 130, bow * 0.7 + V(6, 0, -5))
	Tip(bolt.Side, "Width1", 0.3)
	bolt.Hair:Set(to, from, 46 * strong, solid * 0.7 * Ramp(since, 0.03, 0.2), 90, bow * 1.2)
	Tip(bolt.Hair, "Width0", 0.4)
	bolt.Haze.Attachment0.Position, bolt.Haze.Attachment1.Position = to - V(0, 40, 0), from
	bolt.Haze.Width0, bolt.Haze.Width1 = 60 * strong * thick, 110 * strong * thick
	bolt.Haze.Transparency = NumberSequence.new(1 - 0.55 * solid)
	local function Along(x: number): Vector3
		return from:Lerp(to, x) + bow * 4 * x * (1 - x)
	end
	for i, fork in bolt.Forks do
		local start = Along(0.12 + 0.15 * i)
		local angle = (i * 2.4 + Kit.Chance(seed + i * 17)) % 7
		local far = (70 + 90 * Kit.Chance(seed + i * 5)) * strong
		local tip = start + V(math.cos(angle) * far, -70 - 60 * Kit.Chance(seed + i), math.sin(angle) * far)
		fork:Set(start, tip, 70 * strong, solid * 0.8 * (1 - Ramp(since, 0.1, 0.45)), 150, V(0, 14, 0))
		Tip(fork, "Width1", 0.25)
	end
end

function Stage.DrawBolts(self: any, t: number, count: number)
	local on: { any } = {}
	for i, strike in Plan.Strikes(count) do
		local since = t - strike.At
		if since > 0 and since < 0.8 then table.insert(on, { Since = since, Strike = strike, N = i }) end
	end
	for i, bolt in self.Bolts do
		local one = nil
		for _, it in on do if it.N % 2 == i - 1 then one = it end end
		if one then
			local to
			if one.Strike.Index > 0 then
				to = V(0, 0, 0)
				for _, body in self.Bodies do if body.Index == one.Strike.Index then to = body.Local.Position + V(0, 5, 0) end end
			else
				to = self:Aside(one.N)
			end
			self:DrawBolt(bolt, one.Since, to, one.Strike.Strong, one.N * 41 + 7)
		else
			self:DrawBolt(bolt, 0, Vector3.zero, 0, 0)
		end
	end

	local live = Hump(t, At.Strike + 0.02, At.Strike + 0.08, At.Strike + 0.5, At.Strike + 1.1)
	for i, arc in self.Arcs do
		local step = math.floor(t * 2.8 + i * 0.4)
		arc:Set(V(0, 4, 0), self.Metal[i], 11, live * math.sin(((t * 2.8 + i * 0.4) % 1) * math.pi), 34, V(Kit.Chance(step * 7 + i) - 0.5, 0.5, Kit.Chance(step * 3 + i) - 0.5) * 12)
	end
end


function Stage.Aside(self: any, n: number): Vector3
	self.Asides = self.Asides or {}
	if not self.Asides[n] then
		local angle, far = Kit.Chance(n + 3) * 2 * math.pi, 90 + 70 * Kit.Chance(n + 8)
		local at = self.Spot * V(math.cos(angle) * far, Plan.SKY - 30, math.sin(angle) * far)
		local hit = workspace:Raycast(at, V(0, -Plan.SKY - 60, 0), self.Params)
		self.Asides[n] = self.Spot:PointToObjectSpace(if hit then hit.Position else at - V(0, Plan.SKY - 30, 0))
	end
	return self.Asides[n]
end

function Stage.DrawGround(self: any, t: number, count: number)
	local static = Plan.Static(t)
	local first = self.Bodies[1]
	for i, hair in self.Hairs do
		local turn = t * 1.7 + i * 0.31
		local step, into = math.floor(turn), turn % 1
		local body = self.Bodies[1 + i % math.max(#self.Bodies, 1)] or first
		local show = static * math.sin(into * math.pi) * (if t < At.Static + i * 0.22 then 0 else 1)
		if not body or show < 0.03 then hair:Off() continue end
		local middle = if body.Home and t < At.Veil then self.Spot:PointToObjectSpace(body.Home.Position) - V(0, Plan.STAND, 0) else body.Local.Position
		local angle = Kit.Chance(step * 5 + i * 23) * 2 * math.pi
		local near = 1.4 + 7 * Kit.Chance(step * 3 + i) * (1 - 0.6 * Ramp(t, At.Static, At.Hush))
		local a = middle + V(math.cos(angle) * near, 0.16, math.sin(angle) * near)
		local bend = angle + 1.2 * (Kit.Chance(step + i * 9) - 0.5)
		local b = a + V(math.cos(bend), 0, math.sin(bend)) * (3 + 6 * Kit.Chance(step + i))
		hair:Set(a, a:Lerp(b, 0.4 + 0.6 * into), 4.6, show, 9, V(b.Z - a.Z, 0, a.X - b.X) * 0.25 * (Kit.Chance(step * 11 + i) - 0.5), true)
	end

	local since = t - At.Strike
	local now, late = nil, math.huge
	for _, body in self.Bodies do
		local ago = t - Plan.StrikeAt(body.Index)
		if ago > 0 and ago < late then now, late = body, ago end
		local flash = if ago > 0 then math.exp(-ago * 2.6) else 0
		body.Light.Brightness = 6 * flash + 1.3 * Plan.Heat(t, body.Index) + 1.6 * Plan.Static(t) * (if ago < 0 then 1 else 0)
		body.Light.Color = if ago > 0.9 then EMBER else ICE
		local glow = if ago > 0 then (0.15 + 0.85 * math.exp(-ago * 0.7)) * (1 - Ramp(t, At.Home - 0.8, At.Home)) else 0
		local colour = ColorSequence.new(WHITE:Lerp(ICE, Ramp(ago, 0.1, 0.4)):Lerp(EMBER, Ramp(ago, 0.5, 1.3)))
		for _, root in body.Roots do
			if glow < 0.03 then root.Arc:Off() continue end
			local far = root.Long * Ramp(ago, 0, 0.14)
			local a = body.Local.Position + root.Way * 1.5 + V(0, 0.16, 0)
			root.Arc:Set(a, a + root.Way * far, 15, glow, 400, V(-root.Way.Z, 0, root.Way.X) * root.Bend, true)
			root.Arc.Beam.Width1, root.Arc.Beam.Color = 7, colour
			root.Arc.Beam.Transparency = Fades(0, 1 - glow, 0.55, 1 - glow, 1, 1)
		end
		Lay(body.Scorch, body.At * CFrame.new(0, 0.12, 0), 15 + 13 * Ramp(ago, 0, 0.2), if ago > 0 then 0.85 * (1 - Ramp(t, At.Home - 0.4, Plan.Length - 0.3)) else 0)
	end
	local spread = 1 - math.exp(-late * 3)
	local at = if now then now.At else self.Spot
	Lay(self.Ring, at * CFrame.new(0, 0.7, 0), 12 + 190 * spread, if late < 1 then (1 - late) ^ 2 else 0)
	Lay(self.Dust, at * CFrame.new(0, 1.1, 0), 10 + 120 * spread, if late < 1.8 then 0.5 * (1 - late / 1.8) ^ 1.4 else 0)
	Lay(self.Pool, at * CFrame.new(0, 0.5, 0), 70, if now then 0.9 * math.exp(-late * 3.4) else 0.4 * Plan.Shaft(t))
end

function Stage.DrawStones(self: any, t: number)
	for _, stone in self.Stones do
		local body = self.Bodies[1 + stone.Whose % math.max(#self.Bodies, 1)]
		local since = if body then t - Plan.StrikeAt(body.Index) - stone.Late else -1
		local y = stone.High * since - 62 * since * since
		if since <= 0 or y < -3 then
			stone.Part.CFrame = self.Spot * CFrame.new(0, -40, 0)
			continue
		end
		local far = 2 + stone.Out * since
		stone.Part.CFrame = body.At * CFrame.new(math.cos(stone.Angle) * far, y, math.sin(stone.Angle) * far) * CFrame.Angles(stone.Spin.X * since, stone.Spin.Y * since, stone.Spin.Z * since)
	end
end

function Stage.DrawSmoke(self: any, t: number, camera: CFrame)
	self.Air.CFrame = CFrame.new(camera.Position)
	self.Emitters.Lifted.Enabled = t > At.Wind and t < At.Hush
	local many = if self.Low then 0.4 else 1
	local went = self.Last >= 0 and t - self.Last < 0.5
	for _, body in self.Bodies do
		local strike, gone = Plan.StrikeAt(body.Index), body.Gone or 0
		body.Smoke.Enabled = t > strike + 0.3 and t < At.Gone + 0.8
		body.Embers.Enabled = t > strike + 0.4 and t < At.Gone + 0.2
		body.Ash.Enabled = gone > 0.02 and gone < 0.98
		if went and self.Last < strike and t >= strike then
			body.Sparks:Emit(math.ceil(110 * many))
			body.Dirt:Emit(math.ceil(30 * many))
			body.Burst:Emit(2)
		end
		if went and self.Last < At.Crumble and t >= At.Crumble then body.Embers:Emit(math.ceil(30 * many)) end
	end
	self.Last = t
end

function Stage.Draw(self: any, t: number, camera: CFrame)
	local count = math.clamp(#self.Bodies, 1, Plan.MOST)
	self:DrawBodies(t)
	self:DrawSky(t, count, camera)
	self:DrawBolts(t, count)
	self:DrawGround(t, count)
	self:DrawStones(t)
	self:DrawSmoke(t, camera)
end

function Stage.Destroy(self: any)
	self.Folder:Destroy()
	table.clear(self.Bodies)
end

return Stage
