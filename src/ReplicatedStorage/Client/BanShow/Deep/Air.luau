--!strict


local First = require(script.Parent.Parent.Air)
local Plan = require(script.Parent.Plan)
local Ramp = require(script.Parent.Parent.Plan).Ramp

local Air = {}
local At = Plan.At
local rgb = Color3.fromRGB

local DAMP = { Brightness = 0.9, Sun = rgb(0, 24, 24), Ambient = rgb(92, 108, 108), OutdoorAmbient = rgb(104, 124, 122),
	Atmosphere = rgb(150, 172, 168), Decay = rgb(96, 120, 118), Density = 0.35, Haze = 2.6, Glare = 0, Tint = rgb(232, 250, 246), Saturation = -0.28, Contrast = 0.06,
	Clock = nil, Cover = 0.85, Thick = 0.7, Cloud = rgb(132, 150, 150), Bloom = 0.15, Rays = 0 }
local FOG = { Brightness = 0, Sun = rgb(0, 20, 22), Ambient = rgb(66, 88, 90), OutdoorAmbient = rgb(74, 102, 102),
	Atmosphere = rgb(88, 116, 116), Decay = rgb(54, 80, 84), Density = 0.44, Haze = 10, Glare = 0, Tint = rgb(214, 246, 240), Saturation = -0.3, Contrast = 0.08,
	Clock = 9, Cover = 0.95, Thick = 1, Cloud = rgb(70, 92, 94), Bloom = 0.15, Rays = 0 }
local GLOOM = { Brightness = 0.35, Sun = rgb(0, 26, 30), Ambient = rgb(62, 86, 90), OutdoorAmbient = rgb(72, 104, 106),
	Atmosphere = rgb(62, 90, 94), Decay = rgb(30, 50, 56), Density = 0.38, Haze = 3.6, Glare = 0, Tint = rgb(210, 244, 240), Saturation = -0.22, Contrast = 0.12,
	Clock = 9, Cover = 0.9, Thick = 1, Cloud = rgb(58, 78, 84), Bloom = 0.25, Rays = 0 }
local STORM = { Brightness = 1, Sun = rgb(10, 34, 40), Ambient = rgb(84, 106, 114), OutdoorAmbient = rgb(100, 130, 138),
	Atmosphere = rgb(82, 108, 118), Decay = rgb(40, 58, 68), Density = 0.3, Haze = 1.9, Glare = 0, Tint = rgb(222, 244, 248), Saturation = -0.1, Contrast = 0.12,
	Clock = 9, Cover = 0.85, Thick = 0.9, Cloud = rgb(92, 112, 122), Bloom = 0.3, Rays = 0 }
local BELOW = { Brightness = 1.4, Sun = rgb(0, 60, 70), Ambient = rgb(30, 92, 104), OutdoorAmbient = rgb(34, 110, 122),
	Atmosphere = rgb(10, 70, 84), Decay = rgb(4, 40, 54), Density = 0.72, Haze = 9, Glare = 0, Tint = rgb(170, 236, 240), Saturation = -0.05, Contrast = 0.1,
	Clock = 12, Cover = 0.9, Thick = 1, Cloud = rgb(20, 80, 92), Bloom = 0.5, Rays = 0 }
local ABYSS = { Brightness = 0.1, Sun = rgb(0, 10, 16), Ambient = rgb(8, 26, 34), OutdoorAmbient = rgb(8, 28, 36),
	Atmosphere = rgb(2, 14, 20), Decay = rgb(0, 6, 10), Density = 0.8, Haze = 10, Glare = 0, Tint = rgb(160, 220, 232), Saturation = -0.2, Contrast = 0.14,
	Clock = 12, Cover = 0.9, Thick = 1, Cloud = rgb(4, 18, 24), Bloom = 0.3, Rays = 0 }

local STEPS = {
	{ 0, 0, DAMP },
	{ 1.6, At.Hide - 0.15, FOG },
	{ At.Hide + 0.2, At.Horn + 1.2, GLOOM },
	{ At.Pull, At.Sink, FOG },
	{ At.Sink + 0.1, At.Burst - 0.2, STORM },
	{ At.Home - 0.8, At.Home - 0.05, FOG },
}


function Air.At(t: number, _count: number, under: number?): (any, number, string?, number)
	local look: any = First.Run(STEPS, t)
	local glow = Plan.Glow(t)
	if glow > 0.01 then
		look = table.clone(look)
		look.OutdoorAmbient = (look.OutdoorAmbient :: Color3):Lerp(rgb(150, 186, 194), 0.5 * glow)
		look.Cloud = (look.Cloud :: Color3):Lerp(rgb(206, 236, 240), 0.7 * glow)
	end
	if under and under > 0 then look = First.Blend(look, First.Blend(BELOW, ABYSS, Ramp(t, At.Down + 0.6, Plan.Under)), under) end
	local share = Ramp(t, 0, 2.2) * (1 - Ramp(t, At.Home, Plan.Length))
	return look, share, if t >= At.Hide and t < At.Home then "Storm" else nil, 0.95 * Ramp(t, 0, 2.4) * (1 - Ramp(t, At.Home, Plan.Length))
end

return Air
