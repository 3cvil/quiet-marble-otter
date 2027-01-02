--!strict



local Plan = require(script.Parent.Plan)
local SkyOver = require(script.Parent.Parent.SkyOver)

local Air = {}

local At = Plan.At
local Ramp = Plan.Ramp
local rgb = Color3.fromRGB
type Look = SkyOver.Look

local STILL: Look = { Brightness = 1.2, Sun = rgb(40, 34, 20), Ambient = rgb(118, 114, 106), OutdoorAmbient = rgb(132, 127, 117),
	Atmosphere = rgb(206, 200, 186), Decay = rgb(170, 160, 142), Density = 0.33, Haze = 2.4, Glare = 0.2, Tint = rgb(255, 250, 240), Saturation = -0.3, Contrast = 0.04,
	Clock = nil, Cover = 0.6, Thick = 0.5, Cloud = rgb(214, 208, 196), Bloom = 0.2, Rays = 0 }
local GOLD_VEIL: Look = { Brightness = 0, Sun = rgb(60, 44, 10), Ambient = rgb(200, 190, 168), OutdoorAmbient = rgb(226, 214, 188),
	Atmosphere = rgb(255, 246, 220), Decay = rgb(255, 232, 190), Density = 0.42, Haze = 10, Glare = 2, Tint = rgb(255, 247, 228), Saturation = -0.05, Contrast = 0.06,
	Clock = 13, Cover = 0.75, Thick = 0.7, Cloud = rgb(255, 238, 205), Bloom = 0.5, Rays = 0.05 }
local HEAVEN: Look = { Brightness = 2.6, Sun = rgb(70, 48, 8), Ambient = rgb(140, 130, 112), OutdoorAmbient = rgb(170, 158, 134),
	Atmosphere = rgb(255, 230, 192), Decay = rgb(240, 190, 140), Density = 0.29, Haze = 0.95, Glare = 0.15, Tint = rgb(255, 248, 232), Saturation = 0.08, Contrast = 0.1,
	Clock = 13, Cover = 0.52, Thick = 0.35, Cloud = rgb(255, 240, 214), Bloom = 0.35, Rays = 0.08 }
local PEAK: Look = { Brightness = 3.4, Sun = rgb(90, 66, 20), Ambient = rgb(190, 182, 166), OutdoorAmbient = rgb(214, 204, 184),
	Atmosphere = rgb(255, 240, 218), Decay = rgb(250, 212, 170), Density = 0.32, Haze = 1.9, Glare = 0.6, Tint = rgb(255, 251, 240), Saturation = 0, Contrast = 0.04,
	Clock = 13, Cover = 0.5, Thick = 0.3, Cloud = rgb(255, 248, 232), Bloom = 0.6, Rays = 0.14 }
local BLACK_VEIL: Look = { Brightness = 0, Sun = rgb(40, 0, 0), Ambient = rgb(88, 62, 60), OutdoorAmbient = rgb(100, 64, 60),
	Atmosphere = rgb(26, 6, 6), Decay = rgb(16, 2, 2), Density = 0.42, Haze = 10, Glare = 0, Tint = rgb(255, 226, 218), Saturation = -0.12, Contrast = 0.12,
	Clock = 0, Cover = 0.95, Thick = 1, Cloud = rgb(34, 6, 6), Bloom = 0.3, Rays = 0 }
local HELL: Look = { Brightness = 1.3, Sun = rgb(150, 20, 0), Ambient = rgb(205, 146, 134), OutdoorAmbient = rgb(240, 160, 142),
	Atmosphere = rgb(58, 8, 5), Decay = rgb(24, 3, 2), Density = 0.4, Haze = 2.6, Glare = 0, Tint = rgb(255, 214, 204), Saturation = 0.04, Contrast = 0.05,
	Clock = 0, Cover = 0.72, Thick = 0.85, Cloud = rgb(96, 14, 10), Bloom = 0.7, Rays = 0 }
local RED_VEIL: Look = { Brightness = 0, Sun = rgb(40, 0, 0), Ambient = rgb(130, 104, 100), OutdoorAmbient = rgb(152, 118, 110),
	Atmosphere = rgb(112, 54, 44), Decay = rgb(70, 28, 22), Density = 0.4, Haze = 10, Glare = 0, Tint = rgb(255, 228, 220), Saturation = -0.1, Contrast = 0.12,
	Clock = 0, Cover = 0.8, Thick = 0.8, Cloud = rgb(70, 30, 26), Bloom = 0.2, Rays = 0 }

local STEPS: { { any } } = {
	{ -Plan.Lead, -Plan.Lead, STILL },
	{ -0.4, At.Gold - 0.4, GOLD_VEIL },
	{ At.Gold, At.Gold + 2, HEAVEN },
	{ 7.8, At.Stop - 0.2, PEAK },
	{ At.Die - 0.2, At.Red - 0.05, BLACK_VEIL },
	{ At.Red, At.Red + 2.2, HELL },
	{ At.Shut - 0.2, At.Home - 0.05, RED_VEIL },
}

local function Blend(a: any, b: any, x: number): any
	local out = {}
	for key, value in a do
		local other = b[key]
		if key == "Clock" or other == nil then
			out[key] = value
		elseif typeof(value) == "Color3" then
			out[key] = value:Lerp(other, x)
		else
			out[key] = value + (other - value) * x
		end
	end
	out.Clock = if x >= 1 then b.Clock else a.Clock
	return out
end
Air.Blend = Blend


function Air.Run(steps: { { any } }, t: number): Look
	local look: any = steps[1][3]
	for i = 2, #steps do
		local step = steps[i]
		if t <= step[1] then break end
		look = Blend(look, step[3], Ramp(t, step[1], step[2]))
	end
	return look
end


function Air.At(t: number): (Look, number, string?, number)
	local look: any = Air.Run(STEPS, t)
	local glow = Plan.Bolt(t)
	if glow > 0.01 then
		look = table.clone(look)
		look.OutdoorAmbient = (look.OutdoorAmbient :: Color3):Lerp(rgb(170, 96, 84), 0.35 * glow)
		look.Cloud = (look.Cloud :: Color3):Lerp(rgb(255, 120, 90), 0.5 * glow)
	end
	local share = Ramp(t, -Plan.Lead, At.Gold - 1.5) * (1 - Ramp(t, At.Home, Plan.Length))
	local box = if t < At.Gold or t >= At.Home then nil elseif t < At.Red then "Heaven" else "Hell"
	return look, share, box, 0.95 * Ramp(t, -Plan.Lead, 1) * (1 - Ramp(t, At.Boom, Plan.Length))
end

return Air
