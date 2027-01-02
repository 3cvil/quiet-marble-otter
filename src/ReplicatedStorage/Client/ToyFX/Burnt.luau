--!strict

local Base = require(script.Parent:WaitForChild("Base"))
local Blast, Kit = Base.Blast, Base.Kit

local Burnt = {}
local rgb = Color3.fromRGB
local MOST = 14
local smoking: { [Model]: () -> () } = {}
local count = 0

function Burnt.Smoke(character: Model?, seconds: number)
	local torso = character and (character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart"))
	if not (character and torso and torso:IsA("BasePart")) or count >= MOST or Base.Far(torso.Position) > 500 then return end
	if smoking[character] then smoking[character]() end
	local low = Base.Low()
	local smoke = Blast.Puffs("ToySmoke", { Rate = if low then 5 else 13, Color = ColorSequence.new(rgb(46, 43, 41), rgb(110, 106, 102)), Size = Kit.Fades(0, 0.5, 1, 3.2),
		Transparency = Kit.Fades(0, 1, 0.12, 0.45, 0.6, 0.7, 1, 1), Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(30, 30),
		Acceleration = Vector3.new(1, 3.4, 0.6), Enabled = true })
	smoke.Parent = torso
	local embers = Blast.Embers("ToyEmbers", 2.2)
	embers.Rate, embers.Enabled = if low then 4 else 10, true
	embers.Parent = torso
	count += 1
	local over = false
	local function End()
		if over then return end
		over = true
		count -= 1
		smoking[character] = nil
		Base.Stop(smoke, 3)
		Base.Stop(embers, 3)
	end
	smoking[character] = End
	Base.Every(function(t)
		if over then return true end
		if t > seconds * 0.4 then embers.Enabled = false end
		if t < seconds and torso.Parent then return false end
		End()
		return true
	end)
end

return Burnt
