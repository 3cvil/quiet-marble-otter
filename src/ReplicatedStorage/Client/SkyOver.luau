--!strict




export type Look = {
	Brightness: number, Sun: Color3, Ambient: Color3, OutdoorAmbient: Color3, Atmosphere: Color3, Decay: Color3,
	Density: number, Haze: number, Glare: number, Tint: Color3, Saturation: number, Contrast: number,
	Clock: number?,
	Cover: number, Thick: number, Cloud: Color3,
	Bloom: number, Rays: number,
}

local Lighting = game:GetService("Lighting")

local HOLD = 0.5

local SkyOver = {}

local look: Look? = nil
local share, box, hush = 0, nil :: Sky?, 0
local until_ = 0



function SkyOver.Put(new: Look, amount: number, sky: Sky?, quiet: number)
	look, share, box, hush = new, amount, sky, quiet
	until_ = os.clock() + HOLD
end

function SkyOver.Clear()
	until_, look, box = 0, nil, nil
end

function SkyOver.Get(): (Look?, number, Sky?)
	if os.clock() >= until_ then return nil, 0, nil end
	return look, share, box
end

function SkyOver.Hush(): number
	return if os.clock() < until_ then hush else 0
end



type Parts = { Clouds: Clouds, Bloom: BloomEffect, Rays: SunRaysEffect }
local ours: Parts? = nil
local own: Sky? = nil
local cover, thick, tint = 0, 0, nil :: Color3?

local function Box(sky: Sky?)
	local shown = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		if shown == sky then return end
		if shown and not own then own = shown end
		if shown then shown.Parent = nil end
		sky.Parent = Lighting
	elseif own then
		if shown and shown ~= own then shown.Parent = nil end
		own.Parent = Lighting
		own = nil
	end
end


function SkyOver.Dress(new: Look, amount: number, sky: Sky?)
	local made: Parts = ours or { Clouds = Instance.new("Clouds"), Bloom = Instance.new("BloomEffect"), Rays = Instance.new("SunRaysEffect") }
	if not ours then
		local city = workspace.Terrain:FindFirstChild("CityClouds")
		if city and city:IsA("Clouds") and city.Enabled then cover, thick, tint = city.Cover, city.Density, city.Color else cover, thick, tint = 0, 0, nil end
	end
	made.Clouds.Cover, made.Clouds.Density = cover + (new.Cover - cover) * amount, thick + (new.Thick - thick) * amount
	made.Clouds.Color = if tint then tint:Lerp(new.Cloud, amount) else new.Cloud
	made.Bloom.Intensity, made.Bloom.Size, made.Bloom.Threshold = new.Bloom * amount, 40, 1.15
	made.Rays.Intensity, made.Rays.Spread = new.Rays * amount, 0.8
	if not ours then
		ours = made
		made.Clouds.Parent, made.Bloom.Parent, made.Rays.Parent = workspace.Terrain, Lighting, Lighting
	end
	Box(sky)
end
function SkyOver.Undress()
	if ours then
		for _, thing in ours :: any do thing:Destroy() end
		ours = nil
	end
	Box(nil)
end

return SkyOver
