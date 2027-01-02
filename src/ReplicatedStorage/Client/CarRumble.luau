

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local CarRumble = {}


local SHAPES = {
	Tick = { { 0, 0.25 }, { 35, 0 } },
	Bump1 = { { 0, 0.3 }, { 60, 0 } },
	Bump2 = { { 0, 0.6 }, { 90, 0 } },

	Slide1 = { { 0, 0.1 }, { 190, 0.1 } },
	Slide2 = { { 0, 0.2 }, { 190, 0.2 } },
	Slide3 = { { 0, 0.34 }, { 190, 0.34 } },
	Crash1 = { { 0, 0.6 }, { 80, 0.3 }, { 180, 0 } },
	Crash2 = { { 0, 0.9 }, { 120, 0.5 }, { 280, 0 } },
	Crash3 = { { 0, 1 }, { 160, 0.8 }, { 450, 0 } },
}
local made: { [string]: HapticEffect } = {}
local holder: Folder? = nil
local busyUntil, bumpAt = 0, 0
local last: HapticEffect? = nil

local function Allowed(): boolean
	local input = UserInputService.PreferredInput
	if input ~= Enum.PreferredInput.Gamepad and input ~= Enum.PreferredInput.Touch then return false end
	return PlayerSettings.Get("Vibration") > 0
end

local function Buzz(name: string)
	local effect = made[name]
	if not effect then
		if not holder then
			holder = Instance.new("Folder")
			holder.Name, holder.Parent = "CarRumble", workspace
		end
		effect = Instance.new("HapticEffect")
		effect.Name, effect.Type = name, Enum.HapticEffectType.Custom
		local keys = {}
		for i, key in SHAPES[name] do keys[i] = FloatCurveKey.new(key[1], key[2], Enum.KeyInterpolationMode.Linear) end
		effect:SetWaveformKeys(keys)
		effect.Parent = holder
		made[name] = effect
	end
	if last and last ~= effect then last:Stop() end
	last = effect
	effect:Play()
end


function CarRumble.Tick()
	if os.clock() > busyUntil and Allowed() then Buzz("Tick") end
end


function CarRumble.Bump(strength: number)
	local now = os.clock()
	if now < busyUntil or now - bumpAt < 0.15 or not (strength > 0.2) or not Allowed() then return end
	bumpAt = now
	Buzz(if strength > 0.6 then "Bump2" else "Bump1")
end


function CarRumble.Slide(strength: number)
	local now = os.clock()
	if now < busyUntil or not (strength > 0.15) or not Allowed() then return end
	busyUntil = now + 0.11
	Buzz(if strength > 0.75 then "Slide3" elseif strength > 0.45 then "Slide2" else "Slide1")
end


function CarRumble.Crash(strength: number)
	if not (strength > 0) or not Allowed() then return end
	Buzz(if strength > 0.7 then "Crash3" elseif strength > 0.35 then "Crash2" else "Crash1")
	busyUntil = os.clock() + 0.2 + math.min(strength, 1) * 0.25
end

return CarRumble
