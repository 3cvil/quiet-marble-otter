


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local MAX_STAMINA = require(ReplicatedStorage:WaitForChild("MeleeConfig")).MAX_STAMINA

local player = Players.LocalPlayer

local LOW_HEALTH = 0.35
local HURT = { Volume = 0.5, Speed = 1.19 }
local DOWN = { Volume = 1, Speed = 1 }
local BREATH = 0.3
local BREATH_PITCH = 1.22
local TIRED, RESTED = 0.08, 0.3

local function Loop(name: string, id: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. id
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end
local heart, breath = Loop("Heartbeat", 176554627), Loop("Breathing", 88247479280853)
breath.PlaybackSpeed = BREATH_PITCH

local going: { [Sound]: number } = {}
local function Fade(sound: Sound, volume: number, seconds: number)
	if (going[sound] or 0) == volume then return end
	going[sound] = volume
	if volume > 0 and not sound.IsPlaying then sound:Play() end
	local tween = TweenService:Create(sound, TweenInfo.new(seconds), { Volume = volume })
	tween.Completed:Once(function(state)
		if volume == 0 and state == Enum.PlaybackState.Completed then sound:Stop() end
	end)
	tween:Play()
end

local function Watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local stamina = character:WaitForChild("StaminaValue", 30) :: NumberValue?
	if not stamina then return end

	local function Heart()
		if player.Character ~= character then return end
		local dead, down = humanoid.Health <= 0, character:GetAttribute("Downed") == true
		if dead or not (down or humanoid.Health / humanoid.MaxHealth < LOW_HEALTH) then
			Fade(heart, 0, if dead then 0.2 else 1)
			return
		end
		local beat = if down then DOWN else HURT
		heart.PlaybackSpeed = beat.Speed
		Fade(heart, beat.Volume, 0.3)
	end
	local function Breathe()
		if player.Character ~= character then return end
		if humanoid.Health <= 0 or character:GetAttribute("Downed") then
			Fade(breath, 0, 0.2)
		elseif stamina.Value <= MAX_STAMINA * TIRED then
			Fade(breath, BREATH, 0.4)
		elseif stamina.Value >= MAX_STAMINA * RESTED then
			Fade(breath, 0, 1.5)
		end
	end
	humanoid.HealthChanged:Connect(function()
		Heart()
		if humanoid.Health <= 0 then Breathe() end
	end)
	character:GetAttributeChangedSignal("Downed"):Connect(function()
		Heart()
		Breathe()
	end)
	stamina.Changed:Connect(Breathe)
	Heart()
	Breathe()
end
player.CharacterAdded:Connect(Watch)
if player.Character then Watch(player.Character) end
