

local fs = require("./gamefiles")
local luau = require("@lune/luau")

local now = 100
local made: { any } = {}
local waiting: { any } = {}
local loaded = true
local function Node(class: string, props)
	local node: any = { Class = class, Volume = 1, IsReady = loaded, Plays = {} }
	for k, v in props or {} do node[k] = v end
	function node:Play(at) table.insert(self.Plays, { At = at, From = self.PlaybackRegion.Min, To = self.PlaybackRegion.Max, Volume = self.Volume, Speed = self.PlaybackSpeed }) end
	function node:Stop() end
	function node:Destroy() self.Gone = true end
	table.insert(made, node)
	return node
end
local woken = 0
local modules = {
	GunEcho = { Node = Node, Wire = function() return Node("Wire") end, Bus = function() return Node("AudioLimiter") end, Join = function() end, Wake = function() woken += 1 end },
	MusicSound = { Level = function() return 0 end },
	Waveform = { Read = function(_, from) return from + 0.01, 0.5 end },
}
local Range = { new = function(min, max) return { Min = min, Max = max } end }
local OwnGun = luau.load(fs.readFile("src/ReplicatedStorage/Client/OwnGun.luau"), { debugName = "OwnGun", environment = {
	script = { Parent = { WaitForChild = function(_, name) return name end } },
	require = function(name) return modules[name] end,
	game = { GetService = function(_, name)
		if name == "SoundService" then return { GetMixerTime = function() return now end } end
		return { Create = function() return { Play = function() end, Cancel = function() end } end }
	end },
	os = { clock = function() return now end }, NumberRange = Range, TweenInfo = { new = function() end },
	Enum = { EasingStyle = {}, EasingDirection = {} },
	task = { spawn = function(f) f() end, delay = function(after, f) table.insert(waiting, { At = now + after, Do = f }) end },
} })()

local function Near(a: number, b: number): boolean return math.abs(a - b) < 1e-6 end

local function Heard(): { any }
	local list = {}
	for _, node in made do
		for _, play in node.Plays do play.Asset = node.Asset; table.insert(list, play) end
		table.clear(node.Plays)
	end
	table.sort(list, function(a, b) return a.At < b.At end)
	return list
end
local function One(class: string) for _, node in made do if node.Class == class then return node end end return nil end

local function Gun(id, more)
	local gun = { Id = id, From = 0.04, To = 1.6, Peak = 0.8, Speed = 1, Dense = 0.4, Loudness = 0.25, Decibels = 160, KickSpeed = 1, Big = false, Shotgun = false }
	for k, v in more or {} do gun[k] = v end
	return gun
end
local function Shot(more)
	local shot = { Pitch = 1, Volume = 1, Heard = 1, High = 0, Mid = 0, Rapid = false, Thin = 0 }
	for k, v in more or {} do shot[k] = v end
	return shot
end
local short, long = "rbxassetid://" .. OwnGun.Kicks.Short.Id, "rbxassetid://" .. OwnGun.Kicks.Long.Id

local pistol = Gun(1)
assert(not OwnGun.Fire(pistol, Shot()), "not drawn yet: the old way")
OwnGun.Ready(pistol)
assert(OwnGun.Fire(pistol, Shot()), "loaded")
assert(woken > 0, "the effects are woken first")
local shot = Heard()
assert(#shot == 2, "a shot and a kick")
assert(Near(shot[1].At, shot[2].At) and shot[1].At > now, "at the same moment, a little ahead")
for _, part in shot do
	local kick = part.Asset == short
	assert(Near(part.From, if kick then 0.01 else 0.05), "from where the sound begins")
	assert(Near(part.Volume, if kick then 2 else 1 / 0.8), "both brought up to full scale")
end
assert(One("AudioDistortion").Level == 0.5)


OwnGun.Fire(pistol, Shot({ Rapid = true }))
for _, part in Heard() do if part.Asset == short then assert(part.To - part.From < 0.16, "a short kick") end end


local shotgun = Gun(2, { Shotgun = true, Big = true })
OwnGun.Ready(shotgun)
OwnGun.Fire(shotgun, Shot())
assert(One("AudioDistortion").Level == 0.8)
local found = false
for _, part in Heard() do found = found or part.Asset == long end
assert(found, "the long kick")


assert(OwnGun.KickLevel(Gun(3, { Decibels = 140 })) < 0.15 and OwnGun.KickLevel(Gun(4, { Dense = 0.7 })) == 1.5)


now += 1 OwnGun.Ready(Gun(3))
now += 1 OwnGun.Ready(Gun(4))
assert(not OwnGun.Fire(pistol, Shot()) and OwnGun.Fire(shotgun, Shot()), "the oldest went")


loaded = false
now += 1 OwnGun.Ready(Gun(5))
Heard()
assert(not OwnGun.Fire(Gun(5), Shot()) and #Heard() == 0)

loaded = true
for _, node in made do node.IsReady = true end
for _, node in made do
	if node.Asset ~= short then continue end
	node.IsReady = false
	assert(not OwnGun.Fire(Gun(5), Shot()) and #Heard() == 0, "nor with one part missing")
	node.IsReady = true
end


local slow = Gun(6, { Speed = 1.1 })
for _, gun in { shotgun, slow } do
	now += 1 OwnGun.Ready(gun)
	Heard()
	table.clear(waiting)
	assert(OwnGun.Fire(gun, Shot()))
	local parts = Heard()
	assert(#parts == 2 and Near(parts[1].At, parts[2].At), "a second bang")
	for _, part in parts do
		if part.Asset == "rbxassetid://" .. gun.Id then assert(Near(part.From, 0.05) and Near(part.To, gun.To), "in one piece") end
	end
	for _, later in table.clone(waiting) do later.Do() end
	assert(#Heard() == 0, "something played later on")
end


assert(OwnGun.Thin(35, 100) == 0 and OwnGun.Thin(10, 100) == 0 and OwnGun.Thin(5, 100) == 0.5 and OwnGun.Thin(0, 17) == 1)
assert(OwnGun.Thin(0, 5) == 0)
Heard()
OwnGun.Fire(slow, Shot({ Thin = 1 }))
for _, part in Heard() do if part.Asset == short then assert(part.Volume < 1, "less kick") end end
assert(Near(One("AudioDistortion").Level, 0.35) and One("AudioEqualizer").HighGain == 5)


local pump = Gun(7, { Action = "Pump", Shotgun = true })
now += 1 OwnGun.Ready(pump)
for _, kept in { true, false } do
	Heard()
	table.clear(waiting)
	OwnGun.Work(pump, 0.8, function() return kept end)
	assert(#waiting == 2 and Near(waiting[1].At - now, 0.48) and Near(waiting[2].At - now, 0.68))
	for _, later in table.clone(waiting) do later.Do() end
	assert(#Heard() == if kept then 2 else 0)
end


local Waveform = luau.load(fs.readFile("src/ReplicatedStorage/Client/Waveform.luau"), { debugName = "Waveform", environment = { NumberRange = Range } })()
local wave = table.create(4000, 0.01)
wave[200] = 0.4
wave[1590], wave[1601], wave[1610] = 0.2, -0.6, 0.9
local starts, peak = Waveform.Read({ IsReady = true, GetWaveformAsync = function() return wave end }, 0.5, 0.75)
assert(peak == 0.9 and Near(starts, 0.5 + 1589 / 16000 - 0.0005))
assert(Waveform.Read({ IsReady = true, GetWaveformAsync = function() return {} end }, 0, 1) == nil, "a file that can't be read")

print("own gun: all right")
