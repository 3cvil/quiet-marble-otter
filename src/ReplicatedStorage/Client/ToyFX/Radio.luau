--!strict





local SoundService = game:GetService("SoundService")

local Base = require(script.Parent:WaitForChild("Base"))
local StrikeSums = require(script.Parent.Parent:WaitForChild("StrikeSums"))

local Radio = {}
local VOICES: { [string]: { Id: number, Speed: number, Pitch: number } } = {
	Lead = { Id = 3, Speed = 1.16, Pitch = 0 }, Two = { Id = 7, Speed = 1.2, Pitch = 1 }, Three = { Id = 5, Speed = 1.2, Pitch = 2 },
	Base = { Id = 2, Speed = 1.12, Pitch = 0 }, Bomber = { Id = 5, Speed = 1.02, Pitch = -2 },
}
Radio.Lines = {
	Here = { "Lantern, Kite flight, on station.", "Lantern, Kite One. We're here, and we're bored.", "Kite flight checking in. Nice town you've got." },
	Cleared = { "Kite One, Lantern. You're cleared in.", "Kite One, cleared hot. Mind the pigeons.", "Kite One, Lantern. It's all yours." },
	Break = { "Kite flight, break right. Go.", "Breaking right. Stay close.", "Right turn. Follow me round." },
	Wait = { "Kite flight, keep your spacing.", "Looking good from here, Kite.", "Lantern has you on the turn." },
	In = { "Tipping in.", "In from the south, or near enough.", "Nose down. Here we go.", "Rolling in." },
	Away = { "Away, away.", "That's mine gone.", "All gone. Pulling up.", "Off the rails." },
	Hits = { "Good hits, good hits.", "That's on the line.", "Right down the middle." },
	Done = { "Kite flight, that's the lot. Lovely work.", "Lantern sees smoke. Lots of smoke.", "That street's had a day." },
	Empty = { "Kite flight is empty.", "Nothing left up here, Lantern.", "Kite One, we're out. One more pass for the crowd." },
	Pass = { "Coming through. Hold on to your hats.", "Fast one. Cover your ears.", "Watch this." },
	Home = { "Kite flight, heading home.", "Kite's going home. Put the kettle on.", "Lantern, Kite One. Same time tomorrow?" },
	Order = { "Old Moose, Lantern. You have a go.", "Old Moose, Lantern. The answer is yes.", "Old Moose, this is Lantern. It's that button." },
	Copy = { "Lantern, Old Moose. Say that again?", "Old Moose copies. Are you sure about this?", "Copy that, Lantern. Oh boy." },
	OnTheWay = { "Old Moose is inbound.", "Turning in. Straight down the arrow.", "On our way. Slow and steady." },
	Quiet = { "All other traffic, get off this channel.", "Everybody else, stay clear of the city.", "Nobody else up there, Old Moose." },
	Bay = { "Doors are open.", "Bay doors open. It's cold back here.", "Opening up." },
	LastChance = { "Last chance to call it off.", "Going once. Going twice.", "Speak now, or don't." },
	Gone = { "It's gone. It's gone.", "Package away.", "That's it out of the door." },
	Turning = { "Turning for home. Quickly.", "Full power. Don't look back.", "Old Moose is leaving. Now." },
	Anyone = { "Is anybody still there?", "Hello? Anybody? Lantern here.", "Lantern to anyone. Come in." },
	Seen = { "I can see it from here.", "Lantern, it goes all the way up.", "We felt that one." },
	NukeHome = { "Old Moose, going home. Long way round.", "That'll do. Old Moose out.", "Old Moose out. Sorry about your windows." },
	CalledOff = { "Old Moose, turn round. It's off.", "Old Moose, forget it. Come home.", "Changed our minds, Old Moose." },
} :: { [string]: { string } }

local CLICK, STATIC = 9118027586, 9114246318
local EARLY = 2.5
local A_MINUTE = 5
local SAID = 2.6



type Line = { Speech: any, Ready: boolean }
local asked: { number } = {}
local chain: { Input: any, All: { Instance } }? = nil

local function Wire(from: Instance, to: Instance): Instance
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance, wire.Parent = from, to, to
	return wire
end

local function Chain(): any
	local have = chain
	if have and have.Input.Parent then return have.Input end
	local thin, rough, fader, out = Instance.new("AudioEqualizer"), Instance.new("AudioDistortion"), Instance.new("AudioFader"), Instance.new("AudioDeviceOutput")
	thin.LowGain, thin.MidGain, thin.HighGain, thin.MidRange = -30, 4, -22, NumberRange.new(420, 3000)
	rough.Level = 0.45
	fader.Volume = 0.8
	local place = Instance.new("Folder")
	place.Name, place.Parent = "StrikeRadio", SoundService
	for _, one in { thin, rough, fader, out } do (one :: Instance).Parent = place end
	Wire(thin, rough)
	Wire(rough, fader)
	Wire(fader, out)
	chain = { Input = thin, All = { place } }
	return thin
end


local function Ask(who: string, text: string): Line
	local line: Line = { Speech = nil, Ready = false }
	local now = os.clock()
	while asked[1] and now - asked[1] > 60 do table.remove(asked, 1) end
	if #asked >= A_MINUTE then return line end
	table.insert(asked, now)
	task.spawn(function()
		local ok = pcall(function()
			local voice = VOICES[who]
			local speech = Instance.new("AudioTextToSpeech")
			line.Speech = speech
			speech.VoiceId, speech.Speed, speech.Pitch, speech.Text = tostring(voice.Id), voice.Speed, voice.Pitch, text
			local input = Chain()
			speech.Parent = input.Parent
			Wire(speech, input)
			line.Ready = speech:LoadAsync() == Enum.AssetFetchStatus.Success
		end)
		if not ok then line.Ready = false end
	end)
	return line
end
local function Drop(line: Line?)
	if line and line.Speech then pcall(function() line.Speech:Destroy() end) end
end



local talking = 0


function Radio.Pick(say: string, began: number, i: number): string
	local lines = Radio.Lines[say]
	return lines[(math.floor(began * 10) + i * 7) % #lines + 1]
end


local function Say(text: string, line: Line?)
	Base.Say(CLICK, nil, { Loud = 0.35, Speed = 1.5, Lasts = 0.25 })
	local lasts = math.max(SAID, 1 + #text * 0.055)
	Base.Say(STATIC, nil, { Loud = 0.07, Speed = 1.2, Loop = false, Lasts = lasts - 0.5 })
	if line and line.Ready then
		Base.After(0.18, function() pcall(function() line.Speech:Play() end) end)
	else

		for n = 1, math.clamp(#text // 14, 1, 4) do
			Base.After(0.15 + n * 0.32 + (n * 37 % 10) * 0.02, function() Base.Say(CLICK, nil, { Loud = 0.12, Speed = 2 + (n * 53 % 10) * 0.08, Lasts = 0.12 }) end)
		end
	end
	Base.After(lasts, function() Base.Say(CLICK, nil, { Loud = 0.25, Speed = 1.15, Lasts = 0.3 }) end)
	Base.After(lasts + 3, function() Drop(line) end)
end


function Radio.Talk(cues: { StrikeSums.Cue }, began: number)
	talking += 1
	local mine = talking
	local at = 1
	local lines: { [number]: Line } = {}
	Base.Every(function()
		if mine ~= talking then
			for _, line in lines do Drop(line) end
			return true
		end
		local t = Base.Now() - began

		while cues[at] and cues[at].At < t - 1 do at += 1 end
		for i = at, math.min(at + 1, #cues) do
			local cue = cues[i]
			if cue.Must and not lines[i] and t >= cue.At - EARLY then lines[i] = Ask(cue.Who, Radio.Pick(cue.Say, began, i)) end
		end
		local cue = cues[at]
		if not cue then return true end
		if t >= cue.At then
			Say(Radio.Pick(cue.Say, began, at), lines[at])
			lines[at] = nil
			at += 1
		end
		return false
	end)
end

function Radio.Stop(say: string?)
	talking += 1
	if say then Say(Radio.Pick(say, Base.Now(), 1), nil) end
end

return Radio
