

local Parent = script.Parent
local GunEcho = require(Parent:WaitForChild("GunEcho"))
local Waveform = require(Parent:WaitForChild("Waveform"))

local HitTick = {}

local VOICES = 3
local LENGTH = 0.03
local SHARPEN = { MidRange = NumberRange.new(400, 5000), LowGain = -80, MidGain = 0, HighGain = 6 }

local voices: { AudioPlayer } = {}
local starts = 0
local turn = 0


function HitTick.Ready(sound: Sound)
	local bus = GunEcho.Bus()
	local sharpen = GunEcho.Node("AudioEqualizer", SHARPEN)
	GunEcho.Join({ sharpen })
	GunEcho.Wire(sharpen, bus)
	for i = 1, VOICES do
		voices[i] = GunEcho.Node("AudioPlayer", { Asset = sound.SoundId, Volume = sound.Volume, PlaybackSpeed = sound.PlaybackSpeed })
		GunEcho.Wire(voices[i], sharpen)
	end
	starts = Waveform.Read(voices[1], 0, 0.4) or 0
	for _, voice in voices do voice.PlaybackRegion = NumberRange.new(starts, starts + LENGTH) end
end


function HitTick.Play(): boolean
	turn = turn % VOICES + 1
	local voice = voices[turn]
	if not (voice and voice.IsReady) then return false end
	GunEcho.Wake()
	voice:Stop()
	voice.TimePosition = starts
	voice:Play()
	return true
end

return HitTick
