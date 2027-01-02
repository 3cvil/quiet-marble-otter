--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arm = require(script.Parent.Parent.Arm)
local Kit = require(script.Parent.Parent.Kit)
local First = require(script.Parent.Parent.Plan)
local Plan = require(script.Parent.Plan)

local Stage = {}
Stage.__index = Stage

local At, Ramp, Hump = Plan.At, First.Ramp, First.Hump
local Make, Part, Fades, Flat, Lay = Kit.Make, Kit.Part, Kit.Fades, Kit.Flat, Kit.Lay
local rgb, V = Color3.fromRGB, Vector3.new
local FOAM, DEEP = rgb(222, 240, 240), rgb(6, 26, 32)
Stage.Pictures = { Kit.PUFFS, Kit.SOFT, Kit.RING, Kit.CLOUD_RING, Kit.SWIRL, Kit.SHEET, Kit.CROWN, Kit.TWIST }

local ARM_LONG = 165
local FALL = 1.15
local RINGS = 7


function Stage.new(parent: Instance, spot: CFrame, low: boolean, water: CFrame?)
	local self = setmetatable({ Spot = spot, Water = water or spot, Low = low, Last = -1, Bodies = {} :: { any }, Emitters = {} :: { [string]: ParticleEmitter } }, Stage)
	self.Folder = Make("Folder", { Name = "BanStage" }, parent)
	self.Anchor, self.Other = Part("Anchor", Vector3.one, self.Folder), Part("Water", Vector3.one, self.Folder)
	self.Anchor.CFrame, self.Other.CFrame = spot, self.Water
	for _, make in { self.MakePool, self.MakeWater, self.MakeArms, self.MakeUnder } do
		make(self)
		task.wait()
	end
	return self
end

local function Liquid(name: string, size: Vector3, colour: Color3, clear: number, parent: Instance): BasePart
	local part = Part(name, size, parent)
	part.Material, part.Color, part.Transparency, part.Reflectance = if clear > 0 then Enum.Material.Glass else Enum.Material.SmoothPlastic, colour, clear, 0.08
	return part
end


function Stage.MakePool(self: any)
	self.Sheets = {}
	for i = 1, if self.Low then 5 else 9 do
		local sheet = Liquid("Pool", V(0.1, 1, 1), DEEP, 0, self.Folder);
		(sheet :: Part).Shape = Enum.PartType.Cylinder
		local angle = i * 2.4
		local far = if i == 1 then 0 else 0.34 + 0.34 * Kit.Chance(i)
		table.insert(self.Sheets, { Part = sheet, At = V(math.cos(angle), 0, math.sin(angle)) * far, Wide = if i == 1 then 1.45 else 0.55 + 0.5 * Kit.Chance(i + 5), Late = if i == 1 then 0 else 0.25 * Kit.Chance(i + 11), Up = 0.1 })
	end
	self.Hollow = Flat("Hollow", 1, Kit.SOFT, Enum.NormalId.Top, 0.6, self.Folder)
	self.Hollow.Image.ImageColor3 = rgb(0, 5, 8)
	self.Ripples = {}
	for i = 1, 3 do
		local flat = Flat("Ripple" .. i, 1, Kit.RING, Enum.NormalId.Top, 0.9, self.Folder)
		flat.Image.ImageColor3 = rgb(110, 150, 205)
		self.Ripples[i] = flat
	end
end

function Stage.MakeWater(self: any)
	local low = self.Low
	self.Foams = {}
	for i = 1, RINGS do
		local flat = Flat("Foam" .. i, 1, Kit.CLOUD_RING, Enum.NormalId.Top, 1, self.Folder)
		flat.Image.ImageColor3 = FOAM
		self.Foams[i] = flat
	end
	self.Collars = {}
	for i = 1, 2 do
		local flat = Flat("Collar" .. i, 1, Kit.CLOUD_RING, Enum.NormalId.Top, 1.1, self.Folder)
		flat.Image.ImageColor3 = FOAM
		self.Collars[i] = flat
	end
	self.Dome = Liquid("Swell", Vector3.one, rgb(38, 86, 96), 0.12, self.Folder)
	Make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, self.Dome)
	self.Whirls = {}
	for i, ring in { { 132, Kit.SWIRL, rgb(14, 44, 52), 0.9 }, { 96, Kit.SWIRL, FOAM, 1.5 }, { 46, Kit.SWIRL, rgb(176, 212, 214), 2.9 }, { 30, Kit.SOFT, rgb(0, 8, 12), 0 } } do
		local flat = Flat("Whirl" .. i, 1, ring[2] :: string, Enum.NormalId.Top, 1, self.Folder)
		flat.Image.ImageColor3 = ring[3] :: Color3
		table.insert(self.Whirls, { Flat = flat, Size = ring[1], Turn = ring[4] })
	end

	self.Crowns = {}
	for i = 1, 2 do
		local plumes = {}
		local function Plume(picture: string): any
			local plume = Kit.Arc(self.Other, picture, rgb(226, 240, 242), 1.5)
			plume.Beam.LightEmission, plume.Beam.LightInfluence, plume.Beam.Segments = 0.12, 0.55, 8
			return plume
		end
		for n = 1, if low then 4 else 8 do table.insert(plumes, Plume(if n % 3 == 0 then Kit.TWIST else Kit.SHEET)) end
		local splat = Flat("Splat" .. i, 1, Kit.CROWN, Enum.NormalId.Top, 1.5, self.Folder)
		splat.Image.ImageColor3 = FOAM
		self.Crowns[i] = { Plumes = plumes, Middle = Plume(Kit.TWIST), Splat = splat }
	end

	local function Emit(name: string, size: Vector3, rate: number, props: { [string]: any })
		local part = Part(name, size, self.Folder)
		part.CFrame = self.Water
		self.Emitters[name] = Kit.Emitter(name, part, rate, low, props)
		return part
	end
	Emit("Burst", V(16, 1, 16), 0, { Texture = Kit.SMOKE, Color = ColorSequence.new(rgb(236, 246, 246), rgb(170, 200, 204)), LightInfluence = 0.3, Size = Fades(0, 5, 0.4, 15, 1, 27), Lifetime = NumberRange.new(1, 2.1),
		Transparency = Fades(0, 0.15, 0.4, 0.45, 1, 1), Speed = NumberRange.new(38, 95), SpreadAngle = Vector2.new(24, 24), Acceleration = V(0, -75, 0), Drag = 0.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) })

	Emit("Torn", V(14, 1, 14), 0, { Texture = Kit.SHEET, Color = ColorSequence.new(rgb(240, 250, 250), rgb(196, 220, 224)), LightInfluence = 0.55, LightEmission = 0.1, Size = Fades(0, 5, 0.5, 15, 1, 22), Lifetime = NumberRange.new(0.9, 1.7),
		Transparency = Fades(0, 0.1, 0.55, 0.3, 1, 1), Speed = NumberRange.new(45, 100), SpreadAngle = Vector2.new(32, 32), Acceleration = V(0, -90, 0), Drag = 0.4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120) })
	Emit("Drops", V(16, 1, 16), 0, { Texture = Kit.SOFT, Color = ColorSequence.new(rgb(230, 244, 246)), LightInfluence = 0.5, LightEmission = 0.25, Size = Fades(0, 0.9, 1, 0.25), Lifetime = NumberRange.new(1.2, 2.6),
		Transparency = Fades(0, 0.1, 0.8, 0.35, 1, 1), Speed = NumberRange.new(45, 130), SpreadAngle = Vector2.new(38, 38), Acceleration = V(0, -95, 0), Drag = 0.3, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fades(0, 1.4, 1, 0.6) })
	self.MistPart = Emit("Mist", V(70, 4, 70), 12, { Texture = Kit.SMOKE, Color = ColorSequence.new(rgb(196, 214, 216)), LightInfluence = 0.7, Size = Fades(0, 9, 1, 26), Lifetime = NumberRange.new(3, 5),
		Transparency = Fades(0, 1, 0.3, 0.8, 0.7, 0.86, 1, 1), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(60, 60), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10) })
	self.MistPart.CFrame *= CFrame.new(0, 9, 0)
	Emit("Bubbles", V(20, 1, 20), 34, { Texture = Kit.RING, Color = ColorSequence.new(rgb(180, 212, 255)), LightInfluence = 0.4, Size = Fades(0, 0.3, 0.7, 1.5, 1, 2), Lifetime = NumberRange.new(0.5, 1.1),
		Transparency = Fades(0, 0.3, 0.7, 0.4, 1, 1), Speed = NumberRange.new(0.2, 1.4), SpreadAngle = Vector2.new(50, 50) })

	local street = Part("Street", V(52, 1, 52), self.Folder)
	street.CFrame = self.Spot * CFrame.new(0, 0.6, 0)
	self.Emitters.Creep = Kit.Emitter("Creep", street, 15, low, { Texture = Kit.SMOKE, Color = ColorSequence.new(rgb(150, 178, 176)), LightInfluence = 0.8, Size = Fades(0, 6, 1, 17), Lifetime = NumberRange.new(3, 5),
		Transparency = Fades(0, 1, 0.3, 0.72, 0.7, 0.8, 1, 1), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(85, 85), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10) })
	local pool = Part("Slosh", V(10, 1, 10), self.Folder)
	pool.CFrame = self.Spot * CFrame.new(0, 0.5, 0)
	self.Emitters.Slosh = Kit.Emitter("Slosh", pool, 0, low, { Texture = Kit.SMOKE, Color = ColorSequence.new(rgb(196, 216, 216), rgb(120, 150, 152)), LightInfluence = 0.7, Size = Fades(0, 1.4, 1, 6), Lifetime = NumberRange.new(0.6, 1.3),
		Transparency = Fades(0, 0.3, 1, 1), Speed = NumberRange.new(14, 36), SpreadAngle = Vector2.new(38, 38), Acceleration = V(0, -60, 0), Rotation = NumberRange.new(0, 360) })
end

local warned = false
function Stage.MakeArms(self: any)
	self.Arms = {}
	local assets, pieces = ReplicatedStorage:FindFirstChild("BanShow"), ReplicatedStorage:FindFirstChild("ShowPieces")
	local model = pieces and pieces:FindFirstChild("SeaArm") or assets and assets:FindFirstChild("Arm")
	if not (model and model:IsA("MeshPart")) then
		if not warned then warn("[BanShow] ReplicatedStorage.ShowPieces.SeaArm is missing (tools/studio/show_pieces.luau): no hands") end
		warned = true
		return
	end
	for _, side in { 1, -1 } do
		local mesh = model:Clone() :: MeshPart
		mesh.Name = "Arm"
		mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow = true, false, false, false, not self.Low
		mesh.CFrame = CFrame.new(self.Spot.Position - V(0, 400, 0))
		local holder = Make("Model", {}, self.Folder)
		mesh.Parent = holder
		holder:ScaleTo(ARM_LONG / mesh.Size.Y)
		local arm = Arm.new(mesh)
		local weeds = {}
		for i = 1, if self.Low then 2 else 5 do
			local weed = Kit.Clone("Weed", self.Folder, { Name = "Weed", Material = Enum.Material.Fabric, Color = if i % 2 == 0 then rgb(34, 58, 34) else rgb(62, 78, 36) })
			if weed then
				weed.Size *= (11 + 7 * Kit.Chance(i)) / math.max(weed.Size.Y, 0.1)
				table.insert(weeds, { Part = weed, Angle = i * 1.3 + side, High = weed.Size.Y })
			end
		end
		local palm = Part("Palm", V(16, 5, 16), self.Folder)
		local run = Kit.Emitter("Run", palm, 70, self.Low, { Texture = Kit.SOFT, Color = ColorSequence.new(rgb(214, 234, 236)), LightInfluence = 0.6, LightEmission = 0.15, Size = Fades(0, 0.3, 1, 0.2), Lifetime = NumberRange.new(1, 1.7),
			Transparency = Fades(0, 1, 0.1, 0.45, 0.8, 0.55, 1, 1), Speed = NumberRange.new(5, 12), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(12, 12), Acceleration = V(0, -70, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fades(0, 1.5, 1, 2.6),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })

		local sheets = {}
		for i = 1, if self.Low then 1 else 3 do
			local a, b = Make("Attachment", {}, self.Other), Make("Attachment", {}, self.Other)
			table.insert(sheets, { From = a, To = b, Beam = Make("Beam", { Attachment0 = a, Attachment1 = b, Texture = Kit.SMOKE, TextureMode = Enum.TextureMode.Wrap, TextureLength = 22, TextureSpeed = 2.2, FaceCamera = true, LightInfluence = 0.6,
				LightEmission = 0.1, Segments = 4, Color = ColorSequence.new(FOAM, rgb(176, 206, 210)), Enabled = false }, self.Other) })
		end
		local light = Make("PointLight", { Color = rgb(150, 196, 204), Range = 60, Brightness = 0, Shadows = false }, Make("Attachment", {}, self.Other))
		table.insert(self.Arms, { Light = light, Side = side, Arm = arm, Palm = palm, Run = run, Weeds = weeds, Sheets = sheets, Wet = 0 })
	end
end


function Stage.MakeUnder(self: any)
	self.Rays = {}
	for i = 1, if self.Low then 3 else 6 do
		local beam = Make("Beam", { Attachment0 = Make("Attachment", {}, self.Other), Attachment1 = Make("Attachment", {}, self.Other), Texture = Kit.SOFT, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, FaceCamera = true, LightEmission = 1,
			LightInfluence = 0, Segments = 1, Color = ColorSequence.new(rgb(120, 220, 224)), Enabled = false }, self.Other)
		self.Rays[i] = beam
	end
	local air = Part("Breath", V(3, 2, 3), self.Folder)
	self.Breath = air
	self.Emitters.Breath = Kit.Emitter("Breath", air, 46, self.Low, { Texture = Kit.RING, Color = ColorSequence.new(rgb(176, 210, 255)), LightEmission = 0.5, Size = Fades(0, 0.12, 1, 0.75), Lifetime = NumberRange.new(1.2, 2.4),
		Transparency = Fades(0, 0.15, 0.8, 0.4, 1, 1), Speed = NumberRange.new(5, 13), SpreadAngle = Vector2.new(26, 26), Acceleration = V(0, 9, 0) })
	local silt = Part("Silt", V(70, 50, 70), self.Folder)
	self.Silt = silt
	self.Emitters.Silt = Kit.Emitter("Silt", silt, 40, self.Low, { Texture = Kit.SOFT, Color = ColorSequence.new(rgb(150, 206, 204)), LightEmission = 0.4, Size = Fades(0, 0.08, 0.5, 0.2, 1, 0.08), Lifetime = NumberRange.new(2, 4),
		Transparency = Fades(0, 1, 0.3, 0.5, 0.8, 0.6, 1, 1), Speed = NumberRange.new(0.5, 3), SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
end



function Stage.Take(self: any, model: Model)
	local body = Kit.Body(model)
	if body then table.insert(self.Bodies, body) end
end


function Stage.BodyAt(self: any, t: number, body: any, count: number): (CFrame, number, number)
	local frame, fight, limp = Plan.Body(t, body.Index, count)
	if Plan.InWater(t) then return self.Water * frame, fight, limp end
	if body.Home and t < At.Hide then return body.Home * CFrame.new(0, 0.04 * math.sin(t * 2.2), 0), 0, 0 end
	return self.Spot * CFrame.new(0, Plan.STAND, 0) * frame, fight, limp
end

function Stage.DrawBodies(self: any, t: number, count: number)
	for _, body in self.Bodies do
		if not body.Model.Parent then continue end
		local at, fight, limp = self:BodyAt(t, body, count)
		local down = 26 * Hump(t, 1.4, 2.4, At.Horn - 0.4, At.Horn + 0.2)
		Kit.Pose(body, at, 1, function(name, side)
			local kick = math.noise(t * 4.6, body.Index * 5 + side, #name) * fight
			local drift = math.noise(t * 0.7, body.Index * 3 + side, #name)
			if name == "Head" then return CFrame.Angles(math.rad(-down + 22 * kick - 30 * limp + 14 * Hump(t, At.Horn, At.Horn + 0.6, At.Close, At.Pull)), math.rad(30 * drift * Hump(t, At.Horn, At.Horn + 1, At.Close, At.Pull)), 0) end
			if string.find(name, "Arm", 1, true) then
				return CFrame.Angles(math.rad(70 * kick + 60 * limp + 20 * drift * limp), 0, side * math.rad(34 * fight + 50 * kick + 46 * limp + 5 * drift + 3))
			end
			return CFrame.Angles(math.rad(46 * kick - 16 * limp + 16 * drift * limp), 0, side * math.rad(8 * fight + 10 * limp))
		end)
	end
end



function Stage.DrawPool(self: any, t: number, count: number)
	local wide, deep = Plan.Pool(t)
	local home = self.Bodies[1] and self.Bodies[1].Home
	local place = if home and t < At.Hide then CFrame.new(home.Position - V(0, Plan.STAND, 0)) else self.Spot
	local across = Plan.POOL * (if count > 1 then 1.7 else 1)
	for _, sheet in self.Sheets do
		local size = across * sheet.Wide * math.max(wide - sheet.Late * (1 - wide), 0)
		if size < 0.3 then
			sheet.Part.CFrame = self.Spot * CFrame.new(0, -40, 0)
			continue
		end
		sheet.Part.Size = V(0.1, size, size)
		sheet.Part.CFrame = place * CFrame.new(sheet.At * across * wide + V(0, sheet.Up, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
	Lay(self.Hollow, place * CFrame.new(0, 0.32, 0), across * 1.75 * wide, deep * 0.95)
	for i, flat in self.Ripples do
		local into = (t * 0.42 + i / 3) % 1
		Lay(flat, place * CFrame.new(0, 0.34 + i * 0.01, 0), 2 + across * 1.9 * wide * into, 0.5 * math.sin(into * math.pi) * math.min(wide * 4, 1))
	end
end


function Stage.DrawBreaks(self: any, t: number, count: number)
	local water: CFrame = self.Water
	local n = #Plan.Breaks
	for i, flat in self.Foams do
		local solid, size, at = 0, 1, water
		for k = i, n, RINGS do
			local one = Plan.Breaks[k]
			local since = t - one.At
			if since > 0 and since < 3.4 then
				solid, size = 0.85 * one.Strong * (1 - since / 3.4) ^ 1.3, 22 + 150 * one.Strong * (1 - math.exp(-since * 0.85))
				at = self:Place(one.At, 1, count)
			end
		end
		Lay(flat, at * CFrame.new(0, 0.3 + i * 0.03, 0) * CFrame.Angles(0, i * 1.3, 0), size, solid)
	end
	for i, crown in self.Crowns do
		local best, x = nil, 0
		for k = i, n, 2 do
			local one = Plan.Breaks[k]
			local long = FALL * (0.8 + 0.5 * one.Strong)
			if t > one.At and t < one.At + long then best, x = one, (t - one.At) / long end
		end
		if not best then
			for _, plume in crown.Plumes do plume:Off() end
			crown.Middle:Off()
			Kit.Show(crown.Splat, 0)
			continue
		end
		local base: CFrame = self.Other.CFrame:ToObjectSpace(self:Place(best.At, 1, count))
		local strong = best.Strong
		local up = 1 - (1.62 * x - 0.72) ^ 2 / 0.52
		local solid = math.min(x * 14, 1) * (1 - x ^ 3)
		for k, plume in crown.Plumes do
			local own = 0.6 + 0.7 * Kit.Chance(k * 3 + i)
			local out = base * CFrame.Angles(0, (k + 0.6 * Kit.Chance(k + i * 7)) / #crown.Plumes * 2 * math.pi, 0)
			local round = 8 + 7 * strong
			local high = (22 + 40 * strong) * own * math.max(up, 0.05)
			local a, b = out * V(round, -5, 0), out * V(round + (12 + 30 * strong) * x * own + 4, high, 0)
			plume:Set(a, b, (24 + 26 * strong) * own * (0.55 + 0.6 * x), solid * 0.62, 400, out:VectorToWorldSpace(V(-4, high * 0.18, 0)))
		end
		local tall = (34 + 62 * strong) * math.max(1 - (1.5 * x - 0.62) ^ 2 / 0.42, 0.04)
		crown.Middle:Set(base * V(0, -8, 0), base * V(2, tall, 1), (30 + 26 * strong) * (0.6 + 0.4 * x), solid * (if best.Up then 0.4 else 0.7), 400)
		Lay(crown.Splat, self:Place(best.At, 1, count) * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, i * 2 + strong, 0), (40 + 90 * strong) * (1 - math.exp(-x * 4)) + 10, solid * 0.8)
	end
end


function Stage.Place(self: any, t: number, index: number, count: number): CFrame
	local at = Plan.Body(math.max(t, At.Sink), index, count).Position
	return self.Water * CFrame.new(at.X, 0, at.Z)
end

function Stage.DrawWater(self: any, t: number, count: number)
	local water: CFrame = self.Water
	local swell = Plan.Swell(t)
	self.Dome.Transparency = if swell > 0.01 then 0.15 + 0.5 * Ramp(t, At.Burst - 0.05, At.Burst + 0.3) else 1
	self.Dome.Size = V(72 + 26 * swell, math.max(26 * swell, 0.1), 72 + 26 * swell)
	self.Dome.CFrame = self:Place(At.Burst, 1, count) * CFrame.new(0, if swell > 0.01 then -1.5 else -60, 0)
	local spin = Plan.Swirl(t)
	for i, whirl in self.Whirls do
		Lay(whirl.Flat, water * CFrame.new(0, 0.26 + i * 0.05, 0) * CFrame.Angles(0, -t * whirl.Turn, 0), whirl.Size * (0.45 + 0.55 * spin) * (1 - 0.35 * Ramp(t, 27.4, At.Still)), spin * (if i == 4 then 1 elseif i == 1 then 0.8 else 0.5))
	end
	self:DrawBreaks(t, count)
end

function Stage.DrawArms(self: any, t: number, count: number)
	local wet = Plan.InWater(t)
	local place: CFrame = if wet then self.Water else self.Spot
	for i, one in self.Arms do
		local palm, way, face, closed = Plan.Hand(one.Side, t, count)
		if not palm then
			one.Arm:Hide(self.Spot.Position - V(0, 400, 0))
			for _, weed in one.Weeds do weed.Part.CFrame = CFrame.new(self.Spot.Position - V(0, 400, 0)) end
			for _, sheet in one.Sheets do sheet.Beam.Enabled = false end
			Lay(self.Collars[i], place, 1, 0)
			one.Run.Enabled, one.Light.Brightness = false, 0
			continue
		end
		local wrist = palm - way * one.Arm.Hand * 0.5

		local through = V(wrist.X * 0.75 + one.Side * (if wet then 10 else 3), math.min(wrist.Y - 40, -20), wrist.Z + (if wet then 8 else 3))
		local shoulder = wrist - (wrist - through).Unit * (one.Arm.Upper + one.Arm.Fore) * 0.97
		one.Arm:Pose(place * shoulder, place * palm, place:VectorToWorldSpace(way), place:VectorToWorldSpace(face), closed, place:VectorToWorldSpace(V(one.Side * 0.6, 0, 0.8)), t)
		one.Palm.CFrame = place * CFrame.new(palm)
		one.Light.Parent.Position = self.Other.CFrame:PointToObjectSpace(place * (palm + V(-one.Side * 12, if wet then -6 else 8, -30)))
		one.Light.Brightness = (if wet then 1.7 else 0.6) * Ramp(palm.Y, -8, 6)
		local ring: CFrame = one.Arm.Ring
		for n, weed in one.Weeds do
			local round = ring * CFrame.Angles(0, weed.Angle, 0) * CFrame.new(0, -1 - 16 * Kit.Chance(n * 7 + i), one.Arm.Hand * 0.28)
			if place:PointToObjectSpace(round.Position).Y < weed.High then
				weed.Part.CFrame = CFrame.new(self.Spot.Position - V(0, 400, 0))
				continue
			end
			weed.Part.CFrame = CFrame.new(round.Position) * CFrame.Angles(math.pi + 0.3 * math.noise(t * 1.1, n, i), weed.Angle, 0.3 * math.noise(t * 1.3, i, n)) * CFrame.new(0, weed.High * 0.4, 0)
		end

		local above = palm.Y > 1
		local dry = 0
		if above then
			for back = 0.1, 3, 0.1 do
				local before = Plan.Hand(one.Side, t - back, count)
				if not before or before.Y < 1 or Plan.InWater(t - back) ~= wet then break end
				dry = back
			end
		end
		local pour = if above then 1 - Ramp(dry, 0.5, 2.8) else 0
		one.Run.Enabled = above
		one.Run.Rate = (if self.Low then 26 else 80) * (0.25 + 0.75 * pour)
		for n, sheet in one.Sheets do
			local on = pour > 0.05 and palm.Y > 4
			sheet.Beam.Enabled = on
			if on then
				local from = palm + V((n - 2) * 5.5, -4, 2 * (n % 2))
				local fall = math.min(palm.Y - 2, 14 + 34 * math.min(dry + 0.25, 1))
				local base = self.Other.CFrame:ToObjectSpace(place * CFrame.new(from)).Position
				sheet.From.CFrame, sheet.To.CFrame = CFrame.new(base) * CFrame.Angles(0, 0, -math.pi / 2), CFrame.new(base - V(0, fall, 0)) * CFrame.Angles(0, 0, -math.pi / 2)
				sheet.Beam.Width0, sheet.Beam.Width1 = 5, 10
				sheet.Beam.Transparency = Fades(0, 1, 0.12, 1 - 0.6 * pour, 0.7, 1 - 0.35 * pour, 1, 1)
			end
		end

		local far = math.clamp((wrist.Y + 2) / math.max((wrist - shoulder).Y, 1), 0, 1)
		local cut = wrist + (shoulder - wrist) * far
		local show = if wrist.Y > -6 then Ramp(wrist.Y, -6, 4) else 0
		Lay(self.Collars[i], place * CFrame.new(cut.X, 0.45, cut.Z) * CFrame.Angles(0, t * 0.9 + i, 0), (if wet then 60 else 25) * (1 + 0.1 * math.sin(t * 3 + i)), 0.85 * show * (if wet then 1 else 0.6))
	end
end

function Stage.DrawUnder(self: any, t: number, under: number, body: CFrame?)
	for i, beam in self.Rays do
		beam.Enabled = under > 0.02
		if under > 0.02 and body then
			local middle = self.Water:PointToObjectSpace(body.Position)
			local angle = i * 1.05 + 0.15 * math.sin(t * 0.4 + i)
			beam.Attachment0.Position = middle + V(math.cos(angle) * (10 + 5 * i), -50, math.sin(angle) * (10 + 5 * i))
			beam.Attachment1.Position = V(middle.X + 5 * math.cos(angle), middle.Y + 55, middle.Z + 5 * math.sin(angle))
			beam.Width0, beam.Width1 = 16, 5
			local light = under * (1 - Ramp(t, At.Down + 1, Plan.Under - 0.4)) * (0.3 + 0.16 * math.sin(t * 0.9 + i * 2))
			beam.Transparency = Fades(0, 1, 0.4, 1 - light * 0.6, 1, 1 - light)
		end
	end
	local on = under > 0.3 and body ~= nil
	self.Emitters.Breath.Enabled = on and (t < 20.4 or t > At.Down and t < 25.4)
	self.Emitters.Silt.Enabled = on
	if body then self.Breath.CFrame = body * CFrame.new(0, 1.6, -0.6) end
end

function Stage.DrawSmoke(self: any, t: number, count: number, camera: CFrame)
	local on = self.Emitters
	local many = if self.Low then 0.4 else 1
	on.Creep.Enabled = t > At.Fog and t < At.Sink
	on.Mist.Enabled = t > At.Swell and t < At.Home - 1
	on.Bubbles.Enabled = t > At.Swell - 0.4 and t < At.Burst or t > At.Hold and t < At.Gasp or t > At.Down + 1 and t < At.Still - 0.4
	local at = self:Place(t, 1, count)
	;(on.Bubbles.Parent :: BasePart).CFrame = at * CFrame.new(0, 0.5, 0)
	self.Silt.CFrame = CFrame.new(camera.Position)
	if self.Last >= 0 and t - self.Last < 0.5 then
		for _, one in Plan.Breaks do
			if self.Last < one.At and t >= one.At then
				for index = 1, count do
					local where = self:Place(one.At, index, count)
					;(on.Burst.Parent :: BasePart).CFrame, (on.Drops.Parent :: BasePart).CFrame, (on.Torn.Parent :: BasePart).CFrame = where, where, where
					on.Torn:Emit(math.ceil(18 * one.Strong * many / count))
					on.Burst:Emit(math.ceil(60 * one.Strong * many / count))
					on.Drops:Emit(math.ceil(90 * one.Strong * many / count))
				end
			end
		end
		for _, splash in { { At.Fingers, 8 }, { At.Fingers + 0.7, 22 }, { At.Close, 16 }, { At.Pull + 0.35, 34 } } do
			if self.Last < splash[1] and t >= splash[1] then on.Slosh:Emit(math.ceil(splash[2] * many)) end
		end
	end
	self.Last = t
end


function Stage.Draw(self: any, t: number, camera: CFrame, under: number?, mine: BasePart?)
	local count = math.clamp(#self.Bodies, 1, Plan.MOST)
	self:DrawBodies(t, count)
	self:DrawPool(t, count)
	self:DrawWater(t, count)
	self:DrawArms(t, count)
	self:DrawUnder(t, under or 0, if mine then mine.CFrame else nil)
	self:DrawSmoke(t, count, camera)
end

function Stage.Destroy(self: any)
	self.Folder:Destroy()
	table.clear(self.Bodies)
end

return Stage
