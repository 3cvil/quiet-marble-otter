




local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local PlayerSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("PlayerSettings"))

local UISound = {}




local SOUNDS = {
	Hover = { Id = 10066931761, Volume = 0.15, Rank = 1, Hold = 0, Again = 0.09 },
	Click = { Id = 9120098454, Volume = 0.25, Rank = 2, Hold = 0.15, Again = 0.05 },
	Back = { Id = 10066914500, Volume = 0.2, Rank = 3, Hold = 0.2, Again = 0.2 },
	Open = { Id = 15675024286, Volume = 0.2, Rank = 4, Hold = 0.25, Again = 0.2 },

	BagOpen = { Id = 9113241463, Volume = 0.4, Rank = 4, Hold = 0.25, Again = 0.2, Skip = 0.1, Speed = 0.86, With = {
		{ Id = 8437199163, Volume = 1.2, After = 0.03, Speed = 0.9, Skip = 0.1 },
	} },
	BagClose = { Id = 8437199163, Volume = 1.3, Rank = 3, Hold = 0.2, Again = 0.2, Skip = 0.1, Speed = 0.78 },
	Buy = { Id = 10066947742, Volume = 0.35, Rank = 6, Hold = 0.4, Again = 0.3 },


	Double = { Id = 119977062667102, Volume = 0.28, Rank = 7, Hold = 0.8, Again = 1, With = {
		{ Id = 134821092416328, Volume = 0.35, After = 0.18, Speed = 0.9 },
	} },
	LevelUp = { Id = 113596221936446, Volume = 0.55, Rank = 7, Hold = 0.6, Again = 0.3, With = {
		{ Id = 9125404320, Volume = 0.35, After = 0, Speed = 1.25 },
		{ Id = 9113726268, Volume = 2.5, After = 0.15, Speed = 1.1, For = 0.7 },
	} },
	Mended = { Id = 9126229255, Volume = 0.35, Rank = 7, Hold = 0.6, Again = 1 },

	Spawn = { Id = 18178259407, Volume = 1.5, Rank = 7, Hold = 0.6, Again = 1, Skip = 0.14, With = {
		{ Id = 78982375383648, Volume = 1, After = 0.02, Speed = 0.82 },
		{ Id = 104345504554799, Volume = 0.8, After = 0.33, Speed = 0.86 },
		{ Id = 9114883390, Volume = 4.5, After = 0.1, Speed = 0.9 },
	} },
}

local group = SoundService:FindFirstChild("UI") :: SoundGroup
if not group then
	group = Instance.new("SoundGroup")
	group.Name = "UI"
	group.Parent = SoundService
end
local function Loudness() group.Volume = PlayerSettings.Get("MenuSounds") end
PlayerSettings.Changed:Connect(Loudness)
Loudness()

local list: { Sound } = {}
local function Make(name: string, id: number, volume: number): Sound
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId, sound.Volume, sound.SoundGroup = "UI" .. name, "rbxassetid://" .. id, volume, group
	sound.Parent = SoundService
	table.insert(list, sound)
	return sound
end
local sounds: { [string]: Sound } = {}
local with: { [string]: { Sound } } = {}
for name, info in SOUNDS :: { [string]: any } do
	sounds[name], with[name] = Make(name, info.Id, info.Volume), {}
	for i, layer in info.With or {} do
		with[name][i] = Make(name .. i, layer.Id, layer.Volume)
		with[name][i].PlaybackSpeed = layer.Speed
	end
end
task.spawn(function() ContentProvider:PreloadAsync(list) end)

local last, lastAt = nil :: string?, -math.huge

function UISound.Play(name: string)
	local sound, info = sounds[name], SOUNDS[name] :: any
	if not sound then return end
	if group.Volume == 0 or not sound.IsLoaded then return end
	local since = os.clock() - lastAt
	if last then
		local before = SOUNDS[last]
		if since < before.Hold and info.Rank < before.Rank then return end
		if last == name and since < info.Again then return end
		sounds[last]:Stop()
	end
	last, lastAt = name, os.clock()
	sound.PlaybackSpeed = if info.Rank <= 2 then 0.97 + math.random() * 0.06 else info.Speed or 1
	sound.TimePosition = info.Skip or 0
	sound:Play()
	for i, layer in with[name] do
		local part = info.With[i]
		layer.TimePosition = part.Skip or 0
		layer.Volume = part.Volume
		task.delay(part.After, layer.Play, layer)
		if part.For then
			local this = lastAt
			task.delay(part.After + part.For, function()
				if lastAt ~= this and last == name then return end
				local fade = TweenService:Create(layer, TweenInfo.new(0.3), { Volume = 0 })
				fade.Completed:Once(function(state)
					if state == Enum.PlaybackState.Completed then layer:Stop() end
				end)
				fade:Play()
			end)
		end
	end
end

return UISound
