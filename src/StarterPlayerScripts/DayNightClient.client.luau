

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DayNight = require(ReplicatedStorage:WaitForChild("DayNight"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local SkyOver = require(ReplicatedStorage.Client:WaitForChild("SkyOver"))
local Spread = require(ReplicatedStorage.Client:WaitForChild("Spread"))
local StreamIn = require(ReplicatedStorage.Client:WaitForChild("StreamIn"))


local LAMP_COLOURS = {
	["Street Light"] = Color3.fromRGB(255, 186, 108), ["Lamp post"] = Color3.fromRGB(255, 186, 108),
	["Fancy Lamp Post"] = Color3.fromRGB(255, 204, 146), ["Side Building light"] = Color3.fromRGB(216, 238, 224),
}
local LAMP_BOOST = 2.6
local LAMP_REACH = 1.7
local LAMP_ANGLE = 150



local DAY = {
	Brightness = 1.5,
	Sun = Color3.fromRGB(22, 16, 4),
	Ambient = Color3.fromRGB(98, 103, 105),
	OutdoorAmbient = Color3.fromRGB(132, 138, 141),
	Atmosphere = Color3.fromRGB(172, 166, 148),
	Decay = Color3.fromRGB(98, 94, 80),
	Density = 0.37,
	Haze = 1.9,
	Glare = 0,
	Tint = Color3.fromRGB(248, 243, 228),
	Saturation = -0.25,
	Contrast = 0.17,
	Cloud = Color3.fromRGB(205, 205, 206),
	Cover = 0.74,
	Thick = 0.28,
}
local DUSK = {
	Brightness = 1.1,
	Sun = Color3.fromRGB(28, 13, 0),
	Ambient = Color3.fromRGB(84, 78, 81),
	OutdoorAmbient = Color3.fromRGB(110, 100, 103),
	Atmosphere = Color3.fromRGB(158, 114, 88),
	Decay = Color3.fromRGB(92, 66, 60),
	Density = 0.4,
	Haze = 2.2,
	Glare = 0.3,
	Tint = Color3.fromRGB(246, 228, 208),
	Saturation = -0.15,
	Contrast = 0.15,
	Cloud = Color3.fromRGB(255, 188, 150),
	Cover = 0.64,
	Thick = 0.2,
}

local NIGHT = {
	Brightness = 0.7,
	Sun = Color3.new(),
	Ambient = Color3.fromRGB(50, 58, 62),
	OutdoorAmbient = Color3.fromRGB(68, 82, 88),
	Atmosphere = Color3.fromRGB(76, 66, 60),
	Decay = Color3.fromRGB(38, 36, 40),
	Density = 0.36,
	Haze = 1.4,
	Glare = 0,
	Tint = Color3.fromRGB(228, 232, 238),
	Saturation = -0.18,
	Contrast = 0.12,
	Cloud = Color3.fromRGB(196, 202, 210),
	Cover = 0.74,
	Thick = 0.28,
}



local HELL = {
	Brightness = 2,
	Sun = Color3.fromRGB(60, 8, 0),
	Ambient = Color3.fromRGB(140, 92, 84),
	OutdoorAmbient = Color3.fromRGB(206, 132, 114),
	Atmosphere = Color3.fromRGB(255, 70, 36),
	Decay = Color3.fromRGB(190, 30, 14),
	Density = 0.34,
	Haze = 2,
	Glare = 0,
	Tint = Color3.fromRGB(255, 222, 214),
	Saturation = -0.05,
	Contrast = 0.12,
}

local HELL_LIT = table.clone(HELL)
HELL_LIT.Brightness, HELL_LIT.Ambient, HELL_LIT.OutdoorAmbient = 3, Color3.fromRGB(158, 104, 92), Color3.fromRGB(255, 176, 150)
local HellPlan = if Hell.On() then require(ReplicatedStorage.Client:WaitForChild("HellFX"):WaitForChild("Plan")) else nil
local function HellFlash(): number
	local flash = if HellPlan then HellPlan.Flash(workspace:GetServerTimeNow()) else nil
	return if flash then flash.Level else 0
end
local HELL_LAMP = Color3.fromRGB(255, 104, 52)

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)



local WANDER, WANDER_TIME = 0.08, 200
local SNOW_COVER = 0.12
local clouds = Instance.new("Clouds")
clouds.Name = "CityClouds"
clouds.Enabled = false
clouds.Parent = workspace.Terrain
workspace.GlobalWind = Vector3.new(14, 0, 8)
local function Drift(preset)
	local ours = not Hell.On()
	for _, other in workspace.Terrain:GetChildren() do
		if other ~= clouds and other:IsA("Clouds") then ours = false end
	end
	clouds.Enabled = ours
	if not ours then return end
	local wander = math.noise(workspace:GetServerTimeNow() % 1e5 / WANDER_TIME, 0.5) * 2 * WANDER
	local snow = (tonumber(workspace:GetAttribute("Snowing")) or 0) * SNOW_COVER

	clouds.Cover += (math.clamp(preset.Cover + wander + snow, 0, 1) - clouds.Cover) * 0.02
	clouds.Density, clouds.Color = preset.Thick, preset.Cloud
end
clouds.Cover = DAY.Cover

local function Blend(a, b, t)
	local out = {}
	for key, value in a do
		if typeof(value) == "Color3" then out[key] = value:Lerp(b[key], t) else out[key] = value + (b[key] - value) * t end
	end
	return out
end


local function Daylight(clock: number): number
	local morning = math.clamp((clock - 5.6) / 1.4, 0, 1)
	local evening = math.clamp((18.6 - clock) / 1.8, 0, 1)
	return math.min(morning, evening)
end




local NIGHT_LIGHT = 1.6
local function Night()
	local scale = Lighting:GetAttribute("NightLight")
	if type(scale) ~= "number" then scale = NIGHT_LIGHT end
	if scale == 1 then return NIGHT end
	local out = table.clone(NIGHT)
	out.Brightness = NIGHT.Brightness * scale
	for _, key in { "Ambient", "OutdoorAmbient" } do
		local c = NIGHT[key]
		out[key] = Color3.new(math.min(c.R * scale, 1), math.min(c.G * scale, 1), math.min(c.B * scale, 1))
	end
	return out
end


local function Apply(clock: number, over: SkyOver.Look?, share: number)
	local light = if Hell.On() then 0 else Daylight(clock)
	local preset
	if Hell.On() then
		preset = Blend(HELL, HELL_LIT, HellFlash())
	elseif light >= 0.5 then
		preset = Blend(DUSK, DAY, (light - 0.5) * 2)
	else
		preset = Blend(Night(), DUSK, light * 2)
	end
	if over then preset = Blend(preset, over, share) end
	Lighting.Brightness = preset.Brightness
	Lighting.Ambient = preset.Ambient
	Lighting.OutdoorAmbient = preset.OutdoorAmbient
	Lighting.ColorShift_Top = preset.Sun
	atmosphere.Color = preset.Atmosphere
	atmosphere.Decay = preset.Decay


	local clear = Lighting:GetAttribute("ClearAir") or 0
	atmosphere.Density = preset.Density * (1 - 0.6 * clear)
	atmosphere.Haze = preset.Haze * (1 - 0.8 * clear)
	atmosphere.Glare = preset.Glare
	Drift(preset)
	ScreenGrade.Set("City", { Tint = preset.Tint, Saturation = preset.Saturation, Contrast = preset.Contrast }, 1)
	return light
end

local lamps = {}
local lampsOn = nil


local SAG, SAG_FOR, SAG_EVERY = 0.35, 0.9, NumberRange.new(9, 22)
local function LampModel(light: Light): Instance?
	return light:FindFirstAncestorWhichIsA("Model")
end
local function LampOn(light: Light): boolean
	local model = LampModel(light)
	return lampsOn == true and not light.Parent:GetAttribute("Broken") and not (model and model:GetAttribute("Dead"))
end




local function Glow(part: Instance)
	if not part:IsA("BasePart") or lampsOn == nil or part:GetAttribute("Broken") then return end
	if part:GetAttribute("DayMaterial") == nil then
		part:SetAttribute("DayMaterial", part.Material)
		part:SetAttribute("DayColor", part.Color)
	end
	local day, colour = part:GetAttribute("DayMaterial"), part:GetAttribute("DayColor")
	local model = part:FindFirstAncestorWhichIsA("Model")
	local on = lampsOn and not (model and model:GetAttribute("Dead"))
	part.Material = if on then Enum.Material.Neon else day
	part.Color = if on then part:GetAttribute("NightColor") or colour else colour
end
CollectionService:GetInstanceAddedSignal("LitAtNight"):Connect(Glow)
local flickering: { [Light]: number } = {}
local watching: { [Light]: { RBXScriptConnection } } = {}
local function Forget(light: Light)
	lamps[light], flickering[light] = nil, nil
	for _, link in watching[light] or {} do link:Disconnect() end
	watching[light] = nil
end
local rooms: { [Light]: boolean } = {}

local function AddLight(light: Instance)
	if not light:IsA("Light") then return end
	if light.Parent and light.Parent.Name == "Bulb" then rooms[light] = true end
	local model = light:FindFirstAncestorWhichIsA("Model")
	local colour = model and LAMP_COLOURS[model.Name]
	local bulb = light.Parent and light.Parent:HasTag("LitAtNight")
	if colour or bulb then
		if not light:GetAttribute("Made") then light:SetAttribute("Made", Vector2.new(light.Brightness, light.Range)) end
		local made = light:GetAttribute("Made") :: Vector2
		lamps[light] = made.X * (if colour then LAMP_BOOST else 1)
		if colour or Hell.On() then light.Color = if Hell.On() then HELL_LAMP else colour :: Color3 end
		light.Brightness = lamps[light]
		if colour then light.Range = math.min(made.Y * LAMP_REACH, 60) end
		if colour and (light:IsA("SpotLight") or light:IsA("SurfaceLight")) then
			light.Angle = math.max(light.Angle, LAMP_ANGLE)
		end
		if model:GetAttribute("Flicker") then flickering[light] = os.clock() + math.random() * SAG_EVERY.Max end
		if lampsOn ~= nil then light.Enabled = LampOn(light) end

		for _, link in watching[light] or {} do link:Disconnect() end
		watching[light] = {
			light.Parent:GetAttributeChangedSignal("Broken"):Connect(function()
				if lampsOn ~= nil then light.Enabled = LampOn(light) end
				if bulb then task.delay(0.2, function() if light.Parent then Glow(light.Parent) end end) end
			end),

			light.AncestryChanged:Connect(function()
				if not light:IsDescendantOf(workspace) then Forget(light) end
			end),
			light.Destroying:Connect(function() Forget(light) end),
		}
	end
end
for _, d in workspace:GetDescendants() do AddLight(d) end
StreamIn.Each(StreamIn.LIGHTS, AddLight)
local SwitchLamps = Spread.New(function(light: Light)
	if lamps[light] and light.Parent then light.Enabled = LampOn(light) end
end)
local SwitchGlows = Spread.New(Glow)




local SHADED, SHADE_REACH, SHADE_EVERY = 4, 80, 1
local WIDE = 30
local shaded: { [Light]: boolean } = {}
local function Shade()
	local near = {}
	local eye = workspace.CurrentCamera.CFrame.Position
	local function Add(light: Light)
		local holder = light.Parent
		local at = if not holder or not light.Enabled then nil elseif holder:IsA("Attachment") then holder.WorldPosition elseif holder:IsA("BasePart") then holder.Position else nil
		local away = at and (at - eye).Magnitude
		if away and away < SHADE_REACH then table.insert(near, { Light = light, Away = away }) end
	end
	for light in lamps do
		if light.Range >= WIDE then Add(light) end
	end
	for light in rooms do
		if light:IsDescendantOf(workspace) then Add(light) else rooms[light] = nil end
	end
	table.sort(near, function(a, b) return a.Away < b.Away end)
	local now: { [Light]: boolean } = {}
	for i = 1, math.min(#near, SHADED) do now[near[i].Light] = true end
	for light in shaded do
		if not now[light] then light.Shadows = false end
	end
	for light in now do light.Shadows = true end
	shaded = now
end

local covered = false
local fixed: number? = nil
local sinceLook = math.huge
local sinceFlicker = 0
local sinceShade = 0
local sinceSun = math.huge
RunService.Heartbeat:Connect(function(dt)
	if Lighting:GetAttribute("StudioScene") then return end
	local clock = DayNight.Clock()
	local over, share, box = SkyOver.Get()
	if over then
		SkyOver.Dress(over, share, box)
	elseif covered then
		SkyOver.Undress()
	end
	local sun = if over and box then over.Clock else nil
	if sun then clock = sun end
	if sun ~= fixed then fixed, sinceSun = sun, math.huge end
	if over or covered then sinceLook = math.huge end
	covered = over ~= nil

	sinceSun += dt
	if sinceSun >= 0.1 then
		sinceSun = 0
		Lighting.ClockTime = clock
	end
	sinceFlicker += dt
	if lampsOn and sinceFlicker > 0.03 then
		sinceFlicker = 0
		local now = os.clock()
		for light, at in flickering do
			local through = (now - at) / SAG_FOR
			if through < 0 or not LampOn(light) then continue end
			light.Brightness = lamps[light] * (1 - SAG * math.sin(math.min(through, 1) * math.pi) ^ 2)
			if through >= 1 then flickering[light] = now + SAG_EVERY.Min + math.random() * (SAG_EVERY.Max - SAG_EVERY.Min) end
		end
	end
	sinceShade += dt
	if lampsOn and sinceShade >= SHADE_EVERY then
		sinceShade = 0
		Shade()
	end
	sinceLook += dt
	if sinceLook < (if HellPlan and HellFlash() > 0 then 0.05 else 0.25) then return end
	sinceLook = 0
	local light = Apply(clock, over, share)
	local on = light < 0.6
	if on ~= lampsOn then
		lampsOn = on
		local list = {}
		for lamp in lamps do table.insert(list, lamp) end
		SwitchLamps(list)
		SwitchGlows(CollectionService:GetTagged("LitAtNight"))
	end
end)
