--!strict



local SoundService = game:GetService("SoundService")

local Plan = require(script.Parent.Plan)

local Sounds = {}
Sounds.__index = Sounds

local GROWL, BURN = 9112775181, 9112906396
local THUNDER = { 9120016488, 9120017047 }
local STEP, MOAN, CRACK = 9114222256, 9114628620, 9113219397
Sounds.Ids = { GROWL, BURN, THUNDER[1], THUNDER[2], STEP, MOAN, CRACK }
local INDOORS = 0.4
local FIRE_HEARD = 60

function Sounds.new(parent: Instance)
	local self = setmetatable({ Roof = 1, Since = 0, Bursts = {} :: { [string]: Sound } }, Sounds)
	self.Group = Instance.new("SoundGroup")
	self.Group.Name, self.Group.Volume, self.Group.Parent = "HellFX", 1, SoundService
	self.Folder = Instance.new("Folder")
	self.Folder.Name, self.Folder.Parent = "HellSounds", SoundService
	local function Sound(name: string, id: number, speed: number, looped: boolean, on: Instance): Sound
		local sound = Instance.new("Sound")
		sound.Name, sound.SoundId, sound.PlaybackSpeed, sound.Looped = name, "rbxassetid://" .. id, speed, looped
		sound.Volume, sound.SoundGroup, sound.Parent = 0, self.Group, on
		return sound
	end
	self.Growl = Sound("Growl", GROWL, 0.55, true, self.Folder)
	self.Quake = Sound("Quake", GROWL, 0.9, true, self.Folder)
	for i, id in THUNDER do self.Bursts["Thunder" .. i] = Sound("Thunder" .. i, id, 0.72, false, self.Folder) end
	self.Bursts.Step = Sound("Step", STEP, 0.6, false, self.Folder)
	self.Bursts.Moan = Sound("Moan", MOAN, 0.32, false, self.Folder)
	self.Bursts.Crack = Sound("Crack", CRACK, 0.8, false, self.Folder)
	self.Spot = Instance.new("Attachment")
	self.Spot.Name, self.Spot.Parent = "Fire", parent
	self.Fire = Sound("Fire", BURN, 0.95, true, self.Spot)
	self.Fire.RollOffMode, self.Fire.RollOffMinDistance, self.Fire.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 7, FIRE_HEARD
	self.Growl.Playing = true
	return self
end

local function Run(sound: Sound, on: boolean)
	if sound.Playing ~= on then sound.Playing = on end
end


local function Burst(self: any, name: string, volume: number, skip: number)
	local sound = self.Bursts[name]
	sound.Volume = volume * self.Roof
	sound:Play()
	if skip > 0 then sound.TimePosition = skip end
end


function Sounds.Step(self: any, t: number, dt: number, eye: Vector3, fire: Vector3?, open: boolean, flash: Plan.Flash?)
	self.Since += dt
	if self.Since < 0.1 then return end
	local passed = self.Since
	self.Since = 0
	self.Roof += ((if open then 1 else INDOORS) - self.Roof) * math.min(passed * 2, 1)
	self.Growl.Volume = 0.22 * self.Roof * (0.7 + 0.3 * Plan.Gust(t))

	local quake = Plan.Quake(t)
	Run(self.Quake, quake > 0.01)
	self.Quake.Volume = 0.9 * quake * (0.4 + 0.6 * self.Roof)
	if quake > 0.25 and self.Cracked ~= Plan.QuakeAt(t) then
		self.Cracked = Plan.QuakeAt(t)
		Burst(self, "Crack", 0.5, 0.4)
	end

	local near = fire ~= nil and (fire - eye).Magnitude < FIRE_HEARD
	if near and fire then self.Spot.WorldPosition = fire end
	self.Fire.Volume += ((if near then 0.55 else 0) - self.Fire.Volume) * math.min(passed * 3, 1)
	Run(self.Fire, near or self.Fire.Volume > 0.02)


	if flash and self.Heard ~= flash.Index then self.Heard, self.Due = flash.Index, { At = flash.Began + 1.2 + flash.Far / 190, Far = flash.Far, Which = 1 + flash.Index % 2 } end
	local due = self.Due
	if due and t >= due.At then
		self.Due = nil
		if t - due.At < 2 then Burst(self, "Thunder" .. due.Which, 0.55 - 0.3 * due.Far / 580, 0.3) end
	end

	local giant = Plan.Giant(t)
	local far = math.clamp(1 - (giant.At - eye).Magnitude / 2600, 0, 1)
	if giant.Steps >= 0 and giant.Steps ~= self.Trod and giant.Since >= Plan.FOOT and giant.Since < Plan.FOOT + 0.5 then
		self.Trod = giant.Steps
		Burst(self, "Step", 0.15 + 0.6 * far, 2.9)
	elseif giant.Look > 0.5 and not self.Moaned then
		self.Moaned = true
		Burst(self, "Moan", 0.35 + 0.5 * far, 0)
	elseif giant.Look == 0 then
		self.Moaned = false
	end
end

function Sounds.Quiet(self: any)
	for _, sound in self.Bursts do sound:Stop() end
	for _, sound in { self.Growl, self.Quake, self.Fire } do sound.Volume = 0 end
end

function Sounds.Destroy(self: any)
	self.Folder:Destroy()
	self.Group:Destroy()
	self.Spot:Destroy()
end

return Sounds
