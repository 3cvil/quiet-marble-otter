

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local AmmoTypes = require(script.Parent:WaitForChild("AmmoTypes"))

local GunEcho = if RunService:IsClient() then require(script.Parent:WaitForChild("Client"):WaitForChild("GunEcho")) else nil :: any
local OwnGun = if RunService:IsClient() then require(script.Parent:WaitForChild("Client"):WaitForChild("OwnGun")) else nil :: any

local GunSounds = {}





local SOURCES = {

	PPK = { Id = 91052639338084, From = 0, To = 0.9, Peak = 1 },
	Glock = { Id = 83092246003953, From = 0.04, To = 1.6, Peak = 1 },
	Beretta = { Id = 83980967553851, From = 0, To = 1.4, Peak = 1 },
	Long9 = { Id = 98302318939167, From = 0.78, To = 1.6, Peak = 1 },
	USP = { Id = 139734875324499, From = 0, To = 0.9, Peak = 1 },
	P226 = { Id = 115719446531924, From = 0, To = 0.9, Peak = 1 },
	FiveSeven = { Id = 696483710, From = 0.02, To = 0.6, Peak = 1 },
	WinMag = { Id = 9117402631, From = 0, To = 1.8, Peak = 0.57 },
	Magnum = { Id = 9119297472, From = 0, To = 1.0, Peak = 0.61 },
	Magnum500 = { Id = 86236520628467, From = 0.07, To = 2, Peak = 1 },

	Uzi = { Id = 121577419778629, From = 0, To = 1.3, Peak = 1 },
	Sub = { Id = 79054642903862, From = 0, To = 1.2, Peak = 1 },
	UziC = { Id = 6165630402, From = 0, To = 0.7, Peak = 1 },
	MP5 = { Id = 134975275558568, From = 0.08, To = 0.8, Peak = 0.72 },
	MP7 = { Id = 120107726376120, From = 0, To = 0.45, Peak = 1 },
	P90 = { Id = 124192725773948, From = 0, To = 1.3, Peak = 1 },

	AK = { Id = 130092208936837, From = 0, To = 1.4, Peak = 1 },
	AK74 = { Id = 115895632048387, From = 0, To = 0.85, Peak = 1 },


	Minigun = { Id = 138382899505069, From = 0, To = 3.68, Loop = NumberRange.new(0.05, 3.65), Peak = 0.91,
		End = { Id = 9116923153, From = 4.7, To = 6.5, Volume = 3.2 } },
	M4 = { Id = 5096003821, From = 0.045, To = 1.15, Peak = 1 },
	FAL = { Id = 125223260313544, From = 0.08, To = 1.3, Peak = 1 },
	SAW = { Id = 5099747679, From = 0, To = 1, Peak = 1 },
	Garand = { Id = 103689279550408, From = 0.02, To = 1.2, Peak = 1 },
	BoltRifle = { Id = 2476571739, From = 0, To = 1.1, Peak = 1 },
	Boom = { Id = 76064573153441, From = 0.58, To = 2.4, Peak = 1 },

	Savage = { Id = 9112912106, From = 0, To = 1.0, Peak = 0.53 },
	Mossberg = { Id = 135215080887123, From = 0.08, To = 1.2, Peak = 0.97 },
	Heavy = { Id = 78440724796385, From = 0, To = 1.3, Peak = 1 },
	Double = { Id = 6839481031, From = 0, To = 2.2, Peak = 1 },
	Silenced = { Id = 9117399569, From = 0, To = 0.9, Peak = 0.53 },
	Flare = { Id = 9117987817, From = 0, To = 1.4, Peak = 0.64 },
}



local THUMPS = {
	Short = { Id = 15079032600, From = 0, To = 0.35 },
	Long = { Id = 103790211567096, From = 0, To = 0.9 },
}
local LONG_THUMP = { Savage = true, Mossberg = true, Heavy = true, Double = true, Magnum = true, Magnum500 = true, Garand = true, BoltRifle = true, Boom = true }
local SHORT_LEVEL, LONG_LEVEL = 0.9, 1.2
local THUMP_FROM = 157
local THUMP_RANGE = 260
local THUMP_POOL = 3






local GUNS = {
	["Walther PPK"] = { "PPK", 1.12, 157, 0.3315 },
	["Scrap Pistol"] = { "PPK", 0.94, 158, 0.33 },
	["Glock 17"] = { "Glock", 1.0, 160, 0.6990 },
	["Glock 19"] = { "Glock", 1.04, 160, 0.6801 },
	["Flare Gun"] = { "Flare", 1.15, 148, 0.0858 },
	["Glock 19 Switch"] = { "Glock", 1.09, 160, 0.7211 },
	["Beretta M9A3"] = { "Beretta", 1.0, 160, 0.4873 },
	["CZ-75"] = { "Long9", 1.02, 160, 0.2181 },
	["USP Compact"] = { "USP", 1.0, 160, 0.2800 },
	["P320"] = { "P226", 1.0, 160, 0.2875 },
	["FN 5-7"] = { "FiveSeven", 1.05, 161, 0.2491 },
	["M1911"] = { "WinMag", 1.15, 158, 0.0682 },
	["Desert Eagle"] = { "Magnum", 0.9, 165, 0.2575 },
	["S&W 500"] = { "Magnum500", 0.96, 168, 0.4163 },
	["Mini Uzi"] = { "Uzi", 1.02, 159, 0.3789 },
	["Micro Uzi"] = { "UziC", 1.06, 160, 0.3118 },
	["Skorpion EVO"] = { "Sub", 1.04, 159, 0.4217 },
	["MP5K"] = { "MP5", 1.0, 159, 0.1276 },
	["MP7"] = { "MP7", 1.0, 160, 0.2481 },
	["P90"] = { "P90", 1.0, 160, 0.2513 },
	["AKMS"] = { "AK", 0.96, 164, 0.3760 },
	["AK-74U"] = { "AK74", 1.04, 166, 0.3603 },
	["M4A1"] = { "M4", 1.0, 165, 0.4684 },
	["AR-15"] = { "M4", 0.97, 164, 0.3996 },
	["M249"] = { "SAW", 0.97, 165, 0.3202 },
	["M240"] = { "SAW", 0.86, 168, 0.3278 },
	["MG42"] = { "FAL", 1.06, 168, 0.4989 },
	["Minigun"] = { "Minigun", 1.0, 167, 0.2800 },
	["M1 Garand"] = { "Garand", 1.0, 168, 0.3968 },
	["Remington 700"] = { "BoltRifle", 1.0, 168, 0.3904 },
	["Ruger 10/22"] = { "FiveSeven", 1.3, 140, 0.2461 },
	["Winchester 94"] = { "Garand", 0.9, 164, 0.4056 },
	["BFG-50"] = { "Boom", 0.75, 172, 0.7232 },
	["Benelli M4"] = { "Savage", 1.0, 159, 0.1657 },
	["Shockwave"] = { "Mossberg", 1.0, 162, 0.3181 },
	["Sawed-Off 870"] = { "Heavy", 0.95, 162, 0.2972 },
	["Double Barrel"] = { "Double", 1.0, 162, 0.5220 },
	["Draco"] = { "AK74", 0.9, 167, 0.3561 },
}
local SUPPRESSED = { "Silenced", 1.0, 123, 0.0039 }
local QUIET_RANGE = 90



local LEVEL = 0.15
local MAX_PEAK = 1.25
local function VolumeFor(profile): number
	local wanted = LEVEL * 10 ^ ((profile[3] - 160) / 40)
	return math.min(wanted / profile[4], MAX_PEAK / SOURCES[profile[1]].Peak)
end


local function ProfileFor(tool: Tool)
	if AmmoTypes.Silent(tool) then return SUPPRESSED end
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	local profile = GUNS[base]
	if profile then return profile end
	local category = tool:GetAttribute("Category")
	if category == "Shotgun" then return GUNS["Shockwave"] end
	if category == "Automatic" then return GUNS["MP5K"] end
	return GUNS["Glock 17"]
end


function GunSounds.Make(profile)
	local source = SOURCES[profile[1]]
	local sound = Instance.new("Sound")
	sound.Name = "Shot"
	sound.SoundId = "rbxassetid://" .. source.Id
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(source.From, source.To)
	sound.Volume = VolumeFor(profile)
	sound.PlaybackSpeed = profile[2]
	return sound
end
local function ThumpVolume(profile): number
	return (if LONG_THUMP[profile[1]] then LONG_LEVEL else SHORT_LEVEL) * 10 ^ (math.min(profile[3] - THUMP_FROM, 0) / 20)
end

local function ThumpSpeed(profile): number
	return math.clamp(1.1 - (profile[3] - 157) * 0.022, 0.78, 1.15)
end
local function MakeThump(profile): Sound
	local thump = if LONG_THUMP[profile[1]] then THUMPS.Long else THUMPS.Short
	local sound = Instance.new("Sound")
	sound.Name = "Thump"
	sound.SoundId = "rbxassetid://" .. thump.Id
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(thump.From, thump.To)
	sound.PlaybackSpeed = ThumpSpeed(profile)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMaxDistance = THUMP_RANGE
	return sound
end

local ECHO_CUT = 0.35
local function Ring(profile, volume: number, distance: number, reach: number, range: number, far: number, inside: boolean)
	local source = SOURCES[profile[1]]
	local heard = volume * math.min(reach / math.max(distance, 1), 1) * math.clamp(1 - distance / (range * 1.3), 0, 1)
	local big = 10 ^ ((profile[3] - 160) / 40)
	GunEcho.Shot(source.Id, source.From, math.min(source.To, source.From + ECHO_CUT), profile[2] * 0.94, heard * big, far, inside)
end
local function Air(sound: Sound): EqualizerSoundEffect
	local eq = sound:FindFirstChild("Air") or Instance.new("EqualizerSoundEffect")
	eq.Name = "Air"
	eq.Priority = 1
	eq.Parent = sound
	return eq
end

local function Burst(sound: Sound, profile)
	local source = SOURCES[profile[1]]
	sound.LoopRegion = source.Loop
	sound.Looped = true
	local ending = sound:Clone()
	ending.Name = "ShotEnd"
	ending.Looped = false
	ending.SoundId = "rbxassetid://" .. source.End.Id
	ending.PlaybackRegion = NumberRange.new(source.End.From, source.End.To)
	ending.Parent = sound.Parent
	local burst = { Last = 0, Firing = false, Ending = ending }
	function burst.Shot(hold: number)
		burst.Last = os.clock()
		if burst.Firing then return end
		burst.Firing = true
		ending:Stop()
		sound.TimePosition = source.From
		sound:Play()
		task.spawn(function()

			local frame
			repeat frame = task.wait() until os.clock() - burst.Last > math.max(hold, frame * 2.5)
			burst.Firing = false
			sound:Stop()
			ending.Volume = sound.Volume * source.End.Volume
			ending.RollOffMinDistance, ending.RollOffMaxDistance = sound.RollOffMinDistance, sound.RollOffMaxDistance
			local from, to = Air(sound), Air(ending)
			to.HighGain, to.MidGain, to.LowGain = from.HighGain, from.MidGain, from.LowGain
			ending.TimePosition = source.End.From
			ending:Play()
		end)
	end
	return burst
end
function GunSounds.ProfileNamed(name: string) return GUNS[name] or GUNS["Glock 17"] end



local SHOTGUN = { Savage = true, Mossberg = true, Heavy = true, Double = true }

local WORKED_BY_HAND: { [string]: string } = { ["Remington 700"] = "Bolt", ["Shockwave"] = "Pump", ["Sawed-Off 870"] = "Pump" }
local THUMP_HEARD = 0.4
local OWN_TRIM: { [string]: number } = {
	["Walther PPK"] = -2.4, ["Scrap Pistol"] = -2.4, ["Beretta M9A3"] = -2.2, ["CZ-75"] = 2.7, ["USP Compact"] = 1.2, ["FN 5-7"] = 1.3, ["M1911"] = 4.2,
	["Desert Eagle"] = -1.6, ["S&W 500"] = -1.1, ["Mini Uzi"] = -1.1, ["Skorpion EVO"] = -1.4, ["MP5K"] = 2.6, ["MP7"] = 0.6,
	["AK-74U"] = 0.9, ["M249"] = 0.6, ["M240"] = 1.3, ["M1 Garand"] = -0.9, ["Remington 700"] = -0.9, ["Ruger 10/22"] = 2.4,
	["Winchester 94"] = -1.2, ["Benelli M4"] = -2.1, ["Shockwave"] = -1.4, ["Sawed-Off 870"] = -2.3, ["Draco"] = 1.2,
}
function GunSounds.Own(name: string, profile)
	local source = SOURCES[profile[1]]
	if profile == SUPPRESSED or source.Loop or profile[1] == "Flare" then return nil end
	local shot, thump = VolumeFor(profile) * profile[4], ThumpVolume(profile) * THUMP_HEARD
	return {
		Id = source.Id, From = source.From, To = source.To, Peak = source.Peak, Speed = profile[2],
		Dense = profile[4] / source.Peak, Loudness = math.sqrt(shot * shot + thump * thump) * 10 ^ ((OWN_TRIM[name] or 0) / 20),
		Decibels = profile[3], KickSpeed = ThumpSpeed(profile), Big = LONG_THUMP[profile[1]] == true, Shotgun = SHOTGUN[profile[1]] == true,
		Action = WORKED_BY_HAND[name],
	}
end





local pools = {}
local POOL = 5
local PUT_AWAY = 20
local fades = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()






local NEAR, FAR = 30, 430
local SOUND_SPEED = 343 / 0.28
local MAX_TRAVEL = 0.45

local ROLL = { Name = "Boom", From = 1.08, Loudness = 0.7232, Level = 0.5 }
local ROLL_AFTER = 3
local TAIL_GAP = 0.07
local TAIL_FULL = 0.09
local roofParams = RaycastParams.new()
roofParams.FilterType = Enum.RaycastFilterType.Exclude
roofParams.RespectCanCollide = true
local function Indoors(at: Vector3): boolean
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	roofParams.FilterDescendantsInstances = if character then { character } else {}
	return workspace:Raycast(at, Vector3.new(0, 60, 0), roofParams) ~= nil
end



local function RangeOf(profile): number
	return math.max(700 * 10 ^ ((profile[3] - 160) / 22), 350)
end
local function Carry(distance: number, range: number): (number, number)
	local big = math.clamp(range / 1100, 0.7, 2)
	local far = math.clamp((distance - NEAR) / (FAR - NEAR), 0, 1)

	return far, 12 + 88 * big * far
end
local function Dull(eq: EqualizerSoundEffect, far: number)
	eq.HighGain, eq.MidGain, eq.LowGain = -15 * far, -3 * far, 3 * far
end

local function MakeRoll(profile, pistol: boolean): Sound
	local sound = GunSounds.Make({ ROLL.Name, if pistol then 1.2 else 1, profile[3], ROLL.Loudness })
	sound.Name = "Roll"
	sound.PlaybackRegion = NumberRange.new(ROLL.From, sound.PlaybackRegion.Max)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	Air(sound)
	return sound
end

local function DestroySounds(pool)
	for _, sound in pool.All do
		if fades[sound] then fades[sound]:Cancel(); fades[sound] = nil end
		sound:Destroy()
	end
end


local function Drop(tool: Tool)
	local pool = pools[tool]
	if not pool then return end
	pools[tool] = nil
	pool.Watch:Disconnect()
	DestroySounds(pool)
end


local HOLD_OWN, HOLD_OTHER = 0.12, 0.3


local function Fill(pool)
	local profile, muzzle = pool.Profile, pool.Muzzle
	pool.Filled = true
	for i = 1, pool.Size do
		local sound = GunSounds.Make(profile)
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = if profile == SUPPRESSED then 4 else 12
		Air(sound)
		sound.Parent = muzzle
		pool[i] = sound
		table.insert(pool.All, sound)
	end
	if pool.Loop then
		pool.Burst = Burst(pool[1], profile)
		table.insert(pool.All, pool.Burst.Ending)
	elseif profile ~= SUPPRESSED then
		for i = 1, THUMP_POOL do
			local thump = MakeThump(profile)
			thump.Parent = muzzle
			pool.Thumps[i] = thump
			table.insert(pool.All, thump)
		end
	end
end

local function PoolFor(tool: Tool, muzzle: Instance)
	local profile = ProfileFor(tool)
	local suppressed = profile == SUPPRESSED
	local pool = pools[tool]
	if not pool or pool.Profile ~= profile or pool.Muzzle ~= muzzle then
		if pool then Drop(tool) end
		local loop = SOURCES[profile[1]].Loop ~= nil
		pool = { Profile = profile, Muzzle = muzzle, Next = 0, All = {}, LastTail = 0, Loop = loop, Size = if loop then 1 else POOL, Thumps = {}, NextThump = 0 }
		pool.Own = GunSounds.Own(string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- "), profile)
		if not suppressed and not loop and tool:GetAttribute("Category") ~= "Shotgun" then
			pool.Roll = MakeRoll(profile, tool:GetAttribute("Hold") ~= "Rifle")
			pool.Roll.Parent = muzzle
			table.insert(pool.All, pool.Roll)
		end
		local made = pool
		pool.Watch = tool.AncestryChanged:Connect(function()
			if not tool:IsDescendantOf(game) then Drop(tool) return end
			if tool:IsDescendantOf(workspace) then return end
			local away = os.clock()
			made.Away = away
			task.delay(PUT_AWAY, function()
				if pools[tool] == made and made.Away == away and not tool:IsDescendantOf(workspace) then Drop(tool) end
			end)
		end)
		pools[tool] = pool
	end
	return pool
end


function GunSounds.Ready(tool: Tool)
	local muzzle = tool:FindFirstChild("Muzzle") or tool:FindFirstChild("Handle")
	if not muzzle then return end
	local pool = PoolFor(tool, muzzle)
	if pool.Own then OwnGun.Ready(pool.Own) elseif not pool.Filled then Fill(pool) end
	if pool.Profile ~= SUPPRESSED then GunEcho.Ready(SOURCES[pool.Profile[1]].Id) end
end



function GunSounds.PlayShot(tool: Tool, other: boolean?, mine: { Gap: number, Left: number, Size: number }?)
	local muzzle = tool:FindFirstChild("Muzzle") or tool:FindFirstChild("Handle")
	if not muzzle then return end
	local pool = PoolFor(tool, muzzle)
	local profile = pool.Profile
	local suppressed = profile == SUPPRESSED
	local loudness = if suppressed then 1 else AmmoTypes.Loudness(tool)
	local own = if other then nil else pool.Own
	if not own and not pool.Filled then Fill(pool) end



	local mods = math.clamp(loudness, 0.3, 1.5)
	local vary, pitch = 1, 1
	if not pool.Loop then
		vary = if own then 0.97 + math.random() * 0.06 else 0.94 + math.random() * 0.1
		pitch = 0.985 + math.random() * 0.03
	end


	local clock = os.clock()
	local rapid = pool.LastShot ~= nil and clock - pool.LastShot < 0.16 and not pool.Loop
	local since = clock - (pool.LastShot or 0)
	pool.LastShot = clock
	pool.Run = if rapid then (pool.Run or 1) + 1 else 1
	if rapid then

		local either = if own then 0.05 else 0.035
		local least = if own then 0.03 else 0.018
		pitch = 1 + (math.random() * 2 - 1) * either
		if pool.LastPitch and math.abs(pitch - pool.LastPitch) < least then
			pitch = pool.LastPitch + (if pool.LastPitch > 1 then -0.03 else 0.03)
		end
		pool.LastPitch = pitch
		if not own then vary *= 0.9 + math.random() * 0.16 end
	end

	local ear = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or muzzle.Position
	local distance = (ear - muzzle.Position).Magnitude
	local range = RangeOf(profile) * loudness
	local far, reach = Carry(distance, range)
	local high = if rapid then (math.random() - 0.5) * 5 else 0
	local mid = if rapid then (math.random() - 0.5) * 3 else 0
	local level = VolumeFor(profile) * mods * vary
	local travel = if distance > 60 then math.min(distance / SOUND_SPEED, MAX_TRAVEL) else 0


	local function Start(s: Sound)
		if fades[s] then fades[s]:Cancel(); fades[s] = nil end
		s.TimePosition = s.PlaybackRegion.Min
		s:Play()
		local length = (s.PlaybackRegion.Max - s.PlaybackRegion.Min) / s.PlaybackSpeed
		local volume = s.Volume
		local fade = math.min(0.6, length * 0.35)
		task.delay(length - fade, function()
			if s.Playing and s.Volume == volume then
				local tween = TweenService:Create(s, TweenInfo.new(fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 })
				fades[s] = tween
				tween:Play()
			end
		end)
	end
	local function Fire()
		if not pool.Filled then Fill(pool) end
		pool.Next = pool.Next % pool.Size + 1
		local sound = pool[pool.Next]
		if fades[sound] then fades[sound]:Cancel(); fades[sound] = nil end
		sound.Volume = level
		if not pool.Loop then sound.PlaybackSpeed = profile[2] * pitch end
		sound.RollOffMinDistance = if suppressed then 4 else reach
		sound.RollOffMaxDistance = if suppressed then QUIET_RANGE else range
		local eq = Air(sound)
		Dull(eq, far)
		eq.HighGain += high
		eq.MidGain += mid
		if pool.Burst then pool.Burst.Shot(if other then HOLD_OTHER else HOLD_OWN) return end
		Start(sound)
		if distance > THUMP_RANGE or #pool.Thumps == 0 then return end
		pool.NextThump = pool.NextThump % THUMP_POOL + 1
		local thump = pool.Thumps[pool.NextThump]
		thump.Volume = ThumpVolume(profile) * mods * (if rapid then 0.75 else 1)
		thump.RollOffMinDistance = math.min(reach, 40)
		thump.TimePosition = thump.PlaybackRegion.Min
		thump:Play()
	end
	if travel > 0 then
		task.delay(travel, Fire)
	elseif not (own and mine and OwnGun.Fire(own, {
		Pitch = pitch, Volume = vary, Heard = mods * math.min(reach / math.max(distance, 1), 1), High = high, Mid = mid,
		Rapid = rapid, Thin = OwnGun.Thin(mine.Left, mine.Size),
	})) then
		Fire()
	elseif mine and mine.Left > 0 then

		local racked = tool:GetAttribute("LocalRackEnd")
		OwnGun.Work(own, mine.Gap, function()
			return pool.LastShot == clock and tool:IsDescendantOf(workspace) and tool:GetAttribute("LocalRackEnd") == racked
		end)
	end
	local roll = pool.Roll
	if roll and pool.Run >= ROLL_AFTER then
		task.delay(travel + (if other then HOLD_OTHER else math.min(since * 1.6, 0.2)), function()
			if pool.LastShot ~= clock or not roll.Parent then return end
			roll.Volume = VolumeFor({ ROLL.Name, 1, profile[3], ROLL.Loudness }) * mods * ROLL.Level
			roll.RollOffMinDistance, roll.RollOffMaxDistance = reach, range
			Dull(Air(roll), far)
			Start(roll)
		end)
	end

	local now = os.clock()
	if not suppressed and now - pool.LastTail >= TAIL_GAP then
		local send = if now - pool.LastTail < TAIL_FULL then level * 0.71 else level
		pool.LastTail = now

		if travel > 0 then task.delay(travel, Ring, profile, send, distance, reach, range, far, Indoors(ear))
		else Ring(profile, send, distance, reach, range, far, Indoors(ear)) end
	end
end

local function NamedProfile(name: string)
	return GUNS[string.match(name, "^(.-) %- ") or name] or GUNS["Glock 17"]
end

function GunSounds.Range(name: string): number
	return RangeOf(NamedProfile(name))
end


function GunSounds.Decibels(tool: Tool, scale: number): number
	return NamedProfile((tool:GetAttribute("SaveId") or tool.Name))[3] + 20 * math.log10(math.max(scale, 0.01))
end



local terrain = workspace.Terrain
local MAX_FAR = 20
local farShots = 0
local farBursts = {}
local BURST_REACH = 60
local farRing = 0
function GunSounds.PlayFar(name: string, position: Vector3, loudness: number)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local profile = NamedProfile(name)
	local looped = SOURCES[profile[1]].Loop ~= nil
	local range = RangeOf(profile) * loudness
	local distance = (camera.CFrame.Position - position).Magnitude
	if distance > range then return end
	local far, reach = Carry(distance, range)
	local volume = VolumeFor(profile) * math.clamp(loudness, 0.3, 1.5)
	local travel = math.min(distance / SOUND_SPEED, MAX_TRAVEL)
	if os.clock() - farRing >= TAIL_FULL then
		farRing = os.clock()
		task.delay(travel, Ring, profile, volume, distance, reach, range, far, Indoors(camera.CFrame.Position))
	end
	if looped then
		local bursts = farBursts[name] or {}
		farBursts[name] = bursts
		local burst, idle
		for _, b in bursts do
			if not b.Play.Firing then idle = b
			elseif (b.Spot.WorldPosition - position).Magnitude < BURST_REACH then burst = b end
		end
		burst = burst or idle
		if not burst then
			local spot = Instance.new("Attachment")
			spot.Name = "FarBurst"
			spot.Parent = terrain
			local sound = GunSounds.Make(profile)
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.Parent = spot
			burst = { Spot = spot, Sound = sound, Play = Burst(sound, profile) }
			table.insert(bursts, burst)
		end
		burst.Spot.WorldPosition = position
		burst.Sound.Volume = volume
		burst.Sound.RollOffMinDistance, burst.Sound.RollOffMaxDistance = reach, range
		Dull(Air(burst.Sound), far)
		task.delay(travel, burst.Play.Shot, HOLD_OTHER)
		return
	end
	if farShots >= MAX_FAR then return end
	farShots += 1
	local spot = Instance.new("Attachment")
	spot.Name = "FarShot"
	spot.Parent = terrain
	spot.WorldPosition = position
	local sound = GunSounds.Make(profile)
	sound.Volume = volume * (0.94 + math.random() * 0.1)
	sound.PlaybackSpeed *= 0.985 + math.random() * 0.03
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance, sound.RollOffMaxDistance = reach, range
	Dull(Air(sound), far)
	sound.Parent = spot
	task.delay(travel, function()
		sound.TimePosition = sound.PlaybackRegion.Min
		sound:Play()
	end)
	task.delay(travel + (sound.PlaybackRegion.Max - sound.PlaybackRegion.Min) / sound.PlaybackSpeed + 0.05, function()
		farShots -= 1
		spot:Destroy()
	end)
end


function GunSounds.Ids()
	local ids = {}
	for _, source in SOURCES do
		table.insert(ids, source.Id)
		if source.End then table.insert(ids, source.End.Id) end
	end
	for _, thump in THUMPS do table.insert(ids, thump.Id) end
	for _, id in OwnGun.Ids() do table.insert(ids, id) end
	return ids
end


function GunSounds.WatchOthers()
	local localPlayer = Players.LocalPlayer
	local watched = {}
	local function Watch(tool: Instance)
		if watched[tool] or not tool:IsA("Tool") then return end
		local last = tool:GetAttribute("ShotCount") or 0
		watched[tool] = tool:GetAttributeChangedSignal("ShotCount"):Connect(function()
			local count = tool:GetAttribute("ShotCount") or 0
			local holder = tool.Parent and Players:GetPlayerFromCharacter(tool.Parent)

			if localPlayer:GetAttribute("Replaying") and (holder or tool:GetAttribute("Gunner")) then last = count return end
			if count > last and holder ~= localPlayer and tool:GetAttribute("Gunner") ~= localPlayer.UserId then

				for _ = 1, math.min(count - last, 4) do GunSounds.PlayShot(tool, true) end
			end
			last = count
		end)
	end
	for _, tool in CollectionService:GetTagged("Gun") do Watch(tool) end
	CollectionService:GetInstanceAddedSignal("Gun"):Connect(Watch)

	CollectionService:GetInstanceRemovedSignal("Gun"):Connect(function(tool)
		if watched[tool] then watched[tool]:Disconnect(); watched[tool] = nil end
	end)
end

return GunSounds
