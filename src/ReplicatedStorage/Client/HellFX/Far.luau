--!strict



local Make = require(script.Parent.Make)
local Plan = require(script.Parent.Plan)

local Far = {}
Far.__index = Far

local V, rgb = Vector3.new, Color3.fromRGB



local SPOTS = {
	V(-40, 236, -520), V(-20, 236, 60), V(-60, 236, 640), V(-330, 236, 1390), V(-820, 236, 1420), V(-1290, 236, 1390),
	V(-960, 236, -1090), V(-420, 236, -1040),
}
Far.Spots = SPOTS
local CLOSE = 170
local FIRES = 520

local function Pillar(parent: Instance): any
	local hub = Make.Part("Pillar", V(26, 1, 26), parent)

	local a, b = Make.New("Attachment", { CFrame = CFrame.new(-75, 6, 0) }, hub), Make.New("Attachment", { CFrame = CFrame.new(75, 6, 0) }, hub)
	local glow = Make.New("Beam", { Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 1, Width0 = 120, Width1 = 120, Texture = Make.SOFT, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, LightInfluence = 0, LightEmission = 1, Brightness = 2,
		Color = ColorSequence.new(rgb(255, 92, 28)), Enabled = false }, hub)

	local smoke = Make.New("ParticleEmitter", { Name = "Column", Texture = Make.SMOKE, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(120, 30, 12)), ColorSequenceKeypoint.new(0.18, rgb(30, 9, 7)), ColorSequenceKeypoint.new(1, rgb(9, 4, 4)) }), LightInfluence = 0, LightEmission = 0,
		Size = Make.Fades(0, 22, 0.4, 52, 1, 110), Transparency = Make.Fades(0, 1, 0.08, 0.1, 0.6, 0.35, 1, 1), Lifetime = NumberRange.new(15, 18), Rate = 1.1, Speed = NumberRange.new(15, 19), SpreadAngle = Vector2.new(4, 4), Acceleration = V(0.9, 0, 0.4),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-7, 7), EmissionDirection = Enum.NormalId.Top, LockedToPart = true, Enabled = false }, hub)
	return { Hub = hub, Glow = glow, Smoke = smoke, Level = 0, At = Vector3.zero }
end



local TALL = 950
local SUNK = 0.42
local SEEN, BACK = 720, 70

local EYES, APART, WIDE = V(0, 0.27, -0.115), 0.036, 0.015

local warned = false
local function Giant(parent: Instance): any
	local assets = game:GetService("ReplicatedStorage"):FindFirstChild("HellFX")
	local mesh = assets and assets:FindFirstChild("Giant")
	if not (mesh and mesh:IsA("MeshPart")) then
		if not warned then warn("[HellFX] ReplicatedStorage.HellFX.Giant is missing (tools/studio/hell_fx.luau): nobody walks behind the fog") end
		warned = true
		return nil
	end
	local body = mesh:Clone()
	body.Anchored, body.CanCollide, body.CanQuery, body.CanTouch, body.CastShadow = true, false, false, false, false
	body.Parent = parent
	local hub = Make.Part("Storm", Vector3.one, parent)
	local a, b = Make.New("Attachment", {}, hub), Make.New("Attachment", {}, hub)
	local storm = Make.New("Beam", { Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 1, Texture = Make.SOFT, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, LightInfluence = 0, LightEmission = 1, Brightness = 1.2,
		Color = ColorSequence.new(rgb(255, 58, 16)) }, hub)
	local eyes = {}
	for side = -1, 1, 2 do
		local from, to = Make.New("Attachment", {}, body), Make.New("Attachment", {}, body)
		table.insert(eyes, { At = EYES + V(side * APART / 2, 0, 0), From = from, To = to, Beam = Make.New("Beam", { Attachment0 = from, Attachment1 = to, FaceCamera = true, Segments = 1, Texture = Make.SOFT, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0,
			LightInfluence = 0, LightEmission = 1, Brightness = 5, ZOffset = 30, Color = ColorSequence.new(rgb(255, 168, 70)) }, body) })
	end
	return { Body = body, Shape = body.Size / body.Size.Y, Hub = hub, A = a, B = b, Storm = storm, Eyes = eyes, Tall = 0, Lit = nil :: number? }
end

local function SizeGiant(giant: any, tall: number)
	giant.Tall = tall
	giant.Body.Size = giant.Shape * tall
	giant.A.CFrame, giant.B.CFrame = CFrame.new(-tall * 0.95, 0, 0), CFrame.new(tall * 0.95, 0, 0)
	giant.Storm.Width0, giant.Storm.Width1 = tall * 1.15, tall * 1.15
	for _, eye in giant.Eyes do
		eye.From.CFrame, eye.To.CFrame = CFrame.new((eye.At - V(WIDE, 0, 0)) * tall), CFrame.new((eye.At + V(WIDE, 0, 0)) * tall)
		eye.Beam.Width0, eye.Beam.Width1 = WIDE * 1.5 * tall, WIDE * 1.5 * tall
	end
end

local function StepGiant(giant: any, t: number, eye: Vector3, dim: number, paint: boolean)
	local at = Plan.Giant(t)
	local away = V(at.At.X - eye.X, 0, at.At.Z - eye.Z)
	local way = -away.Unit
	local tall = TALL * SEEN / away.Magnitude
	if math.abs(tall - giant.Tall) > giant.Tall * 0.01 then SizeGiant(giant, tall) end
	tall = giant.Tall
	local ground = V(eye.X, at.At.Y, eye.Z) - way * SEEN
	giant.Body.CFrame = CFrame.lookAlong(ground + V(0, tall * (0.5 - SUNK - 0.014 * at.Dip), 0), at.Facing) * CFrame.Angles(math.rad(-3 - 2 * at.Dip), 0, math.rad(2.6 * at.Lean))
	giant.Hub.CFrame = CFrame.lookAlong(ground + V(0, tall * 0.2, 0) - way * BACK, way)
	if not paint then return end
	giant.Storm.Transparency = NumberSequence.new(1 - (0.6 + 0.08 * math.sin(t * 0.4) + 0.2 * at.Look) * dim)

	local lit = (0.35 + 0.65 * at.Look) * math.clamp((at.Facing:Dot(way) - 0.6) * 5, 0, 1)
	if lit == giant.Lit then return end
	giant.Lit = lit
	for _, one in giant.Eyes do one.Beam.Transparency = NumberSequence.new(1 - lit) end
end



function Far.new(parent: Instance, budget: Plan.Budget)
	local self = setmetatable({ Budget = budget, Spare = {} :: { any }, Lit = {} :: { [string]: any }, Going = {} :: { any }, Since = 1, Turn = 0 }, Far)
	for _ = 1, budget.Pillars do table.insert(self.Spare, Pillar(parent)) end
	self.Giant = Giant(parent)
	return self
end

local function Look(self: any, eye: Vector3)
	local near, wanted = {}, {}
	for i, spot in SPOTS do
		local far = (V(spot.X, eye.Y, spot.Z) - eye).Magnitude
		if far > CLOSE then table.insert(near, { Key = tostring(i), Far = far }) end
	end
	table.sort(near, function(a, b) return a.Far < b.Far end)
	for _, one in near do table.insert(wanted, one.Key) end
	local drop, add = Plan.Share(self.Lit, wanted, self.Budget.Pillars)
	for _, key in drop do
		table.insert(self.Going, self.Lit[key])
		self.Lit[key].Smoke.Enabled = false
		self.Lit[key] = nil
	end
	for _, key in add do
		local pillar = table.remove(self.Spare)
		if not pillar then break end
		pillar.At = SPOTS[tonumber(key) :: number]
		pillar.Smoke.Enabled, pillar.Glow.Enabled = true, true
		self.Lit[key] = pillar
	end
end

local function Burn(pillar: any, t: number, eye: Vector3, dim: number, change: number, paint: boolean)
	pillar.Level = math.clamp(pillar.Level + change, 0, 1)
	local at = pillar.At
	local away = V(at.X - eye.X, 0, at.Z - eye.Z)
	pillar.Hub.CFrame = CFrame.lookAlong(V(eye.X, at.Y, eye.Z) + away.Unit * math.min(away.Magnitude, FIRES), -away.Unit)
	if not paint then return end
	local beat = 0.8 + 0.2 * math.sin(t * 0.7 + at.X) + 0.12 * Plan.Waver(t, 1.7, at.Z * 0.013)
	pillar.Glow.Transparency = NumberSequence.new(1 - math.clamp(0.75 * pillar.Level * beat, 0, 1) * dim)
end

function Far.Step(self: any, t: number, dt: number, eye: Vector3, dim: number)
	self.Since += dt
	self.Turn += dt

	local paint = self.Turn >= 1 / 20
	if self.Since >= 0.5 then
		self.Since, paint = 0, true
		Look(self, eye)
	end
	if paint then self.Turn = 0 end
	for _, pillar in self.Lit do Burn(pillar, t, eye, dim, dt / 3, paint) end
	for i = #self.Going, 1, -1 do
		local pillar = self.Going[i]
		Burn(pillar, t, eye, dim, -dt / 3, paint)
		if pillar.Level <= 0 then
			pillar.Glow.Enabled = false
			table.remove(self.Going, i)
			table.insert(self.Spare, pillar)
		end
	end
	if self.Giant then StepGiant(self.Giant, t, eye, dim, paint) end
end

return Far
