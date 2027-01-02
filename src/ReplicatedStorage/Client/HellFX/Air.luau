--!strict


local Make = require(script.Parent.Make)
local Plan = require(script.Parent.Plan)

local Air = {}
Air.__index = Air

local V, rgb = Vector3.new, Color3.fromRGB
local BOX = V(60, 28, 60)

function Air.new(parent: Instance, budget: Plan.Budget)
	local self = setmetatable({ Budget = budget, Open = true, Since = 0 }, Air)
	self.Box = Make.Part("Air", BOX, parent)
	self.Low = Make.Part("AirLow", V(90, 1, 90), parent)
	local volume = { EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rate = 0, LightInfluence = 0 }
	local function Emit(name: string, on: Instance, props: { [string]: any }): ParticleEmitter
		local all = table.clone(volume) :: { [string]: any }
		for key, value in props do all[key] = value end
		all.Name = name
		return Make.New("ParticleEmitter", all, on)
	end
	self.Ash = Emit("Ash", self.Box, { Texture = Make.SMOKE, Color = ColorSequence.new(rgb(74, 60, 58), rgb(44, 32, 32)), LightEmission = 0, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5, 0.25), NumberSequenceKeypoint.new(1, 0.4, 0.2) }),
		Transparency = Make.Fades(0, 1, 0.12, 0.1, 0.85, 0.2, 1, 1), Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.3, 1.2), SpreadAngle = Vector2.new(180, 180), Drag = 0.9, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-110, 110) })
	self.Embers = Emit("Embers", self.Box, { Texture = Make.DOT, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 176, 84)), ColorSequenceKeypoint.new(0.5, rgb(255, 88, 24)), ColorSequenceKeypoint.new(1, rgb(150, 18, 6)) }),
		LightEmission = 1, Brightness = 3, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28, 0.12), NumberSequenceKeypoint.new(1, 0.1) }), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(0.9),
		Transparency = Make.Fades(0, 1, 0.12, 0, 0.75, 0.2, 1, 1), Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(0.6, 2.6), SpreadAngle = Vector2.new(60, 60), Drag = 0.7 })
	self.Dust = Emit("Dust", self.Low, { Texture = Make.SMOKE, Color = ColorSequence.new(rgb(150, 66, 46), rgb(78, 28, 20)), LightEmission = 0, Size = Make.Fades(0, 3, 1, 15), Shape = Enum.ParticleEmitterShape.Box,
		Transparency = Make.Fades(0, 1, 0.2, 0.55, 1, 1), Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(40, 40), Drag = 0.8, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-15, 15) })

	self.Mist = Emit("Mist", self.Low, { Texture = Make.SMOKE, Color = ColorSequence.new(rgb(150, 30, 14), rgb(60, 10, 8)), LightEmission = 0.15, Size = Make.Fades(0, 9, 1, 22),
		Transparency = Make.Fades(0, 1, 0.3, 0.82, 0.7, 0.85, 1, 1), Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(80, 80), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8) })
	return self
end


function Air.Step(self: any, t: number, dt: number, camera: CFrame, floor: number, open: boolean, share: number, dim: number)
	local eye, ahead = camera.Position, camera.LookVector
	self.Box.CFrame = CFrame.new(eye + V(ahead.X * 16, 5, ahead.Z * 16))
	self.Low.CFrame = CFrame.new(eye.X + camera.LookVector.X * 28, floor + 2.5, eye.Z + camera.LookVector.Z * 28)
	self.Since += dt
	if open ~= self.Open then
		self.Open, self.Since = open, 1
		if not open then
			for _, emitter in { self.Ash, self.Embers, self.Mist, self.Dust } do emitter:Clear() end
		end
	end
	if self.Since < 0.1 then return end
	self.Since = 0
	local budget, gust, wind = self.Budget, Plan.Gust(t), Plan.Wind(t)
	local on = if open then share else 0
	self.Ash.Rate, self.Embers.Rate, self.Dust.Rate = budget.Ash * gust * on, budget.Embers * gust * on, budget.Dust * Plan.Quake(t) * on
	self.Mist.Rate, self.Mist.Acceleration = budget.Mist * on, wind * 0.25
	self.Ash.Acceleration = V(wind.X, -2.4, wind.Z)
	self.Embers.Acceleration = V(wind.X * 1.3, 1.6 + 1.6 * math.sin(t * 0.8), wind.Z * 1.3)
	self.Embers.Brightness = 3 * dim
end

return Air
