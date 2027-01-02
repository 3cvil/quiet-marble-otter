



local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local MusicPlayer = {}
MusicPlayer.__index = MusicPlayer



local EFFECTS: { [string]: { [string]: { [string]: any } } } = {
	Muffled = { AudioEqualizer = { LowGain = 3, MidGain = -14, HighGain = -45 } },
	["Old radio"] = { AudioEqualizer = { LowGain = -32, MidGain = 4, HighGain = -12 }, AudioDistortion = { Level = 0.35 } },
	Wobble = { AudioTremolo = { Depth = 0.75, Duty = 0.5, Frequency = 4 } },
}
local CIRCLE_EVERY = 9

local function Wire(from: Instance, to: Instance, out: string?, into: string?)
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = from, to
	if out then wire.SourceName = out end
	if into then wire.TargetName = into end
	wire.Parent = to
end

function MusicPlayer.New(): any
	local folder = Instance.new("Folder")
	folder.Name = "MyMusic"
	local last: Instance? = nil
	local function Add(class: string, name: string, props: { [string]: any }?): any
		local node = Instance.new(class)
		node.Name = name
		for k, v in props or {} do (node :: any)[k] = v end
		node.Parent = folder
		if last then Wire(last, node) end
		last = node
		return node
	end
	local self = setmetatable({ Folder = folder, Bands = {}, Effect = "", Turn = 0 }, MusicPlayer)
	self.Sound = Add("AudioPlayer", "Player")
	local count = #PlayerSettings.MusicBands
	for i, hertz in PlayerSettings.MusicBands do
		self.Bands[i] = Add("AudioFilter", "Band" .. i, { Frequency = hertz, Q = 0.9, Bypass = true,
			FilterType = if i == 1 then Enum.AudioFilterType.LowShelf elseif i == count then Enum.AudioFilterType.HighShelf else Enum.AudioFilterType.Peak })
	end
	self.Speaker = Add("AudioEqualizer", "Speaker", { LowGain = -30, MidGain = 0, HighGain = -8, Bypass = true })
	self.EffectIn = last
	self.EffectOut = Add("AudioPitchShifter", "Pitch", { Bypass = true })
	self.Echo = Add("AudioEcho", "Echo", { DelayTime = 0.32, Bypass = true })
	self.Reverb = Add("AudioReverb", "Reverb", { Bypass = true })
	self.Behind = Add("AudioFilter", "Behind", { FilterType = Enum.AudioFilterType.HighShelf, Frequency = 3000, Bypass = true })
	local split = Add("AudioChannelSplitter", "Split", { Layout = Enum.AudioChannelLayout.Stereo })
	local mix = Instance.new("AudioChannelMixer")
	mix.Name, mix.Layout, mix.Parent = "Mix", Enum.AudioChannelLayout.Stereo, folder
	self.Sides = {}
	for _, side in { "Left", "Right" } do
		local fader = Instance.new("AudioFader")
		fader.Name, fader.Parent = side, folder
		Wire(split, fader, side)
		Wire(fader, mix, nil, side)
		table.insert(self.Sides, fader)
	end
	last = mix
	self.Level = Add("AudioFader", "Level", { Volume = 0 })
	Add("AudioLimiter", "Limit")
	Add("AudioDeviceOutput", "Output")
	folder.Parent = SoundService
	self.Changed = PlayerSettings.Changed:Connect(function() self:Dress() end)
	self:Dress()
	return self
end


function MusicPlayer:Dress()
	for i, band in self.Bands do
		local gain = PlayerSettings.Get("MusicEq" .. i)
		band.Gain, band.Bypass = gain, gain == 0
	end
	local pitch, echo, reverb = PlayerSettings.Get("MusicPitch"), PlayerSettings.Get("MusicEcho"), PlayerSettings.Get("MusicReverb")
	self.EffectOut.Pitch, self.EffectOut.Bypass = 2 ^ (pitch / 12), pitch == 0
	self.Echo.Feedback, self.Echo.WetLevel, self.Echo.Bypass = 0.15 + 0.35 * echo, -24 + 18 * echo, echo == 0
	self.Reverb.DecayTime, self.Reverb.DryLevel, self.Reverb.WetLevel, self.Reverb.Bypass = 1 + 2.5 * reverb, -3 * reverb, -24 + 22 * reverb, reverb == 0

	local name = PlayerSettings.MusicEffects[PlayerSettings.Get("MusicEffect") + 1]
	if not EFFECTS[name] then name = "Normal" end
	if self.Effect == name then return end
	self.Effect = name
	for _, old in self.Folder:GetChildren() do
		if old:GetAttribute("Effect") then old:Destroy() end
	end
	for _, wire in self.EffectOut:GetChildren() do wire:Destroy() end
	local from = self.EffectIn
	for class, props in EFFECTS[name] or {} do
		local node = Instance.new(class)
		for k, v in props do (node :: any)[k] = v end
		node:SetAttribute("Effect", true)
		node.Parent = self.Folder
		Wire(from, node)
		from = node
	end
	Wire(from, self.EffectOut)
end


function MusicPlayer:Step(dt: number)
	local round = PlayerSettings.Get("MusicRound")
	local at = PlayerSettings.Get("MusicBalance")
	if round > 0 then
		self.Turn = (self.Turn + dt / CIRCLE_EVERY) % 1
		local angle = self.Turn * 2 * math.pi
		at = math.clamp(at + math.sin(angle) * round * 0.9, -1, 1)
		self.Behind.Gain = -8 * round * math.max(-math.cos(angle), 0)
	end
	self.Behind.Bypass = round == 0
	self.Sides[1].Volume = math.min(1, 1 - at)
	self.Sides[2].Volume = math.min(1, 1 + at)
end

function MusicPlayer:Destroy()
	self.Changed:Disconnect()
	self.Folder:Destroy()
end

return MusicPlayer
