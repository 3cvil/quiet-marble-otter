







local HeavyArmour = require(script.Parent:WaitForChild("HeavyArmour"))

local MeleeConfig = {}

MeleeConfig.MAX_STAMINA = 200

local BREATH, SECOND_WIND = 4, 0.1
function MeleeConfig.Breathe(stamina: number, seconds: number): number
	local start = BREATH / SECOND_WIND
	return math.min(MeleeConfig.MAX_STAMINA, (stamina + start) * math.exp(SECOND_WIND * math.max(seconds, 0)) - start)
end

MeleeConfig.HEAVY_HOLD = 0.22
MeleeConfig.BASE_DELAY = 0.03
MeleeConfig.HURT_DELAY = 0.2



MeleeConfig.BLOCK_ARC = 140
MeleeConfig.BLOCK_LIGHT = 0.2
MeleeConfig.BLOCK_HEAVY = 0.5
MeleeConfig.BLOCK_COST = 1.2

MeleeConfig.CONCUSS = { Wood = 3, Metal = 3, Sledge = 4.5 }
MeleeConfig.BLOCK_SPEED = 0.6

MeleeConfig.Weapons = {
	Fists = {
		Style = "Punch", Range = 4.2, Arc = 70, MaxTargets = 1, Sound = "Fist",
		Light = { Damage = 7, Stamina = 8, Windup = 0.07, Strike = 0.1, Recover = 0.12 },
		Heavy = { Damage = 15, Stamina = 20, Charge = 0.45, Windup = 0.12, Strike = 0.12, Recover = 0.25 },
	},
	Knuckles = {
		Style = "Punch", Range = 4.2, Arc = 70, MaxTargets = 1, Sound = "Fist",
		Light = { Damage = 12, Stamina = 9, Windup = 0.07, Strike = 0.1, Recover = 0.13 },
		Heavy = { Damage = 24, Stamina = 23, Charge = 0.45, Windup = 0.12, Strike = 0.12, Recover = 0.27 },
	},
	Knife = {
		Style = "Stab", Range = 4.5, Arc = 50, MaxTargets = 1, Sound = "Blade",
		Light = { Damage = 17, Stamina = 10, Windup = 0.08, Strike = 0.1, Recover = 0.14 },
		Heavy = { Damage = 38, Stamina = 25, Charge = 0.5, Windup = 0.16, Strike = 0.12, Recover = 0.3 },
	},
	Machete = {
		Style = "Slash", Range = 5.5, Arc = 100, MaxTargets = 2, Sound = "Blade",
		Light = { Damage = 22, Stamina = 16, Windup = 0.13, Strike = 0.12, Recover = 0.2 },
		Heavy = { Damage = 44, Stamina = 35, Charge = 0.6, Windup = 0.2, Strike = 0.16, Recover = 0.36 },
	},
	Crowbar = {
		Style = "Club", Range = 5.5, Arc = 90, MaxTargets = 2, Sound = "Metal",
		Light = { Damage = 21, Stamina = 18, Windup = 0.14, Strike = 0.12, Recover = 0.2 },
		Heavy = { Damage = 42, Stamina = 38, Charge = 0.6, Windup = 0.22, Strike = 0.16, Recover = 0.38 },
	},
	Bat = {
		Style = "Bat", Range = 6.8, Arc = 110, MaxTargets = 2, Sound = "Wood",
		Light = { Damage = 24, Stamina = 21, Windup = 0.17, Strike = 0.15, Recover = 0.22 },
		Heavy = { Damage = 48, Stamina = 43, Charge = 0.7, Windup = 0.25, Strike = 0.17, Recover = 0.42 },
	},
	Sledgehammer = {
		Style = "Sledge", Range = 6, Arc = 70, MaxTargets = 2, Sound = "Sledge",
		Light = { Damage = 36, Stamina = 40, Windup = 0.32, Strike = 0.16, Recover = 0.42 },
		Heavy = { Damage = 75, Stamina = 75, Charge = 0.9, Windup = 0.3, Strike = 0.2, Recover = 0.6 },
	},
}


MeleeConfig.Guns = {
	Pistol = { Range = 4.4, Arc = 60, MaxTargets = 1, Sound = "Metal",
		Bash = { Damage = 16, Stamina = 16, Windup = 0.16, Strike = 0.1, Recover = 0.36 } },
	Rifle = { Range = 4.8, Arc = 60, MaxTargets = 1, Sound = "Metal", Jab = true,
		Bash = { Damage = 24, Stamina = 26, Windup = 0.2, Strike = 0.12, Recover = 0.46, Push = 16 } },
}

function MeleeConfig.Of(tool: Instance?): (string?, any)
	if not tool then return nil, nil end
	local key = tool:GetAttribute("Melee")
	if key then return key, MeleeConfig.Weapons[key] end
	if not tool:HasTag("Gun") or tool:GetAttribute("NoADS") then return nil, nil end
	local hold = if tool:GetAttribute("Hold") == "Rifle" then "Rifle" else "Pistol"
	return "Gun" .. hold, MeleeConfig.Guns[hold]
end




MeleeConfig.Moves = {
	Kick = { Damage = 11, Stamina = 20, Windup = 0.16, Strike = 0.12, Recover = 0.4,
		Range = 4.8, Arc = 60, MaxTargets = 1, Sound = "Fist", GuardCost = 3, Push = 34 },
	Grab = { Damage = 0, Stamina = 18, Windup = 0.14, Strike = 0.12, Recover = 0.3,
		Range = 3.8, Arc = 60, MaxTargets = 1, Sound = "Fist", Style = "Punch", Hold = 1.3, Again = 5 },
}


function MeleeConfig.Attack(config, kind: string)
	if kind == "Bash" or config.Bash then return if kind == "Bash" then config.Bash else nil end
	local move = MeleeConfig.Moves[kind]
	if move then return if move.Style and move.Style ~= config.Style then nil else move end
	return if kind == "Heavy" then config.Heavy else config.Light
end


function MeleeConfig.TimeScale(character: Instance): number
	return HeavyArmour.Scale(character, "MELEE") / math.clamp(tonumber(character:GetAttribute("SkillPower")) or 1, 1, 1.5)
end


function MeleeConfig.Grabbed(character: Instance): boolean
	return (character:GetAttribute("GrabbedUntil") or 0) > workspace:GetServerTimeNow()
end


function MeleeConfig.Duration(attack, scale: number?): number
	return (attack.Windup + attack.Strike + attack.Recover) * (scale or 1)
end


function MeleeConfig.LandsAt(attack, scale: number?): number
	return (attack.Windup + attack.Strike * 0.5) * (scale or 1)
end


local CHAIN_REST = 0.9
function MeleeConfig.NextIndex(index: number, sinceReady: number): number
	return if sinceReady > CHAIN_REST then 1 else index + 1
end


function MeleeConfig.Cooldown(humanoid: Humanoid?): number
	local health = if humanoid and humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else 1
	return MeleeConfig.BASE_DELAY + (1 - health) * MeleeConfig.HURT_DELAY
end


function MeleeConfig.HoldsWeapon(character: Model?): boolean
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then return false end
	local melee = tool:GetAttribute("Melee")
	return tool:HasTag("Gun") or (melee ~= nil and melee ~= "Fists")
end

return MeleeConfig
