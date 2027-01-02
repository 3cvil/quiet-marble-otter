--!strict


local First = require(script.Parent.Parent.Air)
local Plan = require(script.Parent.Plan)
local Ramp = require(script.Parent.Parent.Plan).Ramp

local Air = {}
local At = Plan.At
local rgb = Color3.fromRGB


local STILL = { Brightness = 1, Sun = rgb(10, 20, 24), Ambient = rgb(98, 106, 110), OutdoorAmbient = rgb(112, 122, 126),
	Atmosphere = rgb(150, 162, 166), Decay = rgb(98, 110, 116), Density = 0.34, Haze = 2.2, Glare = 0, Tint = rgb(238, 248, 250), Saturation = -0.45, Contrast = 0.08,
	Clock = nil, Cover = 0.85, Thick = 0.8, Cloud = rgb(120, 130, 136), Bloom = 0.15, Rays = 0 }
local WALL = { Brightness = 0, Sun = rgb(10, 16, 24), Ambient = rgb(66, 74, 86), OutdoorAmbient = rgb(74, 84, 98),
	Atmosphere = rgb(56, 64, 76), Decay = rgb(34, 40, 50), Density = 0.42, Haze = 10, Glare = 0, Tint = rgb(226, 238, 255), Saturation = -0.4, Contrast = 0.12,
	Clock = 0, Cover = 0.96, Thick = 1, Cloud = rgb(48, 54, 64), Bloom = 0.2, Rays = 0 }
local STORM = { Brightness = 0.5, Sun = rgb(20, 30, 60), Ambient = rgb(72, 82, 100), OutdoorAmbient = rgb(80, 94, 118),
	Atmosphere = rgb(50, 60, 80), Decay = rgb(26, 32, 46), Density = 0.3, Haze = 1.4, Glare = 0, Tint = rgb(222, 234, 255), Saturation = -0.2, Contrast = 0.14,
	Clock = 0, Cover = 0.8, Thick = 0.9, Cloud = rgb(58, 66, 82), Bloom = 0.45, Rays = 0 }
local HUSH = { Brightness = 0.15, Sun = rgb(10, 14, 30), Ambient = rgb(38, 44, 58), OutdoorAmbient = rgb(42, 50, 68),
	Atmosphere = rgb(24, 30, 42), Decay = rgb(10, 13, 20), Density = 0.32, Haze = 1.8, Glare = 0, Tint = rgb(214, 228, 255), Saturation = -0.3, Contrast = 0.18,
	Clock = 0, Cover = 0.85, Thick = 1, Cloud = rgb(24, 28, 38), Bloom = 0.5, Rays = 0 }
local FLASH = { Brightness = 2.6, Sun = rgb(60, 90, 160), Ambient = rgb(168, 184, 214), OutdoorAmbient = rgb(198, 214, 244),
	Atmosphere = rgb(168, 190, 232), Decay = rgb(98, 118, 168), Density = 0.3, Haze = 1.6, Glare = 0.4, Tint = rgb(236, 243, 255), Saturation = -0.25, Contrast = 0.16,
	Clock = 0, Cover = 0.8, Thick = 0.9, Cloud = rgb(188, 206, 246), Bloom = 0.8, Rays = 0 }

local STEPS = {
	{ 0, 0, STILL },
	{ At.Wind, At.Veil + 0.3, WALL },
	{ At.Eye, At.God, STORM },
	{ At.Hush - 0.2, At.Hush + 0.45, HUSH },
	{ At.Strike + 0.4, At.Stand + 0.6, STORM },
	{ At.Home - 0.75, At.Home - 0.1, WALL },
}

function Air.At(t: number, count: number): (any, number, string?, number)
	local look: any = First.Run(STEPS, t)
	local flash = Plan.Flash(t, count)
	if flash > 0.005 then look = First.Blend(look, FLASH, flash) end
	local share = Ramp(t, 0, At.Wind) * (1 - Ramp(t, At.Home, Plan.Length))
	local box = if t >= At.Veil + 0.35 and t < At.Home then "Storm" else nil

	return look, share, box, 0.96 * Ramp(t, 0, At.Wind) * (1 - Ramp(t, At.Home - 0.6, Plan.Length))
end

return Air
