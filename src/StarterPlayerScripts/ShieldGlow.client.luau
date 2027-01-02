


local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local PULSE = TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local OWN_FOR = 8
local FADE = TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local player = Players.LocalPlayer
local pulses: { [Instance]: Tween } = {}


local function Covered(glow: Instance) (glow :: Highlight).Enabled = not player:GetAttribute("MenuOpen") end
player:GetAttributeChangedSignal("MenuOpen"):Connect(function() for glow in pulses do Covered(glow) end end)

local function Add(glow: Instance)
	if pulses[glow] then return end
	Covered(glow)
	pulses[glow] = TweenService:Create(glow, PULSE, { FillTransparency = 0.72 })
	pulses[glow]:Play()
	local character = player.Character
	if not character or not glow:IsDescendantOf(character) then return end
	task.delay(OWN_FOR, function()
		if not pulses[glow] then return end
		pulses[glow]:Cancel()
		pulses[glow] = TweenService:Create(glow, FADE, { FillTransparency = 1 })
		pulses[glow]:Play()
	end)
end
for _, glow in CollectionService:GetTagged("ShieldGlow") do Add(glow) end
CollectionService:GetInstanceAddedSignal("ShieldGlow"):Connect(Add)
CollectionService:GetInstanceRemovedSignal("ShieldGlow"):Connect(function(glow)
	if pulses[glow] then pulses[glow]:Cancel() end
	pulses[glow] = nil
end)
