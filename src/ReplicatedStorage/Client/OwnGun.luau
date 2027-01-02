



local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Parent = script.Parent
local GunEcho = require(Parent:WaitForChild("GunEcho"))
local MusicSound = require(Parent:WaitForChild("MusicSound"))
local Waveform = require(Parent:WaitForChild("Waveform"))

local OwnGun = {}



export type Gun = {
	Id: number, From: number, To: number, Peak: number, Speed: number,
	Dense: number, Loudness: number, Decibels: number, KickSpeed: number, Big: boolean, Shotgun: boolean, Action: string?,
}


export type Shot = { Pitch: number, Volume: number, Heard: number, High: number, Mid: number, Rapid: boolean, Thin: number }


OwnGun.Kicks = {
	Short = { Id = 87243764628714, From = 0, To = 0.25 },
	Long = { Id = 103790211567096, From = 0, To = 0.5 },
}
local RAPID_KICK = 0.15
local RAPID_FADE = 0.04
local KICKS_WHOLE = 157
local DENSE = 0.6
local DENSE_KICK = 1.5


OwnGun.Actions = {
	Pump = { { Id = 110716393748016, From = 0, To = 0.3, At = 0.6 }, { Id = 120806763706176, From = 0, To = 0.3, At = 0.85 } },
	Bolt = { { Id = 70392613645756, From = 0, To = 0.33, At = 0.48 }, { Id = 70392613645756, From = 0.35, To = 0.55, At = 0.656 } },
}
local CLACK = { Pump = 0.2, Bolt = 0.45 }
local NO_TIME = 0.5


local LEVEL, SHOTGUN_LEVEL = 0.5, 0.8

local THIN = { From = 0.35, Rounds = 10, Least = 6, Kick = -7, High = 5, Level = 0.7, Whole = -1.5 }
local BASS = 6
local MID = NumberRange.new(250, 5000)
local LEAD = 0.02
local VOICES, KICK_VOICES = 5, 4
local KEEP = 3

type Voice = { Player: AudioPlayer, Wire: Wire, Plays: number, Fade: Tween? }
type Deck = { Voices: { Voice }, Next: number, Used: number, Starts: number, Peak: number? }

local distortion: any, equalizer: any, fader: any = nil, nil, nil
local guns: { [number]: Deck } = {}
local kicks: { [string]: Deck } = {}
local actions: { [string]: { Deck } } = {}

local function Load(id: number, count: number, from: number, to: number): Deck
	local deck: Deck = { Voices = {}, Next = 0, Used = os.clock(), Starts = from }
	for i = 1, count do
		local player = GunEcho.Node("AudioPlayer", { Asset = "rbxassetid://" .. id })
		deck.Voices[i] = { Player = player, Wire = GunEcho.Wire(player, distortion), Plays = 0 }
	end
	task.spawn(function()
		local begins, peak = Waveform.Read(deck.Voices[1].Player, from, math.min(from + 0.3, to))
		if begins then deck.Starts, deck.Peak = begins, peak end
	end)
	return deck
end
local function Loaded(deck: Deck): boolean
	for _, voice in deck.Voices do
		if not voice.Player.IsReady then return false end
	end
	return true
end

local function Build()
	local bus = GunEcho.Bus()
	distortion = GunEcho.Node("AudioDistortion", { Level = LEVEL })
	equalizer = GunEcho.Node("AudioEqualizer", { LowGain = BASS, MidGain = 0, HighGain = 0, MidRange = MID })
	fader = GunEcho.Node("AudioFader")
	GunEcho.Wire(distortion, equalizer)
	GunEcho.Wire(equalizer, fader)
	GunEcho.Wire(fader, bus)
	GunEcho.Join({ distortion, equalizer })
	for name, kick in OwnGun.Kicks do kicks[name] = Load(kick.Id, KICK_VOICES, kick.From, kick.To) end
end


function OwnGun.Ids(): { number }
	local ids = {}
	for _, kick in OwnGun.Kicks do table.insert(ids, kick.Id) end
	for _, parts in OwnGun.Actions do for _, part in parts do table.insert(ids, part.Id) end end
	return ids
end


function OwnGun.Ready(gun: Gun)
	if not fader then Build() end
	local action = gun.Action
	if action and not actions[action] then
		actions[action] = {}
		for i, part in OwnGun.Actions[action] do actions[action][i] = Load(part.Id, 1, part.From, part.To) end
	end
	local deck = guns[gun.Id]
	if deck then deck.Used = os.clock() return end
	local count, oldest = 0, nil
	for id, other in guns do
		count += 1
		if not oldest or other.Used < guns[oldest].Used then oldest = id end
	end
	if count >= KEEP and oldest then
		for _, voice in guns[oldest].Voices do voice.Player:Destroy(); voice.Wire:Destroy() end
		guns[oldest] = nil
	end
	guns[gun.Id] = Load(gun.Id, VOICES, gun.From, gun.To)
end



local function Play(deck: Deck, from: number, to: number, speed: number, volume: number, at: number, fade: number?)
	local turn = deck.Next % #deck.Voices + 1
	local voice = deck.Voices[turn]
	local player = voice.Player
	if not player.IsReady then return end
	deck.Next = turn
	voice.Plays += 1
	local mine = voice.Plays
	if voice.Fade then voice.Fade:Cancel(); voice.Fade = nil end
	player:Stop()
	player.PlaybackRegion = NumberRange.new(from, to)
	player.PlaybackSpeed = speed
	player.Volume = volume
	player.TimePosition = from
	player:Play(at)
	local length = (to - from) / speed
	local dying = fade or math.min(0.6, length * 0.35)
	task.delay(at - SoundService:GetMixerTime() + length - dying, function()
		if voice.Plays ~= mine then return end
		local tween = TweenService:Create(player, TweenInfo.new(dying, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 })
		voice.Fade = tween
		tween:Play()
	end)
end

function OwnGun.Level(gun: Gun): number
	return if gun.Shotgun then SHOTGUN_LEVEL else LEVEL
end
function OwnGun.KickLevel(gun: Gun): number
	return (if gun.Dense > DENSE then DENSE_KICK else 1) * 10 ^ (math.min(gun.Decibels - KICKS_WHOLE, 0) / 20)
end


function OwnGun.Out(gun: Gun): number
	return if gun.Shotgun then 0.42 + 1.2 * gun.Dense else 0.36 + 0.9 * gun.Dense
end


function OwnGun.Thin(left: number, size: number): number
	if size < THIN.Least then return 0 end
	return math.clamp(1 - left / math.min(size * THIN.From, THIN.Rounds), 0, 1)
end


function OwnGun.Fire(gun: Gun, shot: Shot): boolean
	local deck = guns[gun.Id]
	if not deck then return false end
	local name = if gun.Big then "Long" else "Short"
	local kick = kicks[name]
	if not (Loaded(deck) and Loaded(kick)) then return false end
	GunEcho.Wake()
	local at = SoundService:GetMixerTime() + LEAD

	Play(deck, deck.Starts, gun.To, gun.Speed * shot.Pitch, shot.Volume / gun.Peak, at)
	deck.Used = os.clock()
	local thin = shot.Thin
	distortion.Level = OwnGun.Level(gun) * (1 - (1 - THIN.Level) * thin)
	equalizer.HighGain, equalizer.MidGain = shot.High + THIN.High * thin, shot.Mid
	fader.Volume = gun.Loudness / OwnGun.Out(gun) * 10 ^ (THIN.Whole * thin / 20) * shot.Heard * (1 - 0.93 * MusicSound.Level())

	local stops = if shot.Rapid then kick.Starts + RAPID_KICK * gun.KickSpeed else OwnGun.Kicks[name].To
	Play(kick, kick.Starts, math.min(stops, OwnGun.Kicks[name].To), gun.KickSpeed, OwnGun.KickLevel(gun) * 10 ^ (THIN.Kick * thin / 20) / (kick.Peak or 1), at,
		if shot.Rapid then RAPID_FADE else nil)
	return true
end


function OwnGun.Work(gun: Gun, gap: number, still: () -> boolean)
	local action = gun.Action
	if not action or gap < NO_TIME then return end
	for i, part in OwnGun.Actions[action] do
		task.delay(gap * part.At, function()
			if not still() then return end
			local deck = actions[action][i]
			Play(deck, deck.Starts, part.To, 1, CLACK[action] / (deck.Peak or 1), SoundService:GetMixerTime() + LEAD)
		end)
	end
end

return OwnGun
