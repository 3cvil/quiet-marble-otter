--!strict




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arm = require(script.Parent.Arm)
local Kit = require(script.Parent.Kit)
local Plan = require(script.Parent.Plan)

local Stage = {}
Stage.__index = Stage

local At, Ramp, Hump = Plan.At, Plan.Ramp, Plan.Hump
local PIT = Plan.PIT
local rgb, V = Color3.fromRGB, Vector3.new
local GOLD, WHITE, LAVA, BLOOD = rgb(255, 206, 120), rgb(255, 246, 222), rgb(255, 96, 22), rgb(150, 14, 6)

local SOFT, SMOKE, GOLD_RING, CLOUD_RING, SWIRL, BOLT = Kit.SOFT, Kit.SMOKE, Kit.RING, Kit.CLOUD_RING, Kit.SWIRL, Kit.FORK
local FLAMES, LAVA_CRACKS = Kit.FLAMES, Kit.LAVA
Stage.Pictures = { SOFT, Kit.PUFFS, GOLD_RING, CLOUD_RING, SWIRL, BOLT, FLAMES, LAVA_CRACKS }

local ARM_LONG = 165
local DOWN, UP = 520, 900
local DEEP = { 1.5, 4, 7.5, 12, 18, 26, 37, 52 }

local Make, Part, Fades, Flat, Show = Kit.Make, Kit.Part, Kit.Fades, Kit.Flat, Kit.Show




function Stage.new(parent: Instance, spot: CFrame, low: boolean)
	local self = setmetatable({ Spot = spot, Low = low, Last = -1, Bodies = {} :: { any }, Emitters = {} :: { [string]: ParticleEmitter } }, Stage)
	self.Folder = Make("Folder", { Name = "BanStage" }, parent)
	self.Rng = Random.new(math.floor(spot.X * 13 + spot.Z * 7))
	self.Anchor = Part("Anchor", Vector3.one, self.Folder)
	self.Anchor.CFrame = spot
	self.RoofRays, self.RoofAt, self.Roofed = RaycastParams.new(), -math.huge, false
	self.RoofRays.RespectCanCollide = true
	for _, make in { self.MakeLight, self.MakeSky, self.MakeCracks, self.MakePit, self.MakeSmoke, self.MakeArms } do
		make(self)
		task.wait()
	end
	return self
end

function Stage.Point(self: any, at: Vector3): Attachment
	return Make("Attachment", { CFrame = CFrame.new(at) }, self.Anchor)
end

function Stage.MakeLight(self: any)

	local function Shaft(wide: number, colour: Color3, from: Vector3, to: Vector3)
		return { Wide = wide, Beam = Make("Beam", { Attachment0 = self:Point(from), Attachment1 = self:Point(to), Texture = SOFT, TextureMode = Enum.TextureMode.Stretch,
			TextureSpeed = 0, ZOffset = -14, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Segments = 1, Color = ColorSequence.new(colour), Enabled = false }, self.Anchor) }
	end
	self.Shafts = { Shaft(30, WHITE, V(0, -DOWN, 0), V(0, UP, 0)), Shaft(95, GOLD, V(0, -DOWN, 0), V(0, UP, 0)) }
	self.Rays = {}
	for i = 1, if self.Low then 4 else 7 do
		local ray = Shaft(26 + 9 * (i % 3), if i % 2 == 0 then WHITE else GOLD, Vector3.zero, Vector3.zero)
		table.insert(self.Rays, ray)
	end
	self.Pool = Flat("Pool", 90, SOFT, Enum.NormalId.Top, 1.4, self.Folder)
	self.Pool.Image.ImageColor3 = GOLD

	self.Glory = Make("BillboardGui", { Adornee = self:Point(Vector3.zero), Size = UDim2.fromScale(70, 70), StudsOffset = V(0, 0, -14), LightInfluence = 0, Brightness = 1.6, MaxDistance = 5000, Enabled = false }, self.Anchor)
	self.GloryPicture = Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = GOLD_RING, ImageTransparency = 1 }, self.Glory)
	self.GloryGlow = Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = SOFT, ImageColor3 = WHITE, ImageTransparency = 1, ZIndex = 0 }, self.Glory)
	self.Glow = Make("PointLight", { Color = GOLD, Range = 60, Brightness = 0, Shadows = false }, self.Glory.Adornee)

	self.Strands = {}
	for i = 1, if self.Low then 2 else 6 do
		local from, to = self:Point(Vector3.zero), self:Point(Vector3.zero)
		table.insert(self.Strands, { From = from, To = to, Beam = Make("Beam", { Attachment0 = from, Attachment1 = to, Texture = SOFT, TextureMode = Enum.TextureMode.Stretch, FaceCamera = true,
			LightEmission = 1, LightInfluence = 0, Segments = 12, Color = ColorSequence.new(WHITE, GOLD), Enabled = false }, self.Anchor) })
	end
end

function Stage.MakeSky(self: any)
	self.Rings = {}
	for i, ring in { { 520, 260, GOLD_RING }, { 900, 350, CLOUD_RING }, { 1500, 440, GOLD_RING } } do
		local flat = Flat("Ring" .. i, ring[1] :: number, ring[3] :: string, Enum.NormalId.Bottom, 1.5, self.Folder)
		flat.Image.ImageColor3 = if i == 2 then rgb(255, 224, 160) else WHITE
		table.insert(self.Rings, { Flat = flat, Up = ring[2], Turn = 0.05 * (if i % 2 == 0 then -1 else 1) })
	end
	self.Swirls = {}
	for i, ring in { { 700, 270 }, { 1500, 390 } } do
		local flat = Flat("Swirl" .. i, ring[1], SWIRL, Enum.NormalId.Bottom, 1, self.Folder)
		flat.Image.ImageColor3 = if i == 1 then rgb(120, 18, 9) else rgb(46, 6, 4)
		table.insert(self.Swirls, { Flat = flat, Up = ring[2], Turn = if i == 1 then 0.32 else 0.15 })
	end
	self.Shocks = {}
	for i = 1, 3 do table.insert(self.Shocks, { High = Flat("Shock" .. i, 1, GOLD_RING, Enum.NormalId.Bottom, 2, self.Folder), Low = Flat("ShockTop" .. i, 1, GOLD_RING, Enum.NormalId.Top, 2, self.Folder) }) end
	self.Blast = Flat("Blast", 1, GOLD_RING, Enum.NormalId.Top, 1.2, self.Folder)

	self.Bolts = {}
	for i = 1, #Plan.Bolts do
		local angle, far = self.Rng:NextNumber(0, 2 * math.pi), self.Rng:NextNumber(180, 420)
		local gui = Make("BillboardGui", { Adornee = self:Point(V(math.cos(angle) * far, 250, math.sin(angle) * far)), Size = UDim2.fromScale(420, 260), LightInfluence = 0, Brightness = 2, MaxDistance = 6000, Enabled = false }, self.Anchor)
		local glow = Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = SOFT, ImageColor3 = rgb(255, 74, 40), ImageTransparency = 1 }, gui)
		local fork = Make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.45, 0.8), ScaleType = Enum.ScaleType.Fit,
			Rotation = self.Rng:NextNumber(-25, 25), Image = BOLT, ImageColor3 = rgb(255, 190, 160), ImageTransparency = 1 }, gui)
		Make("UIGradient", { Transparency = Fades(0, 1, 0.22, 0, 0.78, 0, 1, 1) }, fork)
		table.insert(self.Bolts, { Gui = gui, Glow = glow, Fork = fork })
	end
end

function Stage.MakeCracks(self: any)
	local params, rng: Random, spot: CFrame = Kit.GroundRays(self.Folder), self.Rng, self.Spot
	self.Cracks = Kit.Cracks(self.Anchor, self.Spot, params, self.Rng, self.Low, NumberRange.new(60, 130), NumberRange.new(1.1, 1.9), ColorSequence.new(rgb(255, 176, 74), rgb(255, 104, 24)), LAVA)
	local function Ground(at: Vector3): RaycastResult?
		return workspace:Raycast(at + V(0, 5, 0), V(0, -10, 0), params)
	end

	self.Burns = {}
	local patches = if self.Low then 5 else 9
	for i = 1, patches do
		local angle, far, wide = (i + rng:NextNumber(-0.3, 0.3)) / patches * 2 * math.pi, PIT + rng:NextNumber(4, 30), rng:NextNumber(26, 40)
		local at = (spot * CFrame.new(math.cos(angle) * far, 0, math.sin(angle) * far)).Position
		local hit = Ground(at)
		local level = hit ~= nil
		for _, side in { V(0.4, 0, 0), V(-0.4, 0, 0), V(0, 0, 0.4), V(0, 0, -0.4) } do
			local other = if level then Ground(at + side * wide) else nil
			level = other ~= nil and math.abs((other :: RaycastResult).Position.Y - (hit :: RaycastResult).Position.Y) < 0.12
		end
		if level then
			local flat = Flat("Burn", wide, LAVA_CRACKS, Enum.NormalId.Top, 2, self.Folder)
			flat.Part.CFrame = CFrame.new((hit :: RaycastResult).Position + V(0, 0.02, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			table.insert(self.Burns, { Flat = flat, From = far })
		end
	end
end



function Stage.MakePit(self: any)
	local across = PIT * 2
	local part = Part("Pit", V(across, 0.1, across), self.Folder)
	local gui = Make("SurfaceGui", { Face = Enum.NormalId.Top, LightInfluence = 0, Brightness = 1.6, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(480, 480), MaxDistance = 4000, ClipsDescendants = true, Enabled = false }, part)
	local group = Make("Frame", { ClipsDescendants = true, BackgroundColor3 = rgb(14, 8, 7), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, gui)
	Make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, group)
	self.Ledges = {}
	for i, deep in DEEP do
		local share = (i - 1) / (#DEEP - 1)
		local ledge = Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = i + 1, BackgroundColor3 = if share < 0.55 then rgb(16, 7, 6):Lerp(rgb(96, 20, 8), share / 0.55) else rgb(96, 20, 8):Lerp(rgb(255, 124, 28), (share - 0.55) / 0.45) }, group)
		Make("UICorner", { CornerRadius = UDim.new(self.Rng:NextNumber(0.34, 0.5), 0) }, ledge)
		table.insert(self.Ledges, { Frame = ledge, Deep = deep, Wide = 0.95 - 0.2 * share, Off = V(self.Rng:NextNumber(-1, 1), 0, self.Rng:NextNumber(-1, 1)) * 0.05 })
	end
	local floor = Make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Image = SOFT, ImageColor3 = rgb(255, 236, 170), ZIndex = #DEEP + 2 }, group)
	self.Pit = { Part = part, Gui = gui, Group = group, Floor = floor }
	self.PitLight = Make("PointLight", { Color = LAVA, Range = 60, Brightness = 0, Shadows = false }, self:Point(V(0, 14, 0)))

	self.Fire = Make("BillboardGui", { Adornee = self:Point(V(0, 5, 0)), Size = UDim2.fromScale(150, 70), LightInfluence = 0, Brightness = 1.5, MaxDistance = 5000, Enabled = false }, self.Anchor)
	self.FireGlow = Make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = SOFT, ImageColor3 = LAVA, ImageTransparency = 1 }, self.Fire)


	local assets = ReplicatedStorage:FindFirstChild("BanShow")
	local rocks = assets and assets:FindFirstChild("Rocks")
	self.Slabs, self.Stones, self.Loose = {}, {}, {}
	if not rocks or #rocks:GetChildren() == 0 then return end
	local kinds = rocks:GetChildren()
	local hit = workspace:Raycast(self.Spot.Position + V(0, 5, 0), V(0, -10, 0), Kit.GroundRays(self.Folder))
	local material, colour = Enum.Material.Asphalt, rgb(70, 70, 72)
	if hit then material, colour = hit.Material, hit.Instance:IsA("BasePart") and (hit.Instance :: BasePart).Color or colour end
	local function Rock(size: Vector3): BasePart
		local rock = (kinds[self.Rng:NextInteger(1, #kinds)] :: BasePart):Clone()
		rock.Name, rock.Size, rock.Material, rock.Color = "Rock", size, material, colour:Lerp(rgb(30, 26, 25), self.Rng:NextNumber(0.1, 0.5))
		rock.Anchored, rock.CanCollide, rock.CanQuery, rock.CanTouch = true, false, false, false
		rock.CastShadow = not self.Low
		rock.CFrame = CFrame.new(self.Spot.Position - V(0, 40, 0))
		rock.Parent = self.Folder
		return rock
	end
	local count = if self.Low then 11 else 17
	for i = 1, count do
		local size = V(self.Rng:NextNumber(12, 18), self.Rng:NextNumber(3, 4.6), self.Rng:NextNumber(11, 16))
		table.insert(self.Slabs, { Part = Rock(size), Size = size, Angle = (i + self.Rng:NextNumber(-0.25, 0.25)) / count * 2 * math.pi, Tilt = if i % 4 == 0 then self.Rng:NextNumber(0.3, 0.5) else -self.Rng:NextNumber(0.4, 0.85),
			Lean = self.Rng:NextNumber(-0.25, 0.25), Late = self.Rng:NextNumber(0, 0.5), Up = self.Rng:NextNumber(0, 1.4) })
	end
	for i = 1, if self.Low then 6 else 14 do
		local size = Vector3.one * self.Rng:NextNumber(1, 3.6)
		table.insert(self.Stones, { Part = Rock(size), At = At.Open + self.Rng:NextNumber(0, 1.6), Angle = self.Rng:NextNumber(0, 2 * math.pi), Out = self.Rng:NextNumber(9, 26), High = self.Rng:NextNumber(38, 74),
			Spin = V(self.Rng:NextNumber(-6, 6), self.Rng:NextNumber(-6, 6), self.Rng:NextNumber(-6, 6)) })
	end

	local loose = if self.Low then 8 else 20
	for i = 1, math.min(loose, #self.Cracks.List) do
		local crack = self.Cracks.List[math.ceil(i / loose * #self.Cracks.List)]
		local size = self.Rng:NextNumber(0.7, 2)
		local part = Rock(V(size * 1.3, size * 0.7, size))
		part.CastShadow = false
		table.insert(self.Loose, { Part = part, Size = size, Crack = crack, Turn = self.Rng:NextNumber(0, 2 * math.pi), Off = self.Rng:NextNumber(-1, 1) * crack.Wide })
	end
end

function Stage.MakeSmoke(self: any)
	local many = if self.Low then 0.4 else 1
	local function Box(name: string, size: Vector3, at: Vector3): BasePart
		local part = Part(name, size, self.Folder)
		part.CFrame = self.Spot * CFrame.new(at)
		return part
	end
	local function Emit(name: string, parent: Instance, rate: number, props: { [string]: any })
		props.Enabled, props.Name, props.Rate = false, name, rate * many
		self.Emitters[name] = Make("ParticleEmitter", props, parent)
	end
	local hole = Box("Hole", V(PIT * 1.5, 1, PIT * 1.5), V(0, 0.5, 0))
	local edge = Box("Edge", V(PIT * 2.4, 1, PIT * 2.4), V(0, 0.5, 0))
	Emit("Fumes", hole, 9, { ZOffset = 4, Texture = SMOKE, Color = ColorSequence.new(rgb(70, 24, 14), rgb(16, 10, 10)), LightInfluence = 0, LightEmission = 0, Size = Fades(0, 9, 1, 34), Lifetime = NumberRange.new(4, 6),
		Transparency = Fades(0, 1, 0.12, 0.45, 0.6, 0.7, 1, 1), Speed = NumberRange.new(12, 22), SpreadAngle = Vector2.new(12, 12), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20), EmissionDirection = Enum.NormalId.Top })
	Emit("Sparks", hole, 34, { Texture = SOFT, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(-1.6), Color = ColorSequence.new(rgb(255, 160, 60), rgb(255, 50, 10)), LightInfluence = 0, LightEmission = 1, Brightness = 2, Size = Fades(0, 0.6, 1, 0.12), Lifetime = NumberRange.new(2.5, 5),
		Transparency = Fades(0, 0, 0.7, 0.2, 1, 1), Speed = NumberRange.new(24, 60), SpreadAngle = Vector2.new(24, 24), Acceleration = V(2, -6, 1), Drag = 0.6, EmissionDirection = Enum.NormalId.Top })
	Emit("Dust", edge, 30, { Texture = SMOKE, Color = ColorSequence.new(rgb(94, 82, 74), rgb(60, 50, 46)), LightInfluence = 0.6, Size = Fades(0, 5, 1, 22), Lifetime = NumberRange.new(2.5, 4.5),
		Transparency = Fades(0, 1, 0.1, 0.45, 1, 1), Speed = NumberRange.new(6, 20), SpreadAngle = Vector2.new(75, 75), Drag = 1.4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), EmissionDirection = Enum.NormalId.Top })

	self.Air = Part("Air", V(110, 60, 110), self.Folder)
	Emit("Motes", self.Air, 26, { Texture = SOFT, Color = ColorSequence.new(rgb(255, 232, 170)), LightInfluence = 0, LightEmission = 1, Brightness = 1.5, Size = Fades(0, 0.1, 0.5, 0.28, 1, 0.1), Lifetime = NumberRange.new(4, 7),
		Transparency = Fades(0, 1, 0.3, 0.35, 0.8, 0.4, 1, 1), Speed = NumberRange.new(0.5, 2), Acceleration = V(0, 1.2, 0), EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	Emit("Embers", self.Air, 48, { Texture = SOFT, Color = ColorSequence.new(rgb(255, 150, 60), rgb(180, 24, 8)), LightInfluence = 0, LightEmission = 1, Brightness = 3, Size = Fades(0, 0.5, 1, 0.12), Lifetime = NumberRange.new(4, 7),
		Transparency = Fades(0, 1, 0.15, 0.1, 0.8, 0.3, 1, 1), Speed = NumberRange.new(1, 4), Acceleration = V(1.6, 1.4, 0.8), EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	Emit("Ash", self.Air, 22, { Texture = SMOKE, Color = ColorSequence.new(rgb(30, 26, 26)), LightInfluence = 0, Size = Fades(0, 0.22, 1, 0.16), Lifetime = NumberRange.new(5, 8), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
		Transparency = Fades(0, 1, 0.15, 0.15, 0.85, 0.3, 1, 1), Speed = NumberRange.new(0.5, 2), Acceleration = V(1.2, -1.4, 0.6), EmissionDirection = Enum.NormalId.Bottom, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
end

local warned = false
function Stage.MakeArms(self: any)
	self.Arms = {}
	local assets = ReplicatedStorage:FindFirstChild("BanShow")
	local model = assets and assets:FindFirstChild("Arm")
	if not (model and model:IsA("MeshPart")) then
		if not warned then warn("[BanShow] ReplicatedStorage.BanShow.Arm is missing (tools/studio/ban_show.luau): no hands") end
		warned = true
		return
	end
	local claw = (assets :: Instance):FindFirstChild("Claw")
	for _, side in { 1, -1 } do
		local mesh = model:Clone() :: MeshPart
		mesh.Name = "Arm"
		mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow = true, false, false, false, not self.Low
		mesh.CFrame = CFrame.new(self.Spot.Position - V(0, 400, 0))
		local holder = Make("Model", {}, self.Folder)
		mesh.Parent = holder
		holder:ScaleTo(ARM_LONG / mesh.Size.Y)
		local arm = Arm.new(mesh)
		if claw and claw:IsA("BasePart") then arm:AddClaws(claw, self.Folder) end
		local palm = Part("Palm", Vector3.one, self.Folder)
		local light = Make("PointLight", { Color = LAVA, Range = 50, Brightness = 0, Shadows = false }, palm)
		local smoke = Make("ParticleEmitter", { Name = "Trail", Texture = SMOKE, Color = ColorSequence.new(rgb(60, 18, 10), rgb(14, 8, 8)), LightInfluence = 0, Size = Fades(0, 7, 1, 20), Lifetime = NumberRange.new(1.4, 2.4), Rate = if self.Low then 5 else 14,
			Transparency = Fades(0, 1, 0.15, 0.55, 1, 1), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), Enabled = false }, palm)
		local sparks = Make("ParticleEmitter", { Name = "Torn", Texture = SOFT, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(-1.8), Color = ColorSequence.new(rgb(255, 214, 130), rgb(255, 90, 24)), LightInfluence = 0, LightEmission = 1, Brightness = 2.5, Size = Fades(0, 1.2, 1, 0.1), Lifetime = NumberRange.new(0.8, 1.8), Rate = 0,
			Transparency = Fades(0, 0, 1, 1), Speed = NumberRange.new(40, 100), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, -50, 0), Drag = 1.5, Enabled = false }, palm)

		local foot = Part("Foot", V(30, 1, 26), self.Folder)
		local fire = Make("ParticleEmitter", { Name = "Fire", ZOffset = 5, Texture = FLAMES, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(14, 18), FlipbookStartRandom = true,
			Color = ColorSequence.new(rgb(255, 150, 60), rgb(200, 30, 6)), LightInfluence = 0, LightEmission = 1, Brightness = 2, Size = Fades(0, 6, 0.35, 15, 1, 7), Lifetime = NumberRange.new(0.8, 1.3), Rate = if self.Low then 6 else 16,
			Transparency = Fades(0, 1, 0.15, 0.2, 0.6, 0.4, 1, 1), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(8, 8), Rotation = NumberRange.new(-14, 14), EmissionDirection = Enum.NormalId.Top, Enabled = false }, foot)
		table.insert(self.Arms, { Foot = foot, Fire = fire, Side = side, Arm = arm, Palm = palm, Light = light, Smoke = smoke, Sparks = sparks })
	end
end



function Stage.Take(self: any, model: Model)
	local body: any = Kit.Body(model)
	if not body then return end

	body.Seen = Make("Highlight", { Adornee = model, FillColor = rgb(255, 216, 156), OutlineColor = rgb(255, 236, 196), FillTransparency = 1, OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded, Enabled = false }, self.Folder)
	table.insert(self.Bodies, body)
end

function Stage.DrawBodies(self: any, t: number)
	local count = math.max(#self.Bodies, 1)
	local falling = Ramp(t, At.Rip, At.Rip + 0.3)
	for _, body in self.Bodies do
		if not body.Model.Parent then continue end
		local frame, out, limp = Plan.Body(t, body.Index, count)
		local lit = Hump(t, At.Die, At.Red, At.Rip + 0.4, At.Slam)
		body.Seen.Enabled = lit > 0.01
		body.Seen.FillTransparency, body.Seen.OutlineTransparency = 1 - 0.15 * lit, 1 - 0.75 * lit
		local home = body.Home
		local start = home and Plan.Start(t)
		if home and start then frame, out, limp = CFrame.new(0, start, 0), 0, 0 end
		Kit.Pose(body, (if home and start then home else self.Spot) * frame, Plan.Grow(t), function(name, side)
			local wave = math.noise(t * 1.3, body.Index * 5 + side, #name)
			local fight = Hump(t, At.Quake, At.Quake + 1, At.Slam, At.Slam + 0.1) * math.noise(t * 5, body.Index * 5 + side, #name)
			if name == "Head" then
				return CFrame.Angles(math.rad(26 * out - 30 * limp * (1 - falling) + 16 * fight + Plan.Glance(t)), 0, 0)
			elseif string.find(name, "Arm", 1, true) then
				return CFrame.Angles(math.rad(-10 * out + 40 * fight), 0, side * math.rad(math.max(84 * out, 28 * limp) + 8 * wave + 30 * fight + 120 * falling))
			end
			return CFrame.Angles(math.rad(-12 * out + 10 * wave + 32 * fight), 0, side * math.rad(5 * out + 6 * limp))
		end)
	end
end



function Stage.DrawLight(self: any, t: number, camera: CFrame)
	local strong, wide = Plan.Shaft(t)
	local dying = Ramp(t, At.Die, At.Red)
	local colour = WHITE:Lerp(rgb(255, 120, 60), dying * 0.8)
	for i, shaft in self.Shafts do
		local beam: Beam = shaft.Beam
		beam.Enabled = strong > 0.01
		beam.Width0, beam.Width1 = shaft.Wide * wide * 1.3, shaft.Wide * wide * 2.6
		local clear = 1 - math.min(strong, 1.3) * (if i == 1 then 0.62 else 0.36)
		beam.Transparency = Fades(0, clear, 0.6, clear, 0.95, 1, 1, 1)
		beam.Color = ColorSequence.new(if i == 1 then colour else GOLD:Lerp(rgb(255, 70, 30), dying))
	end
	local top = V(0, 700, 0)
	for i, ray in self.Rays do
		local beam: Beam = ray.Beam
		local angle = i / #self.Rays * 2 * math.pi + t * 0.09
		local swing = 1 + 0.25 * math.noise(t * 0.4, i)
		local show = strong * (1 - dying) * (0.35 + 0.3 * math.noise(t * 0.5, i, 3))
		beam.Enabled = show > 0.01
		;(beam.Attachment1 :: Attachment).CFrame = CFrame.new(top + V(math.cos(angle), 0, math.sin(angle)) * 40)
		;(beam.Attachment0 :: Attachment).CFrame = CFrame.new(math.cos(angle) * 210 * swing, -240, math.sin(angle) * 210 * swing)
		beam.Width0, beam.Width1 = ray.Wide * 2.2, ray.Wide * 0.8
		beam.Transparency = NumberSequence.new(1 - math.clamp(show * 0.6, 0, 1))
	end
	local pool = strong * (1 - 0.6 * dying) * (1 - Ramp(t, At.Open, At.Open + 0.5))
	Show(self.Pool, pool * 0.8)
	self.Pool.Part.CFrame = self.Spot * CFrame.new(0, 0.3, 0)
	self.Pool.Part.Size = V(90 * wide, 0.1, 90 * wide)

	local body = Plan.Body(t, 1, 1).Position
	local glory = Hump(t, At.Lift, At.Stop, At.Die, At.Die + 0.9)
	self.Glory.Enabled = glory > 0.01
	self.Glory.Adornee.CFrame = CFrame.new(0, body.Y, 0)
	self.Glory.Size = UDim2.fromScale(26 + 60 * glory, 26 + 60 * glory)
	self.GloryPicture.Rotation = t * 7
	self.GloryPicture.ImageTransparency = 1 - 0.8 * glory
	self.GloryGlow.ImageTransparency = 1 - 0.35 * glory
	self.Glow.Brightness = 5 * math.min(strong, 1)
	self.Glow.Color = GOLD:Lerp(LAVA, dying)


	local tug = 0
	for _, at in Plan.Tugs do tug = math.max(tug, Hump(t, at - 0.25, at + 0.05, at + 0.35, at + 0.8)) end
	for i, strand in self.Strands do
		local side = if i % 2 == 0 then 1 else -1
		local palm = Plan.Hand(side, t)
		local show = if palm then tug else 0
		strand.Beam.Enabled = show > 0.02
		if palm and show > 0.02 then
			local lift = 14 + 13 * i
			strand.From.CFrame = CFrame.new(palm) * CFrame.Angles(0, 0, math.pi / 2)
			strand.To.CFrame = CFrame.new(0, palm.Y + lift, 0) * CFrame.Angles(0, 0, math.pi / 2)
			strand.Beam.CurveSize0, strand.Beam.CurveSize1 = lift * 0.5 + 9 * math.noise(t * 3, i), lift * 0.6
			strand.Beam.Width0, strand.Beam.Width1 = 2.5, 12
			strand.Beam.Transparency = Fades(0, 1 - 0.9 * show, 0.7, 1 - 0.7 * show, 1, 1)
		end
	end
	self.Air.CFrame = CFrame.new(camera.Position)
end

function Stage.DrawSky(self: any, t: number)
	local spot: CFrame = self.Spot
	local heaven = Hump(t, At.Gold, At.Lift + 0.5, At.Die, At.Red)
	for i, ring in self.Rings do
		Show(ring.Flat, heaven * (if i == 1 then 0.75 else 0.6))
		local open = 0.7 + 0.3 * Ramp(t, At.Gold, At.Stop)
		ring.Flat.Part.CFrame = spot * CFrame.new(0, ring.Up, 0) * CFrame.Angles(0, t * ring.Turn, 0)
		ring.Flat.Image.Size, ring.Flat.Image.Position = UDim2.fromScale(open, open), UDim2.fromScale((1 - open) / 2, (1 - open) / 2)
	end
	local hell = Hump(t, At.Red, At.Red + 2, At.Shut - 0.2, At.Home)
	for i, swirl in self.Swirls do
		Show(swirl.Flat, hell * (if i == 1 then 0.8 else 0.7))
		swirl.Flat.Part.CFrame = spot * CFrame.new(0, swirl.Up, 0) * CFrame.Angles(0, -t * swirl.Turn - 1.5 * Ramp(t, At.Grab, At.Slam), 0)
	end
	for i, shock in self.Shocks do
		local since = t - Plan.Tugs[i] - 0.1
		local show = if since > 0 and since < 1.3 then (1 - since / 1.3) ^ 1.5 else 0
		local size = 20 + 420 * (1 - math.exp(-math.max(since, 0) * 2.2))
		for _, flat in { shock.High, shock.Low } do
			Show(flat, show * 0.8)
			if show > 0 then
				flat.Part.Size = V(size, 0.1, size)
				flat.Part.CFrame = spot * CFrame.new(0, 88, 0) * CFrame.Angles(math.rad(6 * (i - 2)), 0, math.rad(5))
				flat.Image.ImageColor3 = rgb(255, 214, 150):Lerp(BLOOD, math.clamp(since, 0, 1))
			end
		end
	end
	local since = if t >= At.Boom then t - At.Boom else t - At.Slam
	local blast = if since > 0 and since < 1.2 then (1 - since / 1.2) ^ 2 else 0
	Show(self.Blast, blast * 0.7)
	if blast > 0 then
		local size = 40 + 260 * (1 - math.exp(-since * 2.6))
		self.Blast.Part.Size = V(size, 0.1, size)
		self.Blast.Part.CFrame = spot * CFrame.new(0, 1.2, 0)
		self.Blast.Image.ImageColor3 = if t >= At.Boom then rgb(150, 130, 116) else rgb(255, 120, 50)
	end
	local glow, which = Plan.Bolt(t)
	for i, bolt in self.Bolts do
		local on = i == which and glow > 0.02
		bolt.Gui.Enabled = on
		if on then bolt.Glow.ImageTransparency, bolt.Fork.ImageTransparency = 1 - 0.55 * glow, 1 - 0.6 * glow end
	end
end

function Stage.DrawGround(self: any, t: number, camera: CFrame)
	local spot: CFrame = self.Spot
	local run, glow = Plan.Cracks(t)
	local reached = run * self.Cracks.Reach
	local hollow = Plan.Hole(t) * PIT * 0.92
	self.Cracks:Draw(run, glow, hollow)

	for _, burn in self.Burns do Show(burn.Flat, math.clamp((reached - burn.From) / 12, 0, 1) * glow * 0.85) end

	local hole = Plan.Hole(t)
	local pit = self.Pit
	pit.Gui.Enabled = hole > 0.01
	local flicker = math.noise(t * 5, 8)
	self.PitLight.Brightness = hole * (11 + 3 * flicker)
	self.Fire.Enabled = hole > 0.01
	local from = spot:PointToObjectSpace(camera.Position)
	local above = math.atan2(from.Y, V(from.X, 0, from.Z).Magnitude)
	self.FireGlow.ImageTransparency = 1 - hole * (0.36 + 0.08 * flicker) * (1 - Ramp(above, 0.15, 0.5))
	if hole > 0.01 then
		local size = PIT * 2 * hole
		pit.Part.Size = V(size, 0.1, size)
		pit.Part.CFrame = spot * CFrame.new(0, 0.32, 0)

		local eye = spot:PointToObjectSpace(camera.Position)
		local high = math.max(eye.Y, 0.5)
		local function Put(frame: GuiObject, wide: number, off: Vector3, deep: number): number
			local scale = high / (high + deep)
			local x, z = eye.X * (1 - scale) + off.X * PIT * hole * scale, eye.Z * (1 - scale) + off.Z * PIT * hole * scale
			frame.Position = UDim2.fromScale(0.5 - z / size, 0.5 + x / size)
			frame.Size = UDim2.fromScale(wide * scale, wide * scale)
			return scale
		end
		Put(pit.Floor, 1, Vector3.zero, 56)
		for _, ledge in self.Ledges do Put(ledge.Frame, ledge.Wide, ledge.Off, ledge.Deep * hole) end
		pit.Floor.ImageTransparency = 0.12 + 0.2 * math.noise(t * 2, 3)
	end

	for _, slab in self.Slabs do
		local since = t - At.Open - slab.Late
		if since <= 0 or t >= Plan.Length then
			slab.Part.CFrame = spot * CFrame.new(0, -40, 0)
			continue
		end
		local open = Plan.Hole(t - slab.Late * 0.5 * (1 - Ramp(t, At.Shut - 0.5, At.Shut)))
		local up = Ramp(since, 0, 0.45) * (1 - Ramp(t, At.Boom - 0.25, At.Boom + 0.1))
		local shake = V(math.noise(t * 14, slab.Angle), math.noise(t * 14, slab.Angle, 4), 0) * 0.5 * Plan.Quake(t)
		local far = math.max(PIT * open + slab.Size.Z * 0.22, slab.Size.Z * 0.4)
		slab.Part.CFrame = spot * CFrame.Angles(0, -slab.Angle, 0) * CFrame.new(far, -slab.Size.Y * 1.3 + (slab.Size.Y * 1.25 + slab.Up) * up, 0) * CFrame.new(shake)
			* CFrame.Angles(0, slab.Lean, slab.Tilt * (0.25 + 0.75 * open) * up) * CFrame.Angles(0, math.pi / 2, 0)
	end
	local quake = Plan.Quake(t)
	for i, bit in self.Loose do
		local crack = bit.Crack
		local out = math.clamp((reached - crack.From) / 6, 0, 1) * (1 - Ramp(t, At.Boom, At.Home + 0.6))
		if out <= 0 or crack.Near < hollow then
			bit.Part.CFrame = spot * CFrame.new(0, -40, 0)
		else
			local hop = math.abs(math.sin(t * (9 + i % 5) + i)) * math.min(quake * 2.2, 1.6) * (0.5 + 0.5 * math.noise(t * 2, i))
			bit.Part.CFrame = spot * CFrame.new(crack.Start + V(bit.Off, bit.Size * (0.9 * out - 0.65) + hop, bit.Off)) * CFrame.Angles(hop * 0.4, bit.Turn, hop * 0.3)
		end
	end
	for _, stone in self.Stones do
		local since = t - stone.At
		local y = -2 + stone.High * since - 50 * since * since
		if since <= 0 or y < -3 then
			stone.Part.CFrame = spot * CFrame.new(0, -40, 0)
		else
			local far = 6 + stone.Out * since
			stone.Part.CFrame = spot * CFrame.new(math.cos(stone.Angle) * far, y, math.sin(stone.Angle) * far) * CFrame.Angles(stone.Spin.X * since, stone.Spin.Y * since, stone.Spin.Z * since)
		end
	end
end

function Stage.DrawArms(self: any, t: number, live: boolean)
	local spot: CFrame = self.Spot
	for _, one in self.Arms do
		local palm, way, face, closed, grip = Plan.Hand(one.Side, t)
		local up = palm ~= nil
		one.Smoke.Enabled = live and up
		one.Fire.Enabled = live and up
		one.Light.Brightness = if up then 3 else 0
		if not palm then
			one.Arm:Hide(spot.Position - V(0, 400, 0))
			continue
		end

		local wrist = palm - way * one.Arm.Hand * 0.5
		local through = V(one.Side * 10, math.min(wrist.Y - 25, 0), 0)
		local shoulder = wrist - (wrist - through).Unit * (one.Arm.Upper + one.Arm.Fore) * 0.98
		one.Arm:Pose(spot * shoulder, spot * palm, spot:VectorToWorldSpace(way), spot:VectorToWorldSpace(face), closed, spot:VectorToWorldSpace(V(one.Side * 0.6, 0, -0.8)), t, grip, Plan.GRIP)
		one.Palm.CFrame = spot * CFrame.new(palm + face * 6)
		one.Foot.CFrame = spot * CFrame.new(one.Side * 11, 0.5, 0)
	end
end

local BURSTS: { { any } } = {
	{ At.Quake + 0.1, "Dust", 14 }, { At.Open, "Dust", 26 }, { At.Open + 0.6, "Dust", 20 }, { At.Open + 1.2, "Dust", 24 }, { At.Open + 1.2, "Sparks", 40 },
	{ At.Edge, "Dust", 26 }, { At.Slam, "Dust", 40 }, { At.Slam, "Sparks", 60 }, { At.Boom, "Dust", 44 }, { At.Boom + 0.05, "Sparks", 14 } }


function Stage.UnderRoof(self: any, camera: CFrame): boolean
	if os.clock() - self.RoofAt < 0.3 then return self.Roofed end
	self.RoofAt = os.clock()
	local player = Players.LocalPlayer
	local character = player and player.Character
	self.RoofRays.FilterDescendantsInstances = if character then { character } else {}
	local roofed = workspace:Raycast(camera.Position, V(0, 80, 0), self.RoofRays) ~= nil
	if roofed and not self.Roofed then
		for _, name in { "Motes", "Embers", "Ash" } do self.Emitters[name]:Clear() end
	end
	self.Roofed = roofed
	return roofed
end

function Stage.DrawSmoke(self: any, t: number, camera: CFrame)
	local on = self.Emitters
	local open = not self:UnderRoof(camera)
	on.Motes.Enabled = open and t > At.Gold and t < At.Stop
	on.Embers.Enabled = open and t > At.Red and t < At.Boom
	on.Ash.Enabled = open and t > At.Red + 0.6 and t < At.Boom
	on.Fumes.Enabled = t > At.Open + 0.4 and t < At.Shut
	on.Sparks.Enabled = t > At.Open + 0.4 and t < At.Shut + 0.4
	on.Dust.Enabled = t > At.Quake and t < At.Wide or t > At.Shut and t < At.Boom
	local many = if self.Low then 0.4 else 1
	if self.Last >= 0 and t - self.Last < 0.5 then
		for _, burst in BURSTS do
			if self.Last < burst[1] and t >= burst[1] then on[burst[2]]:Emit(math.ceil(burst[3] * many)) end
		end
		for _, tug in Plan.Tugs do
			if self.Last < tug and t >= tug then
				for _, one in self.Arms do one.Sparks:Emit(math.ceil(36 * many)) end
			end
		end
	end
	self.Last = t
end

function Stage.Draw(self: any, t: number, camera: CFrame)
	self:DrawBodies(t)
	self:DrawLight(t, camera)
	self:DrawSky(t)
	self:DrawGround(t, camera)
	self:DrawArms(t, true)
	self:DrawSmoke(t, camera)
end

function Stage.Destroy(self: any)
	self.Folder:Destroy()
	table.clear(self.Bodies)
end

return Stage
