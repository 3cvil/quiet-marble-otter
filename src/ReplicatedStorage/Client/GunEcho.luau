


local SoundService = game:GetService("SoundService")
local MusicSound = require(script.Parent:WaitForChild("MusicSound"))

local GunEcho = {}




local PLACES = {
	City = {
		Cut = 1500,
		Returns = { { 0.13, -5 }, { 0.37, -11 } },
		Reverb = { DecayTime = 3.4, DecayRatio = 0.3, Diffusion = 1, Density = 1, EarlyDelayTime = 0.03, LateDelayTime = 0.04, HighCutFrequency = 1600, DryLevel = -80, WetLevel = 0 },
	},
	Room = {
		Cut = 3200,
		Returns = {},
		Reverb = { DecayTime = 0.7, DecayRatio = 0.5, Diffusion = 1, Density = 1, EarlyDelayTime = 0.008, LateDelayTime = 0.012, HighCutFrequency = 3500, DryLevel = -80, WetLevel = 0 },
	},
}
local SEND = { City = 0.24, Room = 0.12 }
local FAR = 0.3
local EACH = 5
local KEEP = 6
local QUIET_AFTER = 9

local folder: Folder? = nil
local limiter: any = nil
local joined: { any } = {}
local rooms: { [string]: { Input: Instance, Effects: { any } } } = {}
local decks: { [number]: any } = {}
local lastShot = 0
local asleep = true

local function Node(class: string, props: { [string]: any }?): any
	local node = Instance.new(class)
	for k, v in props or {} do (node :: any)[k] = v end
	node.Parent = folder
	return node
end
local function Wire(from: Instance, to: Instance): Wire
	return Node("Wire", { SourceInstance = from, TargetInstance = to })
end

local function Build()
	local made = Instance.new("Folder")
	made.Name = "GunEcho"
	folder = made
	limiter = Node("AudioLimiter")
	Wire(limiter, Node("AudioDeviceOutput"))
	for name, place in PLACES do
		local reverb = Node("AudioReverb", place.Reverb)
		Wire(reverb, limiter)
		local input = Node("AudioFilter", { FilterType = Enum.AudioFilterType.Lowpass24dB, Frequency = place.Cut, Q = 0.7 })
		local effects = { reverb, input }
		Wire(input, reverb)
		for _, back in place.Returns do
			local late = Node("AudioEcho", { DelayTime = back[1], Feedback = 0, DryLevel = -80, WetLevel = back[2] })
			Wire(input, late)
			Wire(late, reverb)
			table.insert(effects, late)
		end
		rooms[name] = { Input = input, Effects = effects }
		for _, effect in effects do effect.Bypass = true end
	end
	made.Parent = SoundService
end

local function Sleep(sleep: boolean)
	if asleep == sleep then return end
	asleep = sleep

	for _, room in rooms do
		for _, effect in room.Effects do effect.Bypass = sleep end
	end
	for _, effect in joined do effect.Bypass = sleep end
end

local function DeckFor(id: number)
	local deck = decks[id]
	if deck then return deck end
	local count, oldest = 0, nil
	for other, d in decks do
		count += 1
		if not oldest or d.Used < decks[oldest].Used then oldest = other end
	end
	if count >= KEEP and oldest then
		for _, slot in decks[oldest] :: any do
			if type(slot) == "table" then slot.Player:Destroy(); slot.Wire:Destroy() end
		end
		decks[oldest] = nil
	end
	deck = { Next = 0, Used = 0 }
	for i = 1, EACH do
		local player = Node("AudioPlayer", { Asset = "rbxassetid://" .. id })
		deck[i] = { Player = player, Wire = Wire(player, rooms.City.Input) }
	end
	decks[id] = deck
	return deck
end



GunEcho.Node, GunEcho.Wire = Node, Wire
function GunEcho.Bus(): AudioLimiter
	if not folder then Build() end
	return limiter
end
function GunEcho.Join(effects: { any })
	for _, effect in effects do
		effect.Bypass = asleep
		table.insert(joined, effect)
	end
end

function GunEcho.Wake()
	if not folder then Build() end
	lastShot = os.clock()
	if not asleep then return end
	Sleep(false)
	task.spawn(function()
		while os.clock() - lastShot < QUIET_AFTER do task.wait(1) end
		Sleep(true)
	end)
end

function GunEcho.Ready(id: number)
	if not folder then Build() end
	DeckFor(id).Used = os.clock()
end


function GunEcho.Shot(id: number, from: number, to: number, speed: number, volume: number, far: number, inside: boolean)
	GunEcho.Wake()
	local clock = os.clock()
	local room = if inside then "Room" else "City"
	local deck = DeckFor(id)
	deck.Used = clock
	deck.Next = deck.Next % EACH + 1
	local slot = deck[deck.Next]
	local player = slot.Player :: AudioPlayer
	slot.Wire.TargetInstance = rooms[room].Input
	player.PlaybackRegion = NumberRange.new(from, to)
	player.PlaybackSpeed = speed
	player.Volume = math.min(volume * (SEND[room] + FAR * far) * (1 - 0.93 * MusicSound.Level()), 3)
	player.TimePosition = from
	player:Play()
end

return GunEcho
