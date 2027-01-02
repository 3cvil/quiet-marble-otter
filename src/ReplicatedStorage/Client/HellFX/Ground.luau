--!strict


local Make = require(script.Parent.Make)
local Plan = require(script.Parent.Plan)
local Surface = require(script.Parent.Surface)

local Ground = {}
Ground.__index = Ground

local V, rgb = Vector3.new, Color3.fromRGB
local FIRE = rgb(255, 110, 36)
local HOVER = 0.14
local FADE_IN, FADE_OUT = 1.6, 0.7
local FORGET = 6
local KEPT = 300
local RAYS = { Full = 150, Low = 60 }
local STILL, MOVED = 1, 3


type Kind = { Glow: boolean?, Wide: number, Some: number }
local BURNS: { [string]: Kind } = {
	TB_TrashCan = { Wide = 1.7, Some = 0.7 }, bin = { Wide = 1.7, Some = 0.7 },
	Dumpster = { Wide = 3.2, Some = 0.5 },
	Drain = { Glow = true, Wide = 3, Some = 0.6 }, DrainFrame = { Glow = true, Wide = 3, Some = 0.6 }, Manhole = { Glow = true, Wide = 3.4, Some = 0.8 },
}

local HOMES = { "City/AlleyProps", "City/StreetBits", "City/AlleyClutter", "City/AlleyDumpsters", "City/GroundGrime", "City/Lakefront/Furniture", "Organised/StreetFurniture/RoadIron" }

local function Lamp(parent: Instance, range: number): PointLight
	return Make.New("PointLight", { Color = FIRE, Range = range, Brightness = 0, Shadows = false, Enabled = false }, parent)
end



local function Patch(parent: Instance, budget: Plan.Budget, index: number): any
	local hub = Make.Part("Crack", V(1, 0.2, 1), parent)
	local a, b = Make.New("Attachment", {}, hub), Make.New("Attachment", {}, hub)
	local self: any = { Hub = hub, A = a, B = b, Level = 0, Goal = 0 }

	if budget.Wide then self.Scorch = Make.Flat(hub, a, b, Make.SOFT, rgb(10, 4, 3), 0, 1, 0) end
	self.Crack = Make.Flat(hub, a, b, Make.LAVA, rgb(255, 255, 255), 0.6, 2, 0.02)
	if budget.Wide then self.Glow = Make.Flat(hub, a, b, Make.SOFT, rgb(255, 60, 14), 1, 1, 0.04) end
	self.Flames = Make.Flames(hub, { Lifetime = NumberRange.new(0.7, 1.3), Rate = if budget.Wide then 22 else 8, Speed = NumberRange.new(1.2, 2.6), SpreadAngle = Vector2.new(8, 8),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	if index <= budget.Lights / 2 then self.Lamp = Lamp(Make.New("Attachment", { Position = V(0, 3, 0) }, hub), 24) end
	if budget.Wide then
		self.Sparks = Make.New("ParticleEmitter", { Name = "Sparks", Texture = Make.DOT, Color = ColorSequence.new(rgb(255, 190, 96), rgb(255, 60, 12)), LightInfluence = 0, LightEmission = 1, Brightness = 3, Size = Make.Fades(0, 0.2, 1, 0.05), Squash = NumberSequence.new(1.2),
			Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = Make.Fades(0, 0, 0.7, 0.1, 1, 1), Lifetime = NumberRange.new(0.8, 1.7), Rate = 8, Speed = NumberRange.new(4, 11), SpreadAngle = Vector2.new(24, 24), Drag = 0.8, Acceleration = V(1.5, 2, 1),
			EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Enabled = false }, hub)
	end
	return self
end

local function PutPatch(patch: any, frame: CFrame, size: number, long: number, wall: boolean)
	local half = size * long / 2

	local lie = frame * CFrame.new(0, HOVER, 0)
	patch.Hub.CFrame = frame * CFrame.new(0, 0.5, 0)
	patch.Hub.Size = V(half * 0.9, 0.2, size * 0.45)
	patch.A.WorldCFrame = lie * CFrame.new(-half, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	patch.B.WorldCFrame = lie * CFrame.new(half, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	for _, name in { "Scorch", "Crack", "Glow" } do
		if patch[name] then patch[name].Width0, patch[name].Width1 = size, size end
	end
	patch.Flames.Acceleration = V(0, 2.5, 0)
	patch.Wall = wall
	patch.Flames.Size = Make.Fades(0, size * 0.05, 0.35, size * 0.25, 1, size * 0.12)
	if patch.Lamp then patch.Lamp.Range = math.clamp(size * 1.3, 14, 34) end
end



local function Fire(parent: Instance, budget: Plan.Budget, index: number): any
	local hub = Make.Part("Fire", Vector3.one, parent)
	local a, b = Make.New("Attachment", { CFrame = CFrame.new(-3, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0) }, hub), Make.New("Attachment", { CFrame = CFrame.new(3, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0) }, hub)
	local self: any = { Hub = hub, Level = 0, Goal = 0 }
	self.Pool = Make.Flat(hub, a, b, Make.SOFT, rgb(255, 76, 18), 1, 1.6, 0.04)
	self.Pool.Width0, self.Pool.Width1 = 6, 6
	self.Flames = Make.Flames(hub, { Rate = 9, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(6, 6), Shape = Enum.ParticleEmitterShape.Box })
	if budget.Smoky then
		self.Smoke = Make.New("ParticleEmitter", { Name = "Smoke", Texture = Make.SMOKE, Color = ColorSequence.new(rgb(46, 14, 9), rgb(12, 8, 8)), LightInfluence = 0, LightEmission = 0, Size = Make.Fades(0, 1.2, 1, 7), Lifetime = NumberRange.new(2.5, 4), Rate = 3.5,
			Transparency = Make.Fades(0, 1, 0.2, 0.55, 1, 1), Speed = NumberRange.new(3.5, 6), SpreadAngle = Vector2.new(8, 8), Acceleration = V(1, 1, 0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-25, 25), EmissionDirection = Enum.NormalId.Top, Enabled = false }, hub)
	end
	if index <= math.ceil(budget.Lights / 2) then self.Lamp = Lamp(hub, 22) end
	return self
end


local function Mouth(thing: Instance): (CFrame?, Vector3)
	if thing:IsA("Model") then
		local frame, size = thing:GetBoundingBox()
		return CFrame.new(frame.Position + V(0, size.Y / 2, 0)) * CFrame.Angles(0, (select(2, frame:ToOrientation())), 0), size
	elseif thing:IsA("BasePart") then
		return CFrame.new(thing.CFrame.Position + V(0, 0.12, 0)), V(3, 0, 3)
	end
	return nil, Vector3.zero
end

local function PutFire(fire: any, thing: Instance, kind: Kind)
	local frame, size = Mouth(thing)
	if not frame then return end
	local wide = kind.Wide
	fire.Thing = thing
	fire.Hub.CFrame = frame * CFrame.new(0, if kind.Glow then 0 else -0.35, 0)
	fire.Hub.Size = if kind.Glow then V(2, 0.2, 2) else V(math.max(size.X - wide * 1.9, 0.4), 0.2, math.max(size.Z - wide * 1.9, 0.4))
	fire.Glows = kind.Glow == true
	fire.Flames.Size = if kind.Glow then Make.Fades(0, 0.4, 0.35, 1.5, 1, 0.7) else Make.Fades(0, wide * 0.6, 0.35, wide * 2, 1, wide)
	fire.Flames.Rate = if kind.Glow then 6 else 14
end



function Ground.new(parent: Instance, budget: Plan.Budget)
	local self = setmetatable({ Budget = budget, Params = Surface.Rays(), Places = {} :: { [string]: any }, Count = 0, Cracks = {} :: { [string]: any }, Fires = {} :: { [string]: any }, Spare = {} :: { any }, SpareFires = {} :: { any },
		Going = {} :: { any }, Things = {} :: { [Instance]: boolean }, Links = {} :: { RBXScriptConnection }, Since = 0, Turn = 0,
		Jobs = {} :: { any }, Busy = true, Still = 0, Eye = Vector3.zero }, Ground)
	for i = 1, budget.Cracks do table.insert(self.Spare, Patch(parent, budget, i)) end
	for i = 1, budget.Fires do table.insert(self.SpareFires, Fire(parent, budget, i)) end
	local function Hear(thing: Instance)
		if BURNS[thing.Name] and thing:IsA("PVInstance") then self.Things[thing] = true end
	end
	for _, path in HOMES do
		local home: Instance? = workspace
		for _, name in path:split("/") do home = home and home:FindFirstChild(name) end
		if home then
			for _, thing in home:GetChildren() do Hear(thing) end
			table.insert(self.Links, home.ChildAdded:Connect(Hear))
		end
	end
	return self
end


function Ground.Place(self: any, cell: Plan.Cell, y: number, now: number, ray: () -> ())
	local frame, size, long = nil :: CFrame?, 0, 1
	if cell.Wall then frame, size = Surface.Wall(cell.X, cell.Z, y, cell.Size * 0.42, cell.Turn, self.Params, ray) end
	local wall = frame ~= nil
	if not frame then frame, size, long = Surface.Ground(cell.X, cell.Z, y, cell.Size, cell.Turn, cell.Long, self.Params, ray) end
	if not self.Places[cell.Key] then self.Count += 1 end
	self.Places[cell.Key] = { Frame = frame, Size = size, Long = long, Wall = wall, Again = now + FORGET }
end


local function Work(self: any)
	local job = self.Jobs[1]
	local ok, problem = coroutine.resume(job.Run)
	if coroutine.status(job.Run) == "dead" then table.remove(self.Jobs, 1) end
	if not ok then error(problem) end
end


local function Judge(self: any, cell: Plan.Cell, y: number, now: number): boolean
	local left = if self.Budget.Wide then RAYS.Full else RAYS.Low
	local cast = 0
	table.insert(self.Jobs, { Key = cell.Key, Run = coroutine.create(function()
		self:Place(cell, y, now, function()
			cast += 1
			if cast % left == 0 then coroutine.yield() end
		end)
	end) })
	if #self.Jobs > 1 then return false end
	Work(self)
	return #self.Jobs == 0
end
local function Judging(self: any, key: string): boolean
	for _, job in self.Jobs do
		if job.Key == key then return true end
	end
	return false
end

local function Swap(pool: any, shown: any, going: any, wanted: { string }, most: number, put: (any, string) -> ())
	local drop, add = Plan.Share(shown, wanted, most)
	for _, key in drop do
		local one = shown[key]
		shown[key] = nil
		one.Goal = 0
		table.insert(going, { One = one, Pool = pool })
	end
	for _, key in add do
		local one = table.remove(pool)
		if not one then break end
		put(one, key)
		one.Goal, shown[key] = 1, one
	end
end



function Ground.Look(self: any, eye: Vector3, now: number)
	if self.Count > KEPT then
		self.Count = 0
		for key in self.Places do
			if self.Cracks[key] or self.Fires[key] then self.Count += 1 else self.Places[key] = nil end
		end
	end
	local budget = self.Budget
	local reach = if budget.Wide then Plan.REACH.Full else Plan.REACH.Low
	local wanted, looked, most = {}, #self.Jobs, if budget.Wide then 2 else 1
	self.Busy = looked > 0
	for _, cell in Plan.Near(eye.X, eye.Z, reach) do
		if #wanted >= budget.Cracks + 2 then break end
		local place = self.Places[cell.Key]
		if place and place.Frame and place.Frame.Y > eye.Y + 14 then place = nil end
		if not place or not place.Frame and now >= place.Again then
			self.Busy = true
			if looked >= most or Judging(self, cell.Key) then continue end
			looked += 1
			if not Judge(self, cell, eye.Y, now) then continue end
			place = self.Places[cell.Key]
			if self.Cracks[cell.Key] then continue end
		end
		if place.Frame then table.insert(wanted, cell.Key) end
	end
	Swap(self.Spare, self.Cracks, self.Going, wanted, budget.Cracks, function(patch, key)
		local place = self.Places[key]
		PutPatch(patch, place.Frame, place.Size, place.Long, place.Wall)
	end)

	local near, by = {}, {}
	for thing in self.Things do
		if not thing:IsDescendantOf(workspace) then
			self.Things[thing] = nil
			continue
		end
		local at = (thing :: PVInstance):GetPivot().Position
		local far = (at - eye).Magnitude
		if far > 130 then continue end
		local key = ("%s %.0f %.0f"):format(thing.Name, at.X, at.Z)
		if by[key] or Plan.Hash(math.floor(at.X), math.floor(at.Z), 21) > BURNS[thing.Name].Some then continue end
		by[key] = thing
		table.insert(near, { Key = key, Far = far })
	end
	table.sort(near, function(a, b) return a.Far < b.Far end)
	local fires = {}
	for _, one in near do
		if #fires >= budget.Fires + 2 then break end
		local place = self.Places[one.Key]
		if not place then
			local mouth = Mouth(by[one.Key])

			place = { Frame = mouth and Surface.Open(mouth.Position + V(0, 0.2, 0), self.Params) and mouth or nil, Again = math.huge }
			self.Places[one.Key] = place
			self.Count += 1
		end
		if place.Frame then table.insert(fires, one.Key) end
	end
	Swap(self.SpareFires, self.Fires, self.Going, fires, budget.Fires, function(fire, key)
		PutFire(fire, by[key], BURNS[by[key].Name])
	end)
	if #self.Going > 0 then self.Busy = true end
end


local function Stirs(self: any, eye: Vector3): boolean
	if self.Busy or self.Still >= STILL or (eye - self.Eye).Magnitude > MOVED then return true end
	for _, fire in self.Fires do
		if not fire.Thing:IsDescendantOf(workspace) then return true end
	end
	return false
end


function Ground.Nearest(self: any, eye: Vector3): Vector3?
	local best, least: Vector3?, number = nil, math.huge
	for _, fire in self.Fires do
		local far = (fire.Hub.CFrame.Position - eye).Magnitude
		if far < least and not fire.Glows then best, least = fire.Hub.CFrame.Position, far end
	end
	for _, patch in self.Cracks do
		local far = (patch.Hub.CFrame.Position - eye).Magnitude
		if far < least then best, least = patch.Hub.CFrame.Position, far end
	end
	return best
end

local function Paint(one: any, t: number, dim: number, flare: number)
	local level = one.Level
	local on = level > 0.01
	local seed = one.Hub.CFrame.Position.X * 0.37 + one.Hub.CFrame.Position.Z * 0.21

	local breath = 0.82 + 0.18 * math.sin(t * 0.9 + seed) + 0.25 * flare
	local flicker = 0.85 + 0.3 * Plan.Waver(t, 2.2, seed)
	if one.Crack then
		if one.Drawn ~= level then
			one.Drawn = level
			one.Crack.Transparency = NumberSequence.new(1 - level)
			if one.Scorch then one.Scorch.Transparency = NumberSequence.new(1 - 0.8 * level) end
		end
		one.Crack.Enabled, one.Crack.Brightness = on, 2.1 * breath * dim
		if one.Scorch then one.Scorch.Enabled = on end
		if one.Glow then one.Glow.Enabled, one.Glow.Transparency = on, NumberSequence.new(1 - 0.3 * level * breath * dim) end
	else
		if one.Glows then one.Pool.Transparency = NumberSequence.new(1 - 0.75 * level * breath * dim) end
		one.Pool.Enabled = on and one.Glows
		if one.Smoke then one.Smoke.Enabled = level > 0.6 end
	end
	one.Flames.Enabled = level > 0.5
	one.Flames.Brightness = 1.4 * dim
	if one.Sparks then one.Sparks.Enabled = level > 0.5 end
	if one.Lamp then one.Lamp.Enabled, one.Lamp.Brightness = on, 3.2 * level * flicker * dim end
end


function Ground.Step(self: any, t: number, dt: number, eye: Vector3, dim: number, flare: number)
	self.Since += dt
	self.Still += dt
	if #self.Jobs > 0 then Work(self) end
	if self.Since >= 0.2 then
		self.Since = 0
		if Stirs(self, eye) then
			self.Still, self.Eye = 0, eye
			self:Look(eye, t)
		end
	end
	self.Turn += dt
	if self.Turn < 1 / 20 then return end
	local passed = self.Turn
	self.Turn = 0
	for _, list in { self.Cracks, self.Fires } do
		for _, one in list do
			one.Level = math.min(one.Level + passed / FADE_IN, 1)
			Paint(one, t, dim, flare)
		end
	end
	for i = #self.Going, 1, -1 do
		local gone = self.Going[i]
		gone.One.Level = math.max(gone.One.Level - passed / FADE_OUT, 0)
		Paint(gone.One, t, dim, flare)
		if gone.One.Level <= 0 then
			table.remove(self.Going, i)
			table.insert(gone.Pool, gone.One)
		end
	end
end

function Ground.Destroy(self: any)
	for _, link in self.Links do link:Disconnect() end
end

return Ground
