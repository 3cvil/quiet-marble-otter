







local Players = game:GetService("Players")

local GunTiming = require(game.ReplicatedStorage.GunTiming)
local ReloadClips = require(game.ReplicatedStorage.ReloadClips)

local LocalPlayer = Players.LocalPlayer

local DEFAULT_SPLIT = 0.45

local OUT_AT = 0.15
local SEAT_AT = 0.82
local RUSTLE_AT = { 0.4, 0.65 }
local END_PAD = 0.05
local RACK_CLIP = 0.45
local FALLBACK_LENGTH = 1.24
local VARY = 0.07
local VARY_PIECE = 0.02
local MAX_HURRY = 1.3
local RUSTLE = "rbxassetid://76809333017046"
local RUSTLE_LENGTH = 0.4
local RUSTLE_VOLUME = 1 / 3
local random = Random.new()



local BOLT_PIECES = {
	["Remington 700"] = {},
	["BFG-50"] = { 3, 4 },
	["M249"] = { 1, 5 },
	["MG42"] = { 1, 5 },
	["S&W 500"] = {},
}


local function Racks(tool: Tool): boolean
	return not GunTiming.NoChamber(tool) and not tool:HasTag("MountedGun")
end

local function IsBolt(tool: Tool, index: number, count: number): boolean
	if not Racks(tool) then return false end
	local marked = BOLT_PIECES[string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")]
	if marked then return table.find(marked, index) ~= nil end
	return count > 2 and index == count
end

local function Vary(amount: number): number
	return 1 + random:NextNumber(-amount, amount)
end



local function Place(sound: Sound, tool: Instance?)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 12, 60
	sound.Parent = tool and tool:FindFirstChild("Handle")
end

local function PlayPart(sound: Sound, from: number, to: number, speed: number?)
	local part = sound:Clone()
	part.Looped = false
	part.PlaybackSpeed *= speed or 1
	Place(part, sound:FindFirstAncestorOfClass("Tool"))
	part.TimePosition = from
	part:Play()
	task.delay((to - from) / math.max(part.PlaybackSpeed, 0.01) + 0.05, function()
		part:Destroy()
	end)
end

local function Held(tool: Tool): boolean
	return tool:GetAttribute("Gunner") ~= nil or (tool.Parent ~= nil and tool.Parent:FindFirstChildOfClass("Humanoid") ~= nil)
end




type Piece = { Sound: Sound, From: number, To: number, Rate: number, Plays: number }
local pieces: { [Tool]: { Piece } } = {}
local rustles: { [Tool]: Piece } = {}
local slides: { [Tool]: { Piece } } = {}

local function KeepSlide(source: Sound, tool: Tool): Piece
	local sound = source:Clone()
	sound.Looped = false
	Place(sound, tool)
	return { Sound = sound, From = 0, To = 0.4, Rate = source.PlaybackSpeed, Plays = 0 }
end

local function DropPieces(tool: Tool)
	for _, list in { pieces[tool] or {}, slides[tool] or {}, { rustles[tool] } } do
		for _, piece in list do piece.Sound:Destroy() end
	end
	pieces[tool], rustles[tool], slides[tool] = nil, nil, nil
end

local function MakePieces(tool: Tool)
	if not tool:FindFirstChild("Handle") then return end

	local kept = rustles[tool] or (slides[tool] and slides[tool][1])
	if kept and not kept.Sound:IsDescendantOf(tool) then DropPieces(tool) end
	local set = ReloadClips.For(tool)
	local sounds = tool:FindFirstChild("Sounds")
	local back, release = sounds and sounds:FindFirstChild("SlidePulledBack"), sounds and sounds:FindFirstChild("SlideReleased")
	if not slides[tool] and back and release then slides[tool] = { KeepSlide(back, tool), KeepSlide(release, tool) } end
	local own = sounds and sounds:FindFirstChild("Reload")
	if rustles[tool] or not (own and own:IsA("Sound")) then return end
	local function Make(name: string, id: string, from: number, to: number): Piece
		local sound = own:Clone()
		sound.Name = name
		sound.Looped = false
		sound.SoundId = id
		Place(sound, tool)
		return { Sound = sound, From = from, To = to, Rate = own.PlaybackSpeed, Plays = 0 }
	end
	rustles[tool] = Make("ReloadRustle", RUSTLE, 0, RUSTLE_LENGTH)
	rustles[tool].Sound.Volume *= RUSTLE_VOLUME
	if not set then return end
	local list = {}
	for index, cut in ipairs(set) do
		if IsBolt(tool, index, #set) then continue end
		table.insert(list, Make("ReloadPiece" .. index, "rbxassetid://" .. cut[1], cut[2], cut[3]))
	end
	pieces[tool] = list
end

local function PlayPiece(piece: Piece, speed: number)
	local sound = piece.Sound
	piece.Plays += 1
	local play = piece.Plays
	sound.PlaybackSpeed = piece.Rate * speed
	sound.TimePosition = piece.From
	sound:Play()
	task.delay((piece.To - piece.From) / math.max(sound.PlaybackSpeed, 0.01) + 0.05, function()
		if piece.Plays == play then sound:Stop() end
	end)
end



local function PlaySet(list: { Piece }, closes: boolean, base: number, duration: number, elapsed: number, going: () -> boolean)
	local speed = base * Vary(VARY)
	local count = #list
	local seconds, total = {}, 0
	for index, piece in list do
		seconds[index] = (piece.To - piece.From) / math.max(piece.Rate * speed, 0.01)
		total += seconds[index]
	end
	local hurry = math.clamp(total / (duration - END_PAD), 1, MAX_HURRY)
	speed *= hurry
	for index in seconds do seconds[index] /= hurry end

	local starts = {}
	local seat = if closes then count - 1 else count
	starts[count] = duration - END_PAD - seconds[count]
	starts[seat] = SEAT_AT * duration - seconds[seat] / 2
	if count > 1 then starts[1] = OUT_AT * duration end
	local gap = (starts[seat] - starts[1]) / math.max(seat - 1, 1)
	for index = 2, seat - 1 do starts[index] = starts[1] + gap * (index - 1 + random:NextNumber(-0.2, 0.2)) end

	for index = count - 1, 1, -1 do starts[index] = math.min(starts[index], starts[index + 1] - seconds[index]) end

	local free = 0
	for index, piece in list do
		local start = math.max(starts[index], free)
		free = start + seconds[index]
		if start - elapsed > -0.1 then
			task.delay(math.max(start - elapsed, 0), function()
				if going() then PlayPiece(piece, speed * Vary(VARY_PIECE)) end
			end)
		end
	end
end

local function PlayRustles(tool: Tool, duration: number, elapsed: number, going: () -> boolean)
	local rustle = rustles[tool]
	if not rustle or duration < 1 then return end
	for _, share in RUSTLE_AT do
		local wait = share * duration - elapsed
		if wait < 0 then continue end
		task.delay(wait, function()
			if going() then PlayPiece(rustle, Vary(VARY)) end
		end)
	end
end

local function StartReload(tool: Tool, finish: number, attribute: string)

	local function Going(): boolean
		return Held(tool) and tool:GetAttribute(attribute) == finish
	end
	local sounds = tool:FindFirstChild("Sounds")
	local sound = sounds and sounds:FindFirstChild("Reload")
	if not (sound and sound:IsA("Sound")) then return end
	local duration: number = tool:GetAttribute("ReloadSeconds") or GunTiming.RELOAD
	local elapsed = math.max(duration - (finish - workspace:GetServerTimeNow()), 0)
	if elapsed > duration * 0.5 then return end
	local set = ReloadClips.For(tool)
	MakePieces(tool)
	PlayRustles(tool, duration, elapsed, Going)
	local list = pieces[tool]
	if set and list and set.At then
		for index, piece in list do
			local start = set.At[index] * duration - elapsed
			if start < -0.1 then continue end
			task.delay(math.max(start, 0), function()
				if Going() then PlayPiece(piece, Vary(VARY)) end
			end)
		end
		return
	end
	if set and list then
		PlaySet(list, #list > 2 and #list == #set, set.Speed or 1, duration, elapsed, Going)
		return
	end
	local speed = Vary(VARY)
	local function PlayAt(start: number, part: Sound, from: number, to: number)
		task.delay(math.max(start - elapsed, 0), function()
			if Going() then PlayPart(part, from, to, speed) end
		end)
	end
	local length = if sound.TimeLength > 0 then sound.TimeLength else FALLBACK_LENGTH
	local split: number = tool:GetAttribute("ReloadSoundSplit") or DEFAULT_SPLIT
	local cut = length * split
	if tool:GetAttribute("Category") == "Shotgun" or tool:GetAttribute("TubeFed") == true then


		local insert = sounds:FindFirstChild("ShellInsert")
		local part, from, to = sound, cut, math.min(cut + 0.28, length)
		if insert and insert:IsA("Sound") then
			part, from, to = insert, 0, if insert.TimeLength > 0 then insert.TimeLength else 0.3
		end
		PlayAt(SEAT_AT * duration - (to - from) / math.max(part.PlaybackSpeed * speed, 0.01) / 2, part, from, to)
		return
	end
	local rate = math.max(sound.PlaybackSpeed * speed, 0.01)
	local out = cut / rate

	local to, second = length, duration - END_PAD - (length - cut) / rate
	if Racks(tool) then
		to = math.max(length - RACK_CLIP, math.min(cut + 0.2, length))
		second = SEAT_AT * duration - (to - cut) / rate / 2
	end
	second = math.max(second, out)
	local first = math.min(OUT_AT * duration, second - out)
	local skipped = math.max(elapsed - first, 0) * rate
	if skipped < cut then PlayAt(first, sound, skipped, cut) end
	PlayAt(second, sound, cut, to)
end



local function StartRack(tool: Tool, finish: number, attribute: string)
	local sounds = tool:FindFirstChild("Sounds")
	if not sounds then return end
	local set = ReloadClips.For(tool)
	local speed = (set and set.Speed or 1) * Vary(VARY)
	local function Before(left: number, play: () -> ())
		task.delay(math.max(finish - left - workspace:GetServerTimeNow(), 0), function()
			if Held(tool) and tool:GetAttribute(attribute) == finish then play() end
		end)
	end
	MakePieces(tool)
	local slide = slides[tool]
	if slide then
		local marks = GunTiming.Marks[GunTiming.RackKind(tool)]
		for _, piece in slide do
			if piece.Sound.TimeLength > 0 then piece.To = piece.Sound.TimeLength end
		end

		if finish - workspace:GetServerTimeNow() > GunTiming.RACK * (1 - marks.Back) then
			Before(GunTiming.RACK * (1 - marks.Grab), function() PlayPiece(slide[1], speed) end)
		end
		Before(GunTiming.RACK * (1 - marks.Release), function() PlayPiece(slide[2], speed) end)
		return
	end
	local sound = sounds:FindFirstChild("Reload")
	if not (sound and sound:IsA("Sound")) then return end
	local length = if sound.TimeLength > 0 then sound.TimeLength else FALLBACK_LENGTH
	local seconds = RACK_CLIP / math.max(sound.PlaybackSpeed * speed, 0.01)
	Before(math.min(seconds, GunTiming.RACK), function() PlayPart(sound, math.max(length - RACK_CLIP, 0), length, speed) end)
end

local watched: { [Tool]: { RBXScriptConnection } } = {}

local function Forget(tool: Tool)
	if not watched[tool] then return end
	for _, link in watched[tool] do link:Disconnect() end
	watched[tool] = nil
	DropPieces(tool)
end

local function WatchTool(tool: Instance)
	if not tool:IsA("Tool") or watched[tool] then return end
	local links = {}
	watched[tool] = links
	MakePieces(tool)

	local function Watch(attribute: string, ours: boolean, start: (Tool, number, string) -> ())
		table.insert(links, tool:GetAttributeChangedSignal(attribute):Connect(function()
			local finish = tool:GetAttribute(attribute)
			if (tool.Parent == LocalPlayer.Character) ~= ours then return end
			if type(finish) == "number" and finish > workspace:GetServerTimeNow() then start(tool, finish, attribute) end
		end))
	end
	Watch("LocalReloadEnd", true, StartReload)
	Watch("ReloadEnd", false, StartReload)
	Watch("LocalRackEnd", true, StartRack)
	Watch("RackEnd", false, StartRack)
	Watch("HeardReloadEnd", false, StartReload)
	Watch("HeardRackEnd", false, StartRack)
	table.insert(links, tool.Destroying:Once(function() Forget(tool) end))
end


local function WatchMounted(tool: Instance)
	if not tool:IsA("Tool") or watched[tool] or not tool:IsDescendantOf(workspace) then return end
	local links = {}
	watched[tool] = links
	MakePieces(tool)
	for attribute, ours in { LocalReloadEnd = true, ReloadEnd = false } do
		table.insert(links, tool:GetAttributeChangedSignal(attribute):Connect(function()
			local finish = tool:GetAttribute(attribute)
			if (tool:GetAttribute("Gunner") == LocalPlayer.UserId) ~= ours then return end
			if type(finish) == "number" and finish > workspace:GetServerTimeNow() then StartReload(tool, finish, attribute) end
		end))
	end
	table.insert(links, tool.Destroying:Once(function() Forget(tool) end))
end
local CollectionService = game:GetService("CollectionService")
CollectionService:GetInstanceAddedSignal("MountedGun"):Connect(WatchMounted)
for _, tool in CollectionService:GetTagged("MountedGun") do WatchMounted(tool) end


for _, tag in { "Gun", "MountedGun" } do CollectionService:GetInstanceRemovedSignal(tag):Connect(Forget) end
CollectionService:GetInstanceAddedSignal("Gun"):Connect(function(tool)
	if tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid") then WatchTool(tool) end
end)

local function WatchCharacter(character: Model)
	for _, child in character:GetChildren() do WatchTool(child) end
	character.ChildAdded:Connect(WatchTool)
end

CollectionService:GetInstanceAddedSignal("ReplayBody"):Connect(WatchCharacter)
local heard: { [Instance]: boolean } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
local function WatchGunman(clerk: Instance)
	if heard[clerk] then return end
	heard[clerk] = true
	WatchCharacter(clerk :: Model)
end
CollectionService:GetInstanceAddedSignal("Gunman"):Connect(WatchGunman)
for _, clerk in CollectionService:GetTagged("Gunman") do WatchGunman(clerk) end

local function WatchPlayer(player: Player)
	if player.Character then WatchCharacter(player.Character) end
	player.CharacterAdded:Connect(WatchCharacter)
end

for _, player in Players:GetPlayers() do WatchPlayer(player) end
Players.PlayerAdded:Connect(WatchPlayer)
