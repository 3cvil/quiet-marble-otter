--!strict




local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")


export type Look = { Brightness: number?, Contrast: number?, Saturation: number?, Tint: Color3?, Blur: number? }
type Layer = { Look: Look, Now: number, Goal: number, Time: number,
	Out: number?,
	Fade: { From: number, At: number, For: number }? }

local MOST_CONTRAST = 0.2

local effect = Instance.new("ColorCorrectionEffect")
effect.Name, effect.Parent = "ScreenGrade", Lighting
local blurEffect = Instance.new("BlurEffect")
blurEffect.Name, blurEffect.Size, blurEffect.Enabled, blurEffect.Parent = "ScreenBlur", 0, false, Lighting

local ScreenGrade = {}

local layers: { [any]: Layer } = {}
local only: any = nil
local stepping: RBXScriptConnection? = nil

local function Mix()
	local brightness, contrast, saturation, blur = 0, 1, 1, 0
	local r, g, b = 1, 1, 1
	for name, layer in layers do
		if only ~= nil and name ~= only then continue end
		local look, now = layer.Look, layer.Now
		brightness += (look.Brightness or 0) * now
		contrast *= 1 + (look.Contrast or 0) * now
		saturation *= 1 + (look.Saturation or 0) * now
		blur = math.max(blur, (look.Blur or 0) * now)
		local tint = look.Tint
		if tint then
			r, g, b = r * (1 + (tint.R - 1) * now), g * (1 + (tint.G - 1) * now), b * (1 + (tint.B - 1) * now)
		end
	end
	effect.Brightness, effect.Contrast, effect.Saturation = brightness, math.min(contrast - 1, MOST_CONTRAST), saturation - 1
	effect.TintColor = Color3.new(r, g, b)
	blurEffect.Size, blurEffect.Enabled = blur, blur > 0.5
end

local function Step(dt: number)
	local moving = false
	for name, layer in layers do
		local fade = layer.Fade
		if fade then
			local t = math.min((os.clock() - fade.At) / fade.For, 1)
			layer.Now = fade.From * (1 - t * t)
		elseif layer.Out or layer.Now ~= layer.Goal then
			layer.Now += (layer.Goal - layer.Now) * (1 - math.exp(-3 * dt / layer.Time))
			if math.abs(layer.Goal - layer.Now) <= (if layer.Out then 0.05 * layer.Goal else 0.01) then
				layer.Now = layer.Goal
				if layer.Out then layer.Goal, layer.Time, layer.Out = 0, layer.Out, nil end
			end
		end
		if layer.Now ~= layer.Goal then moving = true elseif layer.Now == 0 then layers[name] = nil end
	end
	Mix()
	if not moving and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

local function Move()
	if not stepping then stepping = RunService.RenderStepped:Connect(Step) end
end


function ScreenGrade.Set(name: any, look: Look, amount: number, seconds: number?)
	local layer = layers[name]
	if layer then
		if layer.Look == look and layer.Goal == amount and not layer.Out and not layer.Fade then return end
	elseif amount == 0 then
		return
	end
	if seconds then
		layers[name] = { Look = look, Now = if layer then layer.Now else 0, Goal = amount, Time = seconds }
		return Move()
	end
	layers[name] = if amount > 0 then { Look = look, Now = amount, Goal = amount, Time = 0 } else nil
	Mix()
end



function ScreenGrade.Pulse(name: any, look: Look, amount: number, rise: number, fall: number)
	local now = if layers[name] then layers[name].Now else 0
	layers[name] = { Look = look, Now = now, Goal = math.max(amount, now), Time = rise, Out = fall }
	Move()
end


function ScreenGrade.FadeOut(name: any, seconds: number)
	local layer = layers[name]
	if not layer then return end
	layer.Goal, layer.Out, layer.Fade = 0, nil, { From = layer.Now, At = os.clock(), For = seconds }
	Move()
end


function ScreenGrade.Only(name: any)
	only = name
	Mix()
end

return ScreenGrade
