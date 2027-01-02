
local TweenService = game:GetService("TweenService")

local GOLD = Color3.fromRGB(232, 192, 92)
local PULSE = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local GuideRing = {}

local ring: UIStroke? = nil
local pulse: Tween? = nil


function GuideRing.On(): GuiObject?
	return ring and ring.Parent :: GuiObject?
end

function GuideRing.Clear()
	if pulse then pulse:Cancel() end
	if ring then ring:Destroy() end
	ring, pulse = nil, nil
end

function GuideRing.Ring(button: GuiObject)
	if GuideRing.On() == button then return end
	GuideRing.Clear()
	local stroke = Instance.new("UIStroke")
	stroke.Name = "GuideRing"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = button
	local tween = TweenService:Create(stroke, PULSE, { Thickness = 5, Transparency = 0.35 })
	tween:Play()
	ring, pulse = stroke, tween
end

return GuideRing
