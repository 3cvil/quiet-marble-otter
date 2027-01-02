--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Base = require(script.Parent:WaitForChild("Base"))
local ToyHold = require(Client:WaitForChild("ToyHold"))
local ToySums = require(Client:WaitForChild("ToySums"))
local Blast, Kit = Base.Blast, Base.Kit

local Rocket = {}
local V, rgb = Vector3.new, Color3.fromRGB
local HOT, FLAME = rgb(255, 214, 150), rgb(255, 140, 50)

local out: { [number]: () -> () } = {}


local function Kick(from: Vector3, way: Vector3, big: number, back: boolean)
	local far = Base.Far(from)
	if far > 900 then return end
	local point = Base.Point(from)
	point.CFrame = CFrame.lookAlong(from, way) * CFrame.Angles(-math.pi / 2, 0, 0)
	local low = Base.Low()
	local flash = Blast.Flames("Flash", 3 * big)
	flash.Speed, flash.Lifetime, flash.SpreadAngle, flash.LockedToPart = NumberRange.new(24 * big, 52 * big), NumberRange.new(0.08, 0.18), Vector2.new(12, 12), false
	flash.Parent = point
	if big > 1.5 then flash.Brightness, flash.LightEmission = 1.1, 0.5 end
	flash:Emit(if low then 5 else 12)
	if big > 1.5 then

		Kit.Emitter("Burst", point, 0, false, { Texture = Kit.SOFT, LightEmission = 1, Brightness = 1.1, Color = ColorSequence.new(FLAME, rgb(220, 90, 30)), Size = Kit.Fades(0, 4, 0.35, 10, 1, 7), Transparency = Kit.Fades(0, 0.55, 0.5, 0.7, 1, 1),
			Lifetime = NumberRange.new(0.14), Speed = NumberRange.new(0), ZOffset = 2 }):Emit(1)
		local side = way:Cross(Vector3.yAxis)
		for _, out in { way * 0.8, side + way * 0.25, -side + way * 0.25 } do
			local jet = Base.Point(from)
			jet.CFrame = CFrame.lookAlong(from, out.Unit) * CFrame.Angles(-math.pi / 2, 0, 0)
			local fire = Blast.Flames("Jet", 4.5)
			fire.Brightness, fire.LightEmission = 1.1, 0.5
			fire.Speed, fire.Lifetime, fire.SpreadAngle = NumberRange.new(14, 62), NumberRange.new(0.1, 0.2), Vector2.new(9, 9)
			fire.Parent = jet
			fire:Emit(if low then 5 else 10)
			Base.Stop(jet, 1)
		end
	end
	local smoke = Blast.Puffs("Smoke", { Color = ColorSequence.new(rgb(196, 190, 182), rgb(140, 136, 132)), Size = Kit.Fades(0, 1.4 * big, 1, 7 * big), Transparency = Kit.Fades(0, 0.35, 0.4, 0.6, 1, 1),
		Lifetime = NumberRange.new(0.8, 1.8), Speed = NumberRange.new(10 * big, 34 * big), SpreadAngle = Vector2.new(20, 20), Drag = 3.4 })
	smoke.Parent = point
	smoke:Emit(if low then 5 else 12)
	if back then
		local rear = Base.Point(from - way * 5)
		rear.CFrame = CFrame.lookAlong(from - way * 5, -way) * CFrame.Angles(-math.pi / 2, 0, 0)
		local jet, cloud = flash:Clone(), smoke:Clone()
		jet.Speed = NumberRange.new(30, 70)
		cloud.Speed, cloud.Size = NumberRange.new(24, 62), Kit.Fades(0, 1.5, 1, 10)
		jet.Parent, cloud.Parent = rear, rear
		jet:Emit(if low then 6 else 14)
		cloud:Emit(if low then 8 else 20)

		local floor = Base.Under(from - way * 9, 12)
		if floor then
			local dust = Base.Point(floor.Position + V(0, 0.4, 0))
			local up = smoke:Clone()
			up.SpreadAngle, up.Speed, up.Size, up.Color = Vector2.new(80, 80), NumberRange.new(8, 26), Kit.Fades(0, 2, 1, 11), ColorSequence.new(rgb(168, 158, 146))
			up.Parent = dust
			up:Emit(if low then 5 else 12)
			Base.Stop(dust)
		end
		Base.Stop(rear)
	end
	local light = Base.Light(point, HOT, 40, 9 * big)
	Base.Every(function(t)
		light.Brightness = 9 * big * math.max(1 - t / 0.16, 0)
		return t > 0.16
	end)
	Base.Stop(point)
	light.Enabled = true
	Blast.Shake(math.max(1 - far / (70 * big), 0) * 2.4 * big)
end


local function Load(body: Model?)
	local tool = body and body:FindFirstChildOfClass("Tool")
	local tip = tool and tool:FindFirstChild("Rocket", true)
	local weld = tip and tip:FindFirstChildWhichIsA("JointInstance") :: any
	if not tip or not tip:IsA("BasePart") then return end
	local rest = weld and weld.C0
	tip.Transparency = 1
	local takes = ToySums.Toys.RPG.Again * 0.95
	ToyHold.Kick(body, takes)
	Base.Say(2721754456, tip, { Loud = 0.7, Heard = 90, Near = 8, Speed = 1.35 })
	Base.Every(function(t)
		if not tip.Parent then return true end
		local at = ToyHold.Loading(t / takes)
		if at then
			tip.Transparency = 0
			if weld then weld.C0 = at * rest end
		end
		return t >= takes
	end)
end

function Rocket.Fly(id: number, name: string, from: Vector3, way: Vector3, began: number, body: Model?)
	local flight = if name == "Shell" then ToySums.SHELL else ToySums.ROCKET
	local shell = name == "Shell"
	Kick(from, way, if shell then 1.9 else 1, not shell)
	if shell then
		Base.Say(18628288625, from, { Loud = 2.6, Heard = 2200, Near = 70, Late = true })
		Base.Say(9043341776, from, { Loud = 1.2, Heard = 500, Near = 40, Lasts = 2 })
	else
		Base.Say(8741569477, from, { Loud = 1.8, Heard = 1100, Near = 34, Late = true })
		Load(body)
	end
	local low = Base.Low()
	local tail, nose = Base.Point(from), Base.Point(from + way)
	local mesh = if shell then nil else Base.Piece("Rocket")


	local line = Kit.Part("Line", Vector3.one * 0.4, Base.Holder())
	local smoke = Blast.Puffs("Smoke", { Color = ColorSequence.new(rgb(224, 220, 214), rgb(160, 158, 156)), Size = Kit.Fades(0, 2.2, 0.3, 4.6, 1, 8),
		Transparency = Kit.Fades(0, 0.25, 0.3, 0.45, 1, 1), Lifetime = NumberRange.new(1.4, 2.6), Speed = NumberRange.new(0.5, 2.4), SpreadAngle = Vector2.new(180, 180), Acceleration = V(1.2, 0.8, 0.6),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	smoke.Parent = line
	local been, owed = from - way * 2.4, 0

	local edge = Base.Point(from + V(0, 1.6, 0))
	Kit.Make("Trail", { Attachment0 = tail, Attachment1 = edge, FaceCamera = true, Texture = Kit.SOFT, TextureMode = Enum.TextureMode.Stretch, Color = ColorSequence.new(rgb(214, 210, 204), rgb(150, 148, 146)),
		Transparency = Kit.Fades(0, 0.6, 0.3, 0.78, 1, 1), WidthScale = Kit.Fades(0, 2, 0.3, 5, 1, 6), Lifetime = 1.1, MinLength = 1, LightInfluence = 1, Enabled = not shell }, tail)
	local fire = Blast.Flames("Fire", 1.6)
	fire.Rate, fire.Lifetime, fire.Speed, fire.Enabled = 60, NumberRange.new(0.06, 0.14), NumberRange.new(1, 5), not shell
	fire.Parent = tail
	local core = Kit.Make("Beam", { Attachment0 = nose, Attachment1 = tail, FaceCamera = true, Texture = Kit.SOFT, LightEmission = 1, LightInfluence = 0, Brightness = 4, Segments = 1,
		Width0 = 0.5, Width1 = 1.4, Color = ColorSequence.new(HOT, FLAME), Transparency = Kit.Fades(0, 0.1, 1, 0.75), TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0 }, tail)
	local light = Base.Light(tail, FLAME, 30, if shell then 3 else 6)
	local hum = Base.Say(9125357797, tail, { Loud = 1.6, Heard = 420, Near = 26, Loop = true, Speed = 1.5 })
	local over = false
	local function End()
		if over then return end
		over = true
		out[id] = nil
		core:Destroy()
		light:Destroy()
		if mesh then mesh:Destroy() end
		Base.Hush(hum, 0.12)
		Base.Stop(tail, 4)
		Base.Stop(edge, 4)
		Base.Stop(line, 4)
		nose:Destroy()
	end
	out[id] = End
	Base.Every(function(t)
		if over then return true end
		local at = ToySums.Where(flight, from, way, math.max(Base.Now() - began, 0))
		local ahead = ToySums.Where(flight, from, way, math.max(Base.Now() - began, 0) + 0.05)
		local along = (ahead - at).Unit
		nose.Position, tail.Position = at + along * 1.4, at - along * (if shell then 9 else 2.4)
		edge.Position = tail.Position + V(0, 1.6, 0)
		if not shell then
			local now = tail.Position
			local far = (now - been).Magnitude
			line.Size, line.CFrame = V(0.4, 0.4, math.max(far, 0.4)), CFrame.lookAlong((now + been) / 2, along)
			been = now
			owed = math.min(owed + far * (if low then 0.3 else 0.6), 40)
			smoke:Emit(math.floor(owed))
			owed %= 1
		end
		if mesh then mesh:PivotTo(CFrame.lookAlong(at, along) * CFrame.Angles(0, 0, t * 9)) end
		light.Brightness = (if shell then 3 else 6) * (0.85 + 0.15 * math.noise(t * 22))
		if t > flight.Lasts + 1 then End() return true end
		return false
	end)
end

function Rocket.Land(id: number)
	local stop = out[id]
	if stop then stop() end
end

return Rocket
