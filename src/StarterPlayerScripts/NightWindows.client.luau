


local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local Spread = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Spread"))

local LIT_SHARE = 0.2
local WARM = if Hell.On() then { Color3.fromRGB(150, 34, 16), Color3.fromRGB(120, 20, 12), Color3.fromRGB(160, 62, 22) }
	else { Color3.fromRGB(150, 112, 66), Color3.fromRGB(140, 118, 82), Color3.fromRGB(96, 104, 124) }
local LOOK_GLOW = 4
local DAY_COLOR = Color3.fromRGB(28, 32, 36)

local function isNight()
	local t = Lighting.ClockTime
	return t >= 18.5 or t < 6
end


local function Pick(p: BasePart): number
	local pos = p.Position
	return math.abs(math.sin(pos.X * 12.9898 + pos.Y * 78.233 + pos.Z * 37.719) * 43758.5453) % 1
end

local function Set(p: Instance, night: boolean)
	if not p:IsA("BasePart") then return end
	local n = Pick(p)
	local look = p:FindFirstChild("WindowLook")
	if night and n < LIT_SHARE then
		p.Material = Enum.Material.SmoothPlastic
		p.Color = WARM[math.floor(n / LIT_SHARE * #WARM) + 1]
		if look then look.Color3 = Color3.new(p.Color.R * LOOK_GLOW, p.Color.G * LOOK_GLOW, p.Color.B * LOOK_GLOW) end
	else
		p.Material = Enum.Material.Glass
		p.Color = DAY_COLOR
		if look then look.Color3 = Color3.new(1, 1, 1) end
	end
end

local lit = nil
local Switch = Spread.New(function(p: Instance) Set(p, lit == true) end)
local function apply()
	local night = isNight()
	if night == lit then return end
	lit = night
	Switch(CollectionService:GetTagged("NightWindow"))
end

apply()

CollectionService:GetInstanceAddedSignal("NightWindow"):Connect(function(p) Set(p, lit == true) end)
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(apply)
