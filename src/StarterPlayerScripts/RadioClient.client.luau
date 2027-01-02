



local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Stations = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Stations"))
local Lyrics = require(ReplicatedStorage.Client:WaitForChild("Lyrics"))
local LyricLines = require(ReplicatedStorage.Client:WaitForChild("LyricLines"))
local HudLayout = require(ReplicatedStorage.Client:WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local MusicPlayer = require(ReplicatedStorage.Client:WaitForChild("MusicPlayer"))
local MusicSound = require(ReplicatedStorage.Client:WaitForChild("MusicSound"))
local SkyOver = require(ReplicatedStorage.Client:WaitForChild("SkyOver"))
local Doppler = require(ReplicatedStorage.Client:WaitForChild("Doppler"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local GameInputs = require(script.Parent:WaitForChild("GameInputs"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Radio")
local spawnedCars = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars")

local player = Players.LocalPlayer
local INSIDE, ROOM, EARS = 0.35, 0.4, 0.5

local OUTSIDE = {
	Car = { Beside = 0.16, Near = 12, Hear = 110 },
	Bike = { Beside = 0.11, Near = 9, Hear = 75 },
	Scooter = { Beside = 0.06, Near = 7, Hear = 45 },
}
local SPEAKER, SPEAKER_HEAR = 0.1, 22
local SYSTEM = { Inside = 1.2, Beside = 0.9, Street = 2.85, Near = 30, Hear = 280 }
local DRIFT = 0.5
local PASS_DRIFT = 3
local FADE = 5
local LOOK_EVERY = 0.2


type Output = { Sound: any, Level: any, Muffle: EqualizerSoundEffect?, Song: number, Next: number, Want: number, Fresh: boolean, Bend: any }
local outputs: { [any]: Output } = {}

local function NewOutput(key: Instance, parent: Instance): Output
	local sound = UIStyle.Make("Sound", { Name = "Radio", Volume = 0, RollOffMode = Enum.RollOffMode.InverseTapered,
		RollOffMinDistance = OUTSIDE.Car.Near, RollOffMaxDistance = OUTSIDE.Car.Hear, Parent = parent })
	local muffle = UIStyle.Make("EqualizerSoundEffect", { Enabled = false, LowGain = 2, Parent = sound })
	local output = { Sound = sound, Level = sound, Muffle = muffle, Song = 0, Next = 0, Want = 0, Fresh = true }
	outputs[key] = output
	return output
end

local my: any = nil
local function Close(key: any)
	if key == "Mine" then
		my:Destroy()
		my = nil
	else
		outputs[key].Sound:Destroy()
	end
	outputs[key] = nil
end


local function Tune(output: Output, target: Instance)
	local song, at, after, paused = Stations.Now(target)
	if not song then
		output.Want = 0
		return
	end
	local sound = output.Sound
	output.Want = if paused then 0 else song.Gain * PlayerSettings.Get("MusicVolume")
	if paused then
		if sound.IsPlaying and output.Level.Volume < 0.02 then
			if my and sound == my.Sound then sound:Stop() else sound:Pause() end
		end
		return
	end
	if output.Song ~= song[1] then
		output.Song = song[1]
		output.Fresh = true
		if my and sound == my.Sound then sound.Asset = "rbxassetid://" .. song[1] else sound.SoundId = "rbxassetid://" .. song[1] end
		sound.TimePosition = at
		sound:Play()
	elseif if my and sound == my.Sound then sound.IsReady else sound.IsLoaded then
		if not sound.IsPlaying and at < sound.TimeLength - 1 then sound:Play() end


		local bend = output.Bend
		if (output.Fresh or math.abs(sound.TimePosition - at) > (if bend and not Doppler.Calm(bend) then PASS_DRIFT else DRIFT)) and at < sound.TimeLength - 1 then
			if bend then output.Level.Volume = 0 end
			sound.TimePosition = at
		end
		output.Fresh = false
	end
	if after and song[3] - at < 12 and output.Next ~= after[1] then
		output.Next = after[1]
		task.spawn(function()

			local ahead = UIStyle.Make("Sound", { SoundId = "rbxassetid://" .. after[1] })
			ContentProvider:PreloadAsync({ ahead })
			ahead:Destroy()
		end)
	end
end

local function Seat(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.SeatPart
end



local gui = UIStyle.Make("ScreenGui", { Name = "Radio", ResetOnSpawn = false, DisplayOrder = 3, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
local holder = UIStyle.Make("CanvasGroup", { BackgroundTransparency = 1, Size = UDim2.fromOffset(320, 52), Parent = gui })
local SPEED = 48
local clearOfBar = 84
local function PlaceStation()
	local up = clearOfBar + if player.PlayerGui:FindFirstChild("SpeedometerGui") then SPEED * TvSize.Hud() else 0
	HudLayout.Put("Station", holder, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -up), 1)
end
HudLayout.AboveBar(gui, clearOfBar, function(above)
	clearOfBar = above
	PlaceStation()
end)
local theme = UIStyle.Current()
local WHITE, MUTED, RED = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 176), Color3.fromRGB(240, 100, 95)
local tile = UIStyle.Make("Frame", { Name = "Tile", Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(316, 48), Parent = holder })
UIStyle.Dress(tile, theme.HudBox or theme.Panel)
local function Line(y: number, size: number, tall: number): TextLabel
	return UIStyle.Label("", size, { FontFace = theme.Bold, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, tall), Parent = tile })
end
local stationLabel, songLabel = Line(4, 17, 21), Line(25, 14, 18)
holder:SetAttribute("Window", false)
require(ReplicatedStorage.Client:WaitForChild("MenuLook")).Watch(holder)
local shownUntil = 0
local function Show(target: Instance)
	local station = target:GetAttribute("RadioStation") or 0
	local name = if station == Stations.LIKED then "Liked Songs" elseif station > Stations.LIKED then target:GetAttribute("RadioName") or ""
		else Stations.List[station] and Stations.List[station].Name
	local song = Stations.Now(target)
	stationLabel.Text = name or "Radio"
	songLabel.Text, songLabel.TextColor3 = if not name then "Off" elseif song then song[2] else "", if name then MUTED else RED
	shownUntil = os.clock() + 3
	PlaceStation()
	gui.Enabled = HudLayout.On("Station") and not player:GetAttribute("HudCovered") and not player:GetAttribute("BarCovered")
	holder.GroupTransparency = 0
end



local lyricsGui = UIStyle.Make("ScreenGui", { Name = "Lyrics", ResetOnSpawn = false, DisplayOrder = 2, Enabled = false, Parent = player.PlayerGui })
local lyricsFrame = UIStyle.Make("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingEnabled = false, Active = false, Interactable = false,
	CanvasSize = UDim2.fromOffset(0, 20000), Size = UDim2.new(0.8, 0, 0, 78), Parent = lyricsGui }, { UIStyle.Make("UISizeConstraint", { MaxSize = Vector2.new(560, 78) }),
	UIStyle.Make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
HudLayout.AboveBar(lyricsGui, 118, function(above) HudLayout.Put("Lyrics", lyricsFrame, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -above), 1) end)
local gone = { Colour = WHITE, Clear = 1 }
local onScreen = LyricLines.New(lyricsFrame, { Past = gone, Now = { Colour = WHITE, Clear = 0.05 }, Next = { Colour = WHITE, Clear = 0.5 }, Later = gone }, 0, function(text: string, order: number)
	return UIStyle.Label(text, 18, { LayoutOrder = order, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
		Size = UDim2.new(1, 0, 0, 18), Parent = lyricsFrame })
end)
local drawnSong = 0
local myTarget: Instance? = nil
local function Words(dt: number)
	local output = outputs.Mine
	local lines = {}
	if output and myTarget == player and output.Want > 0 and output.Sound.IsPlaying and PlayerSettings.Get("MusicLyrics") == 1 then lines = Lyrics.Lines(output.Song) end
	lyricsGui.Enabled = #lines > 0 and not player:GetAttribute("WindowOpen")
	if not lyricsGui.Enabled then return end
	if drawnSong ~= output.Song then
		drawnSong = output.Song
		onScreen:Draw(lines)
	end
	onScreen:Step(Lyrics.Line(lines, output.Sound.TimePosition), dt)
end




local function Mine(): Instance?
	return Stations.Target(player)
end


local function InRooms(radio: BasePart, at: Vector3): boolean
	local box = radio.Parent and radio.Parent:FindFirstChild("BoundaryBox") :: BasePart?
	if not box then return false end
	local away, half = box.CFrame:PointToObjectSpace(at), box.Size / 2
	return math.abs(away.X) < half.X and math.abs(away.Y) < half.Y and math.abs(away.Z) < half.Z
end


local function PlayMine(target: Instance, volume: number)
	if not my then
		my = MusicPlayer.New()
		outputs.Mine = { Sound = my.Sound, Level = my.Level, Muffle = nil, Song = 0, Next = 0, Want = 0, Fresh = true }
	end
	local output = outputs.Mine
	local song = Stations.Now(target)
	if myTarget ~= target and song and song[1] ~= output.Song then output.Level.Volume = 0 end
	myTarget = target
	Tune(output, target)
	output.Want *= volume
	my.Speaker.Bypass = target ~= player or Stations.Wearing(player)
end

local lastStation, lastSong = 0, 0
local lastMine: Instance? = nil
local function Look()
	local camera = workspace.CurrentCamera.CFrame.Position
	local inside = Stations.StereoOf(Seat())
	local wanted: { [any]: boolean } = {}
	local wearing = Stations.Wearing(player)
	local carOn = inside and (inside:GetAttribute("RadioStation") or 0) > 0
	local mineNow: Instance? = nil
	local others = PlayerSettings.Get("MusicOthers")
	if carOn then
		mineNow = inside
		PlayMine(inside :: Instance, if (inside :: Instance):GetAttribute("SoundSystem") then SYSTEM.Inside else INSIDE)
	elseif (player:GetAttribute("RadioStation") or 0) > 0 then
		mineNow = player
		PlayMine(player, if wearing then EARS else SPEAKER)
	end
	for _, car in spawnedCars:GetChildren() do
		local station = car:GetAttribute("RadioStation") or 0
		local loud = if car:GetAttribute("Owner") == player.UserId then 1 else others
		local rig = station > 0 and loud > 0 and not car:GetAttribute("Wrecked") and car:FindFirstChild("Car Rig")
		local chassis = rig and rig:FindFirstChild("Chassis")
		if not chassis then continue end
		local away = (chassis.Position - camera).Magnitude
		local system = car:GetAttribute("SoundSystem")
		local out = if not car:GetAttribute("Bike") then OUTSIDE.Car elseif car:GetAttribute("Electric") then OUTSIDE.Scooter else OUTSIDE.Bike
		if car == inside or away > (if system then SYSTEM.Hear else out.Hear) + 10 then continue end
		wanted[car] = true
		local output = outputs[car] or NewOutput(car, chassis)
		output.Bend = output.Bend or Doppler.New()
		Tune(output, car)

		output.Want *= (if system then math.min(SYSTEM.Beside * math.max(away / SYSTEM.Near, 1) ^ 0.7, SYSTEM.Street) else out.Beside) * loud

		output.Muffle.Enabled = not car:GetAttribute("Bike")
		if system then
			output.Sound.RollOffMinDistance, output.Sound.RollOffMaxDistance = SYSTEM.Near, SYSTEM.Hear
			output.Muffle.LowGain, output.Muffle.MidGain, output.Muffle.HighGain = 2, 0, -10 * math.clamp(away / SYSTEM.Hear, 0, 1)
			continue
		end
		output.Sound.RollOffMinDistance, output.Sound.RollOffMaxDistance = out.Near, out.Hear
		local far = math.clamp(away / out.Hear, 0, 1)
		output.Muffle.HighGain, output.Muffle.MidGain = -12 - 22 * far, -4 - 10 * far
	end
	for _, radio in CollectionService:GetTagged("HouseRadio") do
		local station = radio:GetAttribute("RadioStation") or 0
		if station == 0 or not radio:IsDescendantOf(workspace) or not InRooms(radio, camera) then continue end
		if not mineNow then
			mineNow = radio
			PlayMine(radio, ROOM * math.clamp(1.2 - (radio.Position - camera).Magnitude / 60, 0.4, 1))
			continue
		end
		wanted[radio] = true
		local output = outputs[radio] or NewOutput(radio, radio)
		Tune(output, radio)
		output.Want *= ROOM
	end
	if mineNow then wanted.Mine = true end
	local jam = if mineNow then player:GetAttribute("Jam") else nil
	for _, other in Players:GetPlayers() do
		local root = other ~= player and others > 0 and (jam == nil or other:GetAttribute("Jam") ~= jam) and (other:GetAttribute("RadioStation") or 0) > 0 and not Stations.Wearing(other)
			and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - camera).Magnitude > SPEAKER_HEAR + 20 then continue end
		if outputs[other] and outputs[other].Sound.Parent ~= root then Close(other) end
		wanted[other] = true
		local output = outputs[other] or NewOutput(other, root)
		output.Sound.RollOffMinDistance, output.Sound.RollOffMaxDistance = 3, SPEAKER_HEAR
		Tune(output, other)
		output.Muffle.Enabled, output.Muffle.LowGain, output.Muffle.MidGain, output.Muffle.HighGain = true, -30, 0, -8
		output.Want *= SPEAKER * others
	end
	local quiet = (wearing and not carOn) or (inside ~= nil and MusicSound.HasQuiet(inside))
	MusicSound.Cancel(if quiet then PlayerSettings.Get("MusicNoise") else 0)
	player:SetAttribute("NoQuiet", if inside and not quiet then true else nil)
	for key, output in outputs do
		if not wanted[key] then
			output.Want = 0
			if output.Level.Volume < 0.01 or not output.Sound.Parent then Close(key) end
		end
	end

	local mine = Mine()
	local on = mine and mine:GetAttribute("RadioStation") or 0
	local song = Stations.Now(mine)
	local id = if song then song[1] else 0

	if mine and (on ~= lastStation or id ~= lastSong) and (on > 0 or mine == lastMine) then Show(mine) end
	if mine then lastStation, lastSong = on, id end
	lastMine = mine
end

local sinceLook = 0
RunService.Heartbeat:Connect(function(dt: number)
	sinceLook += dt
	if sinceLook >= LOOK_EVERY then
		sinceLook = 0
		Look()
	end
	local heard = 1 - SkyOver.Hush()
	for _, output in outputs do
		local level = output.Level
		level.Volume += (output.Want * heard - level.Volume) * math.min(dt * FADE, 1)
		if output.Bend and output.Sound.Parent then
			local pitch = Doppler.Step(output.Bend, output.Sound.Parent, dt)
			if math.abs(output.Sound.PlaybackSpeed - pitch) > 0.001 then output.Sound.PlaybackSpeed = pitch end
		end
	end
	if my then my:Step(dt) end
	Words(dt)
	if gui.Enabled then
		local over = os.clock() - shownUntil
		if over > 0 then holder.GroupTransparency = math.min(over / 0.4, 1) end
		if over > 0.4 then gui.Enabled = false end
	end
end)




local doorKeys: { [ProximityPrompt]: boolean } = {}
ProximityPromptService.PromptShown:Connect(function(prompt) doorKeys[prompt] = true end)
ProximityPromptService.PromptHidden:Connect(function(prompt) doorKeys[prompt] = nil end)
local function Taken(id: string): boolean
	for prompt in doorKeys do
		if prompt.Enabled and prompt.KeyboardKeyCode == PlayerSettings.Key(id) then return true end
	end
	return false
end

GameInputs.Pressed("Radio", function() if not Taken("Radio") then HudActions.Run("Music") end end)
GameInputs.Pressed("RadioSkip", function() if not Taken("RadioSkip") and Mine() then remote:FireServer("Skip") end end)
UserInputService.InputBegan:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.DPadLeft and not player:GetAttribute("PadMenu") and Stations.StereoOf(Seat()) then HudActions.Run("Music") end
end)
