--!strict


local Make = require(script.Parent.Make)
local Plan = require(script.Parent.Plan)

local Water = {}
Water.__index = Water

local V, rgb = Vector3.new, Color3.fromRGB
local BLOOD = rgb(104, 9, 5)
local SEEN = 420
local SQUARE = 230

type Lake = { Up: number, Most: number, Lift: number, MinX: number, MaxX: number, MinZ: number, MaxZ: number }
local LAKES: { Lake } = {
	{ Up = 204.1, Most = 9, Lift = 0.05, MinX = -5400, MaxX = -1740, MinZ = -4400, MaxZ = 4800 },
	{ Up = 224.1, Most = 1, Lift = 0.5, MinX = -505, MaxX = -355, MinZ = 280, MaxZ = 540 },
}
Water.Lakes = LAKES


function Water.Nearest(x: number, z: number): (Vector3, number, Lake)
	local best, least, which = Vector3.zero, math.huge, LAKES[1]
	for _, lake in LAKES do
		local px, pz = math.clamp(x, lake.MinX, lake.MaxX), math.clamp(z, lake.MinZ, lake.MaxZ)
		local far = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
		if far < least then best, least, which = V(px, lake.Up, pz), far, lake end
	end
	return best, least, which
end

function Water.new(parent: Instance, budget: Plan.Budget)
	local self = setmetatable({ Pools = {} :: { any }, Links = {} :: { RBXScriptConnection }, Was = {} :: { [BasePart]: Color3 }, Since = 1, On = false }, Water)
	for i = 1, budget.Pools do
		local hub = Make.Part("Glow", Vector3.one, parent)
		local size = 150 + 20 * i
		local a, b = Make.New("Attachment", { CFrame = CFrame.new(-size / 2, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0) }, hub), Make.New("Attachment", { CFrame = CFrame.new(size / 2, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0) }, hub)
		local beam = Make.Flat(hub, a, b, Make.LAVA, rgb(255, 96, 48), 1, 0.8, 0)
		beam.Width0, beam.Width1 = size, size
		table.insert(self.Pools, { Hub = hub, Beam = beam })
	end
	self.Top = Make.Part("Boil", V(90, 0.2, 90), parent)

	self.Bubbles = Make.New("ParticleEmitter", { Name = "Bubbles", Texture = Make.RING, Color = ColorSequence.new(rgb(255, 120, 60), rgb(180, 26, 10)), LightInfluence = 0, LightEmission = 1, Brightness = 1.4, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = Make.Fades(0, 0.2, 0.7, 3.2, 1, 5.5), Transparency = Make.Fades(0, 1, 0.3, 0.35, 0.7, 0.45, 1, 1), Lifetime = NumberRange.new(1.8, 3), Rate = budget.Bubbles, Speed = NumberRange.new(0.02, 0.03), EmissionDirection = Enum.NormalId.Top,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Enabled = false }, self.Top)

	local terrain = workspace.Terrain
	self.WaterColor = terrain.WaterColor
	terrain.WaterColor = BLOOD
	local function Dye(thing: Instance)
		if thing.Name == "Water" and thing:IsA("BasePart") then
			self.Was[thing] = self.Was[thing] or thing.Color
			thing.Color = BLOOD
		end
	end
	local place = workspace:FindFirstChild("Organised")
	local front = place and place:FindFirstChild("Waterfront")
	local function Watch(sea: Instance)
		if sea.Name ~= "Sea" then return end
		for _, thing in sea:GetChildren() do Dye(thing) end
		table.insert(self.Links, sea.ChildAdded:Connect(Dye))
	end
	if front then
		for _, sea in front:GetChildren() do Watch(sea) end
		table.insert(self.Links, front.ChildAdded:Connect(Watch))
	end
	return self
end

function Water.Step(self: any, t: number, dt: number, camera: CFrame, dim: number)
	self.Since += dt
	if self.Since < 0.1 then return end
	self.Since = 0
	local eye = camera.Position
	local _, far = Water.Nearest(eye.X, eye.Z)
	local on = far < SEEN and eye.Y < 420
	if on ~= self.On then
		self.On = on
		self.Bubbles.Enabled = on
		for _, pool in self.Pools do pool.Beam.Enabled = on end
	end
	if not on then return end

	local ahead = V(camera.LookVector.X, 0, camera.LookVector.Z)
	ahead = if ahead.Magnitude > 0.05 then ahead.Unit else Vector3.zAxis
	local spot, _, lake = Water.Nearest(eye.X + ahead.X * 45, eye.Z + ahead.Z * 45)
	local half = 45
	self.Top.CFrame = CFrame.new(math.clamp(spot.X, lake.MinX + half, lake.MaxX - half), lake.Up, math.clamp(spot.Z, lake.MinZ + half, lake.MaxZ - half))
	for i, pool in self.Pools do
		pool.Beam.Enabled = i <= lake.Most
		if i > lake.Most then continue end

		local sx, sz = spot.X / SQUARE + i * 0.37, spot.Z / SQUARE + i * 0.61
		local gx, gz = math.floor(sx) + 0.5, math.floor(sz) + 0.5
		local seen = math.clamp(3 - 6 * math.max(math.abs(sx - gx), math.abs(sz - gz)), 0, 1)
		local x, z = (gx - i * 0.37 + 0.2 * math.sin(t * 0.05 + i)) * SQUARE, (gz - i * 0.61 + 0.2 * math.cos(t * 0.043 + i * 2)) * SQUARE
		local room = pool.Beam.Width0 * 0.5
		pool.Hub.CFrame = CFrame.new(math.clamp(x, lake.MinX + room, math.max(lake.MaxX - room, lake.MinX + room)), lake.Up + lake.Lift, math.clamp(z, lake.MinZ + room, math.max(lake.MaxZ - room, lake.MinZ + room)))
		pool.Beam.Transparency = NumberSequence.new(1 - (0.36 + 0.12 * math.sin(t * 0.35 + i * 2.1)) * seen * dim)
	end
end

function Water.Destroy(self: any)
	for _, link in self.Links do link:Disconnect() end
	for part, colour in self.Was do part.Color = colour end
	workspace.Terrain.WaterColor = self.WaterColor
end

return Water
