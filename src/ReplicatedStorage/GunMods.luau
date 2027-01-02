



local GunMods = {}

export type Mod = { Id: string, Slot: string, Name: string, Blurb: string, Share: number, Least: number?, Weight: number?, AimSpeed: number?, BlackMarket: boolean?, Apply: (any) -> () }


GunMods.Defaults = { RecoilGrowth = 0.05, Loudness = 1, BulletSpeed = 1000, MaxRange = 500, ReloadTime = 1.6, SpreadAngle = 1.5, MagSize = 10 }

local function Scale(pair, factor)
	return { math.round(pair[1] * factor), math.round(pair[2] * factor) }
end
local function Get(s, key) return s[key] or GunMods.Defaults[key] end
local Cap
local function Mul(s, key, factor) s[key] = Get(s, key) * factor end
local function Damage(s, factor)
	for _, key in { "TorsoDamage", "HeadDamage", "LimbDamage" } do
		if s[key] then s[key] = Scale(s[key], factor) end
	end
end
local function Recoil(s, factor)
	local r = s.BaseCameraRecoil
	if r then
		s.BaseCameraRecoil = { CameraRecoilUp = Scale(r.CameraRecoilUp, factor), CameraRecoilRight = Scale(r.CameraRecoilRight, factor) }
	end
end

local function Bloom(s, factor)
	local spread = Get(s, "SpreadAngle")
	local base = math.min(spread, 0.6)
	s.SpreadPerShot = (s.SpreadPerShot or (spread - base) / 4 + 0.05) * factor
end
local function FireRate(s, factor, modes)
	if not s.FireRates then return end
	local rates = table.clone(s.FireRates)
	for mode, rpm in rates do
		if not modes or modes[mode] then rates[mode] = math.round(rpm * factor) end
	end
	s.FireRates = rates
end

GunMods.HALF_QUIET = 0.8


GunMods.Slots = {
	{ Id = "Muzzle", Name = "Muzzle" },
	{ Id = "Barrel", Name = "Barrel" },
	{ Id = "Optic", Name = "Optic" },
	{ Id = "Magazine", Name = "Magazine" },
	{ Id = "Magwell", Name = "Magwell" },
	{ Id = "Grip", Name = "Grip" },
	{ Id = "Trigger", Name = "Trigger" },
	{ Id = "Ammo", Name = "Rounds" },
	{ Id = "Rail", Name = "Laser / light" },
	{ Id = "Finish", Name = "Finish" },
}


GunMods.List = {
	{ Id = "Compensator", Slot = "Muzzle", Name = "Compensator", Blurb = "Less kick, a bit louder", Share = 0.2, Apply = function(s)
		Recoil(s, 0.75); Mul(s, "Loudness", 1.1)
	end },
	{ Id = "MuzzleBrake", Slot = "Muzzle", Name = "Muzzle brake", Blurb = "Much less kick, very loud", Share = 0.25, Apply = function(s)
		Recoil(s, 0.65); Mul(s, "Loudness", 1.25)
	end },
	{ Id = "FlashHider", Slot = "Muzzle", Name = "Flash hider", Blurb = "Steadier in long strings", Share = 0.12, Apply = function(s)
		Recoil(s, 0.9); Bloom(s, 0.9)
	end },
	{ Id = "Suppressor", Slot = "Muzzle", Name = "Suppressor", Blurb = "Silent with subsonic rounds. Wears the gun", Share = 0.25, Apply = function(s)
		Mul(s, "Loudness", GunMods.HALF_QUIET); Mul(s, "MaxRange", 0.9); Mul(s, "BulletSpeed", 0.92)
	end },

	{ Id = "MatchBarrel", Slot = "Barrel", Name = "Match barrel", Blurb = "More damage and range", Share = 0.3, Apply = function(s)
		Damage(s, 1.12); Mul(s, "MaxRange", 1.25); Mul(s, "BulletSpeed", 1.1)
	end },
	{ Id = "LongBarrel", Slot = "Barrel", Name = "Long barrel", Blurb = "Faster bullets, tighter, more range", Share = 0.25, Apply = function(s)
		Mul(s, "BulletSpeed", 1.2); Mul(s, "MaxRange", 1.35); Mul(s, "SpreadAngle", 0.85)
	end },


	{ Id = "TitaniumBarrel", Slot = "Barrel", Name = "Titanium barrel", Blurb = "Takes incendiary and explosive. Heavier",
		Share = 0.6, Weight = 0.6, Apply = function(s)
		Recoil(s, 1.15); s.FirstShotKick = 1.5
	end },
	{ Id = "HeavyBarrel", Slot = "Barrel", Name = "Heavy barrel", Blurb = "Stays on target when spraying", Share = 0.3, Apply = function(s)
		Mul(s, "RecoilGrowth", 0.7); Bloom(s, 0.8); Damage(s, 1.05)
	end },

	{ Id = "RedDot", Slot = "Optic", Name = "Red dot sight", Blurb = "2x zoom, tighter spread", Share = 0.2, Apply = function(s)
		Mul(s, "SpreadAngle", 0.75)
	end },
	{ Id = "Holo", Slot = "Optic", Name = "Holo sight", Blurb = "2.5x zoom, steadier spread", Share = 0.25, Apply = function(s)
		Mul(s, "SpreadAngle", 0.8); Bloom(s, 0.85)
	end },
	{ Id = "Scope", Slot = "Optic", Name = "4x scope", Blurb = "Very tight first shots, less drop", Share = 0.35, Apply = function(s)
		Mul(s, "SpreadAngle", 0.6); Bloom(s, 1.1); s.Sighted = 1.4
	end },


	{ Id = "ExtendedMag", Slot = "Magazine", Name = "Extended mag", Blurb = "Half as many again, a bit heavier", Share = 0.15, Apply = function(s)
		s.MagSize = math.ceil(Get(s, "MagSize") * 1.5)
	end },
	{ Id = "DrumMag", Slot = "Magazine", Name = "Drum mag", Blurb = "Twice the rounds, heavy", Share = 0.4, Least = 750, Apply = function(s)
		s.MagSize = math.ceil(Get(s, "MagSize") * 2.2)
	end },

	{ Id = "QuickMag", Slot = "Magwell", Name = "Mag release kit", Blurb = "Faster reloads", Share = 0.15, Apply = function(s)
		Mul(s, "ReloadTime", 0.75)
	end },
	{ Id = "FlaredMagwell", Slot = "Magwell", Name = "Flared magwell", Blurb = "Slightly faster reloads", Share = 0.1, Apply = function(s)
		Mul(s, "ReloadTime", 0.87)
	end },

	{ Id = "VerticalGrip", Slot = "Grip", Name = "Vertical grip", Blurb = "Kick doesn't build up as much", Share = 0.15, Apply = function(s)
		Mul(s, "RecoilGrowth", 0.65); Recoil(s, 0.9)
	end },
	{ Id = "AngledGrip", Slot = "Grip", Name = "Angled grip", Blurb = "Less kick, steadier spread", Share = 0.15, Apply = function(s)
		Recoil(s, 0.85); Bloom(s, 0.85)
	end },


	{ Id = "StippledGrip", Slot = "Grip", Pistol = true, Name = "Stippled grip", Blurb = "Less kick", Share = 0.12, Apply = function(s)
		Recoil(s, 0.88)
	end },
	{ Id = "RubberGrip", Slot = "Grip", Pistol = true, Name = "Rubber grip", Blurb = "Kick doesn't build up as much", Share = 0.15, Apply = function(s)
		Mul(s, "RecoilGrowth", 0.7); Bloom(s, 0.92)
	end },
	{ Id = "WalnutGrip", Slot = "Grip", Pistol = true, Name = "Walnut grip", Blurb = "Tighter first shots, quicker to aim", Share = 0.25, Apply = function(s)
		Mul(s, "SpreadAngle", 0.9); Recoil(s, 0.95)
	end },

	{ Id = "MatchTrigger", Slot = "Trigger", Name = "Match trigger", Blurb = "Crisper single shots", Share = 0.15, Apply = function(s)
		Mul(s, "SpreadAngle", 0.9); FireRate(s, 1.1, { Semi = true })
	end },
	{ Id = "LightSpring", Slot = "Trigger", Name = "Light spring", Blurb = "Fires faster, kick builds up", Share = 0.2, Apply = function(s)
		FireRate(s, 1.12); Mul(s, "RecoilGrowth", 1.15)
	end },


	{ Id = "Switch", Slot = "Trigger", Name = "Auto switch", Blurb = "Full auto. Very hard to control", Share = 0.6, Least = 12000, BlackMarket = true, Apply = function(s)
		local modes = table.clone(s.FireModes or { Semi = true })
		modes.Auto, modes.ChangeFiremode = true, true
		s.FireModes = modes
		local order = table.clone(s.FireModeOrder or { "Semi" })
		if not table.find(order, "Auto") then table.insert(order, "Auto") end
		s.FireModeOrder = order
		local rates = table.clone(s.FireRates or {})
		rates.Auto = math.max(1000, (rates.Semi or 400) * 2)
		s.FireRates = rates
		Mul(s, "RecoilGrowth", 1.8); Bloom(s, 1.5)
	end },

	{ Id = "HollowPoints", Slot = "Ammo", Name = "Hollow points", Blurb = "Hit harder up close", Share = 0.15, Apply = function(s)
		Damage(s, 1.12); Mul(s, "MaxRange", 0.8); Mul(s, "BulletSpeed", 0.9)
	end },
	{ Id = "PlusP", Slot = "Ammo", Name = "+P rounds", Blurb = "Hotter load, more kick", Share = 0.15, Apply = function(s)
		Damage(s, 1.08); Mul(s, "BulletSpeed", 1.15); Recoil(s, 1.15)
	end },


	{ Id = "Birdshot", Slot = "Ammo", Name = "Birdshot", Blurb = "Wide and weak", Share = 0.15, Apply = function(s)
		local pellets = s.Pellets or 8
		s.Pellets = pellets * 2
		Damage(s, 0.3); Mul(s, "SpreadAngle", 1.4); Mul(s, "MaxRange", 0.55); Recoil(s, 0.8)
		s.Light = 0.6
	end },



	{ Id = "RedLaser", Slot = "Rail", Name = "Laser", Blurb = "Tighter from the hip", Share = 0.15, Apply = function(s)
		Mul(s, "SpreadAngle", 0.9)
	end },
	{ Id = "IRLaser", Slot = "Rail", Name = "IR laser", Blurb = "Only shows through night vision", Share = 0.3, Apply = function(s)
		Mul(s, "SpreadAngle", 0.9)
	end },
	{ Id = "Flashlight", Slot = "Rail", Name = "Flashlight", Blurb = "Light on the gun", Share = 0.08, Apply = function() end },
	{ Id = "WeaponLight", Slot = "Rail", Name = "Weapon light", Blurb = "Brighter light", Share = 0.14, Apply = function() end },

	{ Id = "FinishTan", Slot = "Finish", Name = "Desert tan", Blurb = "Looks only", Share = 0.05, Apply = function() end },
	{ Id = "FinishOlive", Slot = "Finish", Name = "Olive drab", Blurb = "Looks only", Share = 0.05, Apply = function() end },
	{ Id = "FinishTungsten", Slot = "Finish", Name = "Tungsten grey", Blurb = "Looks only", Share = 0.15, Apply = function() end },
	{ Id = "FinishChrome", Slot = "Finish", Name = "Chrome", Blurb = "Looks only", Share = 0.6, Apply = function() end },
	{ Id = "FinishGold", Slot = "Finish", Name = "Gold", Blurb = "Looks only", Share = 2, Apply = function() end },
	{ Id = "Slugs", Slot = "Ammo", Name = "Slugs", Blurb = "One heavy slug. More kick", Share = 0.2, Apply = function(s)
		local pellets = s.Pellets or 8
		s.Pellets = 1
		Damage(s, pellets * 0.75); Mul(s, "SpreadAngle", 0.3); Mul(s, "MaxRange", 1.6); Recoil(s, 1.25)
	end },
}



GunMods.Levels = {
	StippledGrip = 6, RubberGrip = 13, WalnutGrip = 24,
	VerticalGrip = 4, FlashHider = 5, FlaredMagwell = 6, RedDot = 8, ExtendedMag = 10, Compensator = 11,
	AngledGrip = 14, MatchTrigger = 16, Holo = 18, LongBarrel = 20, QuickMag = 22, MatchBarrel = 25,
	HollowPoints = 25, MuzzleBrake = 30, Suppressor = 35, PlusP = 35, HeavyBarrel = 40, Scope = 45,
	DrumMag = 50, LightSpring = 55, Switch = 45, TitaniumBarrel = 30, Birdshot = 6, Slugs = 20,
	Flashlight = 3, RedLaser = 7, WeaponLight = 15, IRLaser = 32,
	FinishTan = 5, FinishOlive = 5, FinishTungsten = 12, FinishChrome = 28, FinishGold = 45,
}
function GunMods.Level(id: string): number
	return GunMods.Levels[id] or 0
end


local PART_WEIGHT = {
	Compensator = 0.15, MuzzleBrake = 0.2, FlashHider = 0.1, Suppressor = 0.35,
	MatchBarrel = 0.1, LongBarrel = 0.3, HeavyBarrel = 0.5,
	RedDot = 0.1, Holo = 0.15, Scope = 0.45, ExtendedMag = 0.15, DrumMag = 0.6,
	QuickMag = 0.05, FlaredMagwell = 0.05, VerticalGrip = 0.2, AngledGrip = 0.15, StippledGrip = 0.02, RubberGrip = 0.08, WalnutGrip = 0.06, Switch = 0.05,
	RedLaser = 0.1, IRLaser = 0.15, Flashlight = 0.1, WeaponLight = 0.12,
}
local AIM_SPEED = { WalnutGrip = 1.06, RubberGrip = 0.98, VerticalGrip = 0.95, AngledGrip = 0.96, Scope = 0.9, HeavyBarrel = 0.95, LongBarrel = 0.97 }
GunMods.ById = {}
GunMods.BySlot = {}
for order, mod in GunMods.List do
	mod.Order = order
	mod.Weight = mod.Weight or PART_WEIGHT[mod.Id]
	mod.AimSpeed = mod.AimSpeed or AIM_SPEED[mod.Id]
	GunMods.ById[mod.Id] = mod
	GunMods.BySlot[mod.Slot] = GunMods.BySlot[mod.Slot] or {}
	table.insert(GunMods.BySlot[mod.Slot], mod)
end

local MIN_PRICE = 250


local SCRAP_BUILT = { ["Scrap Pistol"] = true }


function GunMods.Fitted(tool: Instance): { [string]: boolean }
	local fitted, slots = {}, {}
	local text = tool:GetAttribute("Mods")
	if SCRAP_BUILT[(tool:GetAttribute("SaveId") or tool.Name)] then return fitted end
	if type(text) == "string" then
		for id in string.gmatch(text, "[^,]+") do
			local mod = GunMods.ById[id]
			if mod and not slots[mod.Slot] then
				fitted[id] = true
				slots[mod.Slot] = id
			end
		end
	end
	return fitted
end

local kits = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: { [Instance]: { Text: any, Name: string, Fitted: { [string]: boolean } } }
function GunMods.Kit(tool: Instance): { [string]: boolean }
	local text, name, kit = tool:GetAttribute("Mods"), tool:GetAttribute("SaveId") or tool.Name, kits[tool]
	if not kit or kit.Text ~= text or kit.Name ~= name then
		kit = { Text = text, Name = name, Fitted = table.freeze(GunMods.Fitted(tool)) }
		kits[tool] = kit
	end
	return kit.Fitted
end


function GunMods.LaserTone(tool: Instance): (number, number)
	local hue, strength = tool:GetAttribute("LaserHue"), tool:GetAttribute("LaserStrength")
	return if type(hue) == "number" then hue else 0, if type(strength) == "number" then strength else 0.85
end


function GunMods.FittedBySlot(tool: Instance): { [string]: string }
	local bySlot = {}
	for id in GunMods.Kit(tool) do bySlot[GunMods.ById[id].Slot] = id end
	return bySlot
end


function GunMods.Join(fitted: { [string]: boolean }): string
	local ids = {}
	for _, mod in GunMods.List do
		if fitted[mod.Id] then table.insert(ids, mod.Id) end
	end
	return table.concat(ids, ",")
end

local function IsPistol(tool: Instance): boolean
	return tool:GetAttribute("Category") == "Pistol"
end





function GunMods.Allowed(tool: Instance, id: string): boolean
	local name = tool:GetAttribute("SaveId") or tool.Name
	local mod = GunMods.ById[id]
	if not mod or SCRAP_BUILT[name] then return false end
	local category = tool:GetAttribute("Category")
	local heavy = category == "Shotgun" or name == "Minigun" or name == "M249" or name == "M240" or name == "MG42"
	if name == "Flare Gun" and (mod.Slot == "Muzzle" or mod.Slot == "Optic" or mod.Slot == "Magazine") then return false end


	if id == "Suppressor" then
		return not heavy and not tool:HasTag("Suppressed") and not tool:GetAttribute("MuzzleBrake")
	end

	if mod.Slot == "Optic" and (tool:GetAttribute("BuiltInOptic") or tool:GetAttribute("LeverAction") or name == "Minigun") then
		return false
	end
	if mod.Slot == "Magazine" then


		local fixed = name == "M1 Garand" or name == "Remington 700" or name == "BFG-50" or name == "S&W 500" or name == "P90" or tool:GetAttribute("TubeFed") == true
		return not heavy and not fixed and not string.find(name, "Magazine", 1, true)
	end
	if mod.Slot == "Grip" and tool:GetAttribute("OwnGrip") then return false end

	if mod.Pistol then return IsPistol(tool) and name ~= "Flare Gun" and name ~= "S&W 500" end
	if mod.Slot == "Grip" or id == "Scope" then return not IsPistol(tool) end
	if id == "Switch" then return IsPistol(tool) and name ~= "S&W 500" end
	if mod.Slot == "Magwell" then return name ~= "Minigun" end
	if id == "TitaniumBarrel" then return GunMods.TakesTitanium(tool) end
	if id == "Birdshot" or id == "Slugs" then return category == "Shotgun" end
	if mod.Slot == "Rail" then return name ~= "Flare Gun" and name ~= "Minigun" end
	return true
end


GunMods.TITANIUM_QUALITY = 0.35
function GunMods.TakesTitanium(tool: Instance): boolean
	local AmmoTypes = require(script.Parent:WaitForChild("AmmoTypes"))
	return AmmoTypes.Of(tool) == "Rifle" and GunMods.Quality(tool) >= GunMods.TITANIUM_QUALITY
end


function GunMods.AimSpeed(tool: Instance): number
	local speed = 1
	for id in GunMods.Kit(tool) do speed *= GunMods.ById[id].AimSpeed or 1 end
	return math.max(speed, 0.8)
end


function GunMods.ExtraWeight(tool: Instance): number
	local kg = 0
	for id in GunMods.Kit(tool) do kg += GunMods.ById[id].Weight or 0 end
	return kg
end

function GunMods.Price(gunPrice: number, id: string): number
	local mod = GunMods.ById[id]
	return math.max(mod.Least or MIN_PRICE, math.round(gunPrice * mod.Share / 50) * 50)
end






local quality = {}
local function Quality(tool: Instance): number
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	if SCRAP_BUILT[base] then return 0 end
	if quality[base] then return quality[base] end
	local ok, prices = pcall(function()
		return require(game:GetService("ReplicatedStorage").Prices.Weapons.Guns.Prices)
	end)
	local weapons = game:GetService("ReplicatedStorage"):FindFirstChild("Tools")
	weapons = weapons and weapons:FindFirstChild("Weapons")
	if not (ok and weapons) then return 0.5 end
	local notSold = require(game:GetService("ReplicatedStorage").Prices.Weapons.Guns.NotSold)
	local cheapest = {}
	for _, gun in weapons:GetChildren() do
		local id = gun:GetAttribute("SaveId") or gun.Name
		local price = if notSold[id] then nil else prices[id] or prices[gun.Name]
		if price then
			local name = string.match((gun:GetAttribute("SaveId") or gun.Name) .. " - ", "^(.-) %- ")
			if not cheapest[name] or price < cheapest[name][1] then cheapest[name] = { price, gun:GetAttribute("Hold") == "Rifle" } end
		end
	end
	local mine = cheapest[base]
	local below, total = 0, 0
	for _, other in if mine then cheapest else {} do
		if other[2] == mine[2] then
			total += 1
			if other[1] < mine[1] then below += 1 end
		end
	end
	quality[base] = if total > 1 then below / (total - 1) else 0.5
	return quality[base]
end
GunMods.Quality = Quality


local CHEAP_SPREAD, DEAR_SPREAD = 1.45, 0.65
local CHEAP_RECOIL, DEAR_RECOIL = 1.4, 0.7
local CHEAP_GROWTH, DEAR_GROWTH = 1.3, 0.8
local function ByQuality(s, q: number)
	local function Lerp(a, b) return a + (b - a) * q end
	Mul(s, "SpreadAngle", Lerp(CHEAP_SPREAD, DEAR_SPREAD))
	Mul(s, "RecoilGrowth", Lerp(CHEAP_GROWTH, DEAR_GROWTH))
	Recoil(s, Lerp(CHEAP_RECOIL, DEAR_RECOIL))
	s.Quality = q
end





local FREE, CAP = 0.2, 0.38
local function Squeeze(gain: number): number
	if gain <= FREE then return gain end
	return FREE + (CAP - FREE) * math.tanh((gain - FREE) / (CAP - FREE))
end


local function Squeezed(stock: number, now: number, lower: boolean?): number
	if stock <= 0 or now <= 0 then return 1 end
	if lower then
		local gain = 1 - now / stock
		return if gain > FREE then (1 - Squeeze(gain)) * stock / now else 1
	end
	local gain = now / stock - 1
	return if gain > FREE then (1 + Squeeze(gain)) * stock / now else 1
end
local function DamageTotal(s)
	local t = s.TorsoDamage
	return if t then (t[1] + t[2]) / 2 * (s.Pellets or 1) else 0
end
local function RecoilSize(s)
	local r = s.BaseCameraRecoil
	return if r then math.abs(r.CameraRecoilUp[1]) + math.abs(r.CameraRecoilUp[2]) + math.abs(r.CameraRecoilRight[1]) + math.abs(r.CameraRecoilRight[2]) else 0
end
Cap = function(stock, s)
	local f = Squeezed(DamageTotal(stock), DamageTotal(s))
	if f < 1 then Damage(s, f) end
	for _, key in { "MaxRange", "BulletSpeed" } do
		local k = Squeezed(Get(stock, key), Get(s, key))
		if k < 1 then s[key] = Get(s, key) * k end
	end
	for _, key in { "SpreadAngle", "RecoilGrowth", "ReloadTime" } do
		local k = Squeezed(Get(stock, key), Get(s, key), true)
		if k > 1 then s[key] = Get(s, key) * k end
	end
	if stock.SpreadPerShot or s.SpreadPerShot then
		local spread = Get(stock, "SpreadAngle")
		local before = stock.SpreadPerShot or (spread - math.min(spread, 0.6)) / 4 + 0.05
		local k = Squeezed(before, s.SpreadPerShot or before, true)
		if k > 1 then s.SpreadPerShot = (s.SpreadPerShot or before) * k end
	end
	local r = Squeezed(RecoilSize(stock), RecoilSize(s), true)
	if r > 1 then Recoil(s, r) end
	if stock.FireRates and s.FireRates then
		local rates = table.clone(s.FireRates)
		for mode, rpm in rates do
			local before = stock.FireRates[mode]
			if before then rates[mode] = math.round(rpm * Squeezed(before, rpm)) end
		end
		s.FireRates = rates
	end
end



local USUAL_SPEED = { Rifle = 1050 }
local CHEAP_CARRY, DEAR_CARRY = 0.75, 1.25
local function Carry(s, tool: Instance): number
	local box = require(script.Parent:WaitForChild("AmmoTypes")).Of(tool)
	return (CHEAP_CARRY + (DEAR_CARRY - CHEAP_CARRY) * s.Quality) * math.clamp(Get(s, "BulletSpeed") / (USUAL_SPEED[box] or 600), 0.7, 1.5) * (s.Light or 1)
end

function GunMods.Settings(base, tool: Instance, fitted: { [string]: boolean }?)
	fitted = fitted or GunMods.Fitted(tool)
	local isGun = base.BaseCameraRecoil ~= nil
	local builtIn = tool:HasTag("Suppressed")
	if next(fitted) == nil and not isGun and not builtIn then return base end
	local settings = table.clone(base)
	if builtIn then Mul(settings, "Loudness", GunMods.HALF_QUIET) end
	if isGun then ByQuality(settings, Quality(tool)) end
	local stock = if isGun and next(fitted) then table.clone(settings) else nil
	for _, mod in GunMods.List do
		if fitted[mod.Id] then mod.Apply(settings) end
	end
	if stock then Cap(stock, settings) end
	if isGun then settings.Carry = Carry(settings, tool) end
	return settings
end


function GunMods.Loudness(tool: Instance): number
	return GunMods.Settings({ Loudness = 1 }, tool).Loudness or 1
end


function GunMods.IsSuppressed(tool: Instance): boolean
	return tool:HasTag("Suppressed") or GunMods.Kit(tool).Suppressor == true
end



GunMods.StatList = {
	{ Key = "Damage", Label = "Damage", Better = "higher", Format = "%d a shot" },
	{ Key = "FireRate", Label = "Fire rate", Better = "higher", Format = "%d rpm" },
	{ Key = "Range", Label = "Range", Better = "higher", Format = "%d studs" },
	{ Key = "BulletSpeed", Label = "Velocity", Better = "higher", Format = "%d studs/s" },
	{ Key = "Drop", Label = "Drop at 300", Better = "lower", Format = "%.1f studs" },
	{ Key = "Recoil", Label = "Recoil", Better = "lower", Format = "%.2f°" },
	{ Key = "RecoilGrowth", Label = "Recoil per shot", Better = "lower", Format = "+%.0f%%" },
	{ Key = "Spread", Label = "Spread", Better = "lower", Format = "%.2f°" },
	{ Key = "SpreadGrowth", Label = "Spread per shot", Better = "lower", Format = "+%.2f°" },
	{ Key = "Reload", Label = "Reload time", Better = "lower", Format = "%.2f s" },
	{ Key = "MagSize", Label = "Magazine size", Better = "higher", Format = "%d rounds" },
	{ Key = "Loudness", Label = "Loudness", Better = "lower", Format = "%.0f dB", Steps = true },
	{ Key = "Weight", Label = "Weight", Better = "lower", Format = "%.1f kg" },
}

function GunMods.Stats(s): { [string]: number }
	local function Avg(pair) return if pair then (pair[1] + pair[2]) / 2 else 0 end
	local rpm = 0
	for mode, rate in s.FireRates or {} do
		if not s.FireModes or s.FireModes[mode] then rpm = math.max(rpm, rate) end
	end
	local recoil = s.BaseCameraRecoil
	local spread = Get(s, "SpreadAngle")
	local base = math.min(spread, 0.6)
	return {
		Damage = Avg(s.TorsoDamage) * (s.Pellets or 1),
		FireRate = rpm,
		Range = Get(s, "MaxRange"),
		BulletSpeed = Get(s, "BulletSpeed"),
		Recoil = if recoil then Avg(recoil.CameraRecoilUp) / 1000 else 0,
		RecoilGrowth = Get(s, "RecoilGrowth") * 100,
		Spread = spread,
		SpreadGrowth = s.SpreadPerShot or (spread - base) / 4 + 0.05,
		Reload = Get(s, "ReloadTime"),
		MagSize = Get(s, "MagSize"),
		Loudness = Get(s, "Loudness") * 100,
	}
end




local baseCache = setmetatable({}, { __mode = "k" })
local forCache = setmetatable({}, { __mode = "k" })
function GunMods.Base(tool: Instance): any?
	local module = tool:FindFirstChild("Settings")
	if not module or not module:IsA("ModuleScript") then return nil end
	local cached = baseCache[module]
	if cached == nil then
		local ok, result = pcall(require, module)
		cached = if ok and type(result) == "table" then result else false
		baseCache[module] = cached
	end
	return cached or nil
end
function GunMods.For(tool: Instance): any?
	local base = GunMods.Base(tool)
	if not base then return nil end
	local key = tostring(tool:GetAttribute("Mods") or "")
	local entry = forCache[tool]
	if not entry or entry.Key ~= key then
		entry = { Key = key, Settings = GunMods.Settings(base, tool) }
		forCache[tool] = entry
	end
	return entry.Settings
end

return GunMods
