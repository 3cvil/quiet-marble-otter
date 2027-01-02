--!strict


local Players = game:GetService("Players")

local Base = require(script.Parent:WaitForChild("Base"))
local ScreenGrade = require(script.Parent.Parent:WaitForChild("ScreenGrade"))
local Blast, Kit = Base.Blast, Base.Kit

local Slap = {}
local V, rgb = Vector3.new, Color3.fromRGB
local WIND, HIT, BACK = 0.1, 0.18, 0.5

local swinging: { [Model]: boolean } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
function Slap.Swing(character: Model?, way: Vector3)
	local torso = character and character:FindFirstChild("Torso")
	local shoulder = torso and torso:FindFirstChild("Right Shoulder")
	if not (character and shoulder and shoulder:IsA("Motor6D")) or swinging[character] or Base.Far((torso :: BasePart).Position) > 400 then return end
	swinging[character] = true
	local rest = shoulder.C0
	local tool = character:FindFirstChildOfClass("Tool")
	local hand = tool and tool:FindFirstChild("Hand", true)
	local trail: Trail? = nil
	if hand and hand:IsA("BasePart") then
		local top, foot = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, foot.Position = V(0, hand.Size.Y * 0.45, 0), V(0, -hand.Size.Y * 0.3, 0)
		top.Parent, foot.Parent = hand, hand
		trail = Kit.Make("Trail", { Attachment0 = top, Attachment1 = foot, Lifetime = 0.16, LightEmission = 0.4, LightInfluence = 0, Transparency = Kit.Fades(0, 0.55, 1, 1),
			Color = ColorSequence.new(rgb(255, 240, 222)), FaceCamera = false }, hand)
		Base.After(BACK + 0.2, function()
			top:Destroy()
			foot:Destroy()
			if trail then trail:Destroy() end
		end)
	end
	Base.Say(9113077334, torso, { Loud = 1.2, Heard = 160, Near = 14, Speed = 1.7, Lasts = 0.6 })
	Base.Every(function(t)
		if t >= BACK or not shoulder.Parent then
			swinging[character] = nil
			if shoulder.Parent then shoulder.C0 = rest end
			return true
		end

		local turn = if t < WIND then -1.25 * (t / WIND) elseif t < HIT then -1.25 + 3.15 * ((t - WIND) / (HIT - WIND)) else 1.9 * (1 - ((t - HIT) / (BACK - HIT)) ^ 2)
		shoulder.C0 = CFrame.new(rest.Position) * CFrame.Angles(0, turn, 0) * rest.Rotation
		return false
	end)
end

function Slap.Hit(character: Model?, middle: Vector3, way: Vector3, any: boolean)
	if not any then return end
	local far = Base.Far(middle)
	if far > 700 then return end
	local low = Base.Low()
	local facing = CFrame.lookAlong(middle, way)

	local plate = Kit.Part("Ring", V(5, 0.2, 5), Base.Holder())
	plate.CFrame = facing * CFrame.Angles(-math.pi / 2, 0, 0)
	Base.Smoke("Vapour", plate, { Color = ColorSequence.new(rgb(232, 230, 226)), Size = Kit.Fades(0, 1.2, 0.4, 3, 1, 5), Transparency = Kit.Fades(0, 0.6, 0.35, 0.72, 1, 1), Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(70, 84),
		Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, SpreadAngle = Vector2.zero, Drag = 6 }):Emit(if low then 14 else 40)
	Base.Stop(plate, 1.5)
	Base.Ring(facing * CFrame.Angles(math.pi / 2, 0, 0), 30, 0.16, rgb(255, 255, 255), 0.3)
	local floor = Base.Under(middle, 12)
	if floor then Base.Ring(CFrame.new(floor.Position + V(0, 0.15, 0)), 46, 0.5, rgb(232, 220, 204), 0.5, Kit.CLOUD_RING) end
	local point = Base.Point(middle)
	point.CFrame = facing * CFrame.Angles(-math.pi / 2, 0, 0)
	Kit.Emitter("Burst", point, 0, false, { Texture = Kit.SOFT, LightEmission = 0.8, Brightness = 2, Color = ColorSequence.new(rgb(255, 244, 226)), Size = Kit.Fades(0, 3, 0.4, 13, 1, 15),
		Transparency = Kit.Fades(0, 0.25, 1, 1), Lifetime = NumberRange.new(0.16), Speed = NumberRange.new(0) }):Emit(1)
	Base.Smoke("Dust", point, { Color = ColorSequence.new(rgb(206, 198, 186)), Size = Kit.Fades(0, 1.4, 1, 8), Transparency = Kit.Fades(0, 0.45, 1, 1),
		Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(26, 80), SpreadAngle = Vector2.new(26, 26), Drag = 4 }):Emit(if low then 7 else 18)

	Kit.Emitter("Lines", point, 0, false, { Texture = Blast.Textures.Spark, LightEmission = 0.6, Brightness = 2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(2.6), Color = ColorSequence.new(rgb(255, 250, 242)),
		Size = Kit.Fades(0, 1.5, 1, 0), Transparency = Kit.Fades(0, 0.3, 1, 1), Lifetime = NumberRange.new(0.14, 0.3), Speed = NumberRange.new(90, 150), SpreadAngle = Vector2.new(24, 24), Drag = 2 }):Emit(if low then 6 else 16)
	Base.Stop(point, 2)

	for _, player in Players:GetPlayers() do
		local body = player.Character
		local root = body and body:FindFirstChild("HumanoidRootPart")
		if not (body and root and root:IsA("BasePart")) or body == character or (root.Position - middle).Magnitude > 14 then continue end
		local dust = Blast.Puffs("Wake", { Rate = if low then 26 else 80, Color = ColorSequence.new(rgb(226, 220, 210)), Size = Kit.Fades(0, 1.6, 1, 6), Transparency = Kit.Fades(0, 0.4, 0.5, 0.65, 1, 1),
			Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(0, 1.5), Enabled = true })
		dust.Parent = root
		Base.After(0.9, function() Base.Stop(dust, 2) end)
	end
	Base.Say(9126099928, middle, { Loud = 2.2, Heard = 900, Near = 26, Skip = 0.62, Speed = 1.35, Lasts = 1.3, Late = true })
	Base.Say(9113508185, middle, { Loud = 2.6, Heard = 300, Near = 20, Speed = 0.85, Lasts = 1 })
	Blast.Shake(2.6 * math.max(1 - far / 90, 0))
	if character and character == Players.LocalPlayer.Character then
		Base.Say(9126009582, nil, { Loud = 1.5, Speed = 0.7, Lasts = 1.6 })
		Base.Punch(-15, 0.75)
		ScreenGrade.Pulse("Slap", { Saturation = -0.65, Contrast = 0.12 }, 1, 0.03, 0.75)
	end
end

return Slap
