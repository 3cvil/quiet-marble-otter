

local AmmoTypes = {}


AmmoTypes.Boxes = { Pistol = "Pistol Ammo", Rifle = "Rifle Ammo", Shells = "Shotgun Shells", Flare = "Flares" }

local RIFLE = {
	AKMS = true, ["AK-74U"] = true, M249 = true, M240 = true, MG42 = true, Minigun = true, M4A1 = true,
	["M1 Garand"] = true, ["AR-15"] = true, ["Remington 700"] = true, Draco = true, ["BFG-50"] = true,
	["Winchester 94"] = true,
}

local SMALL_ROUND = { ["Ruger 10/22"] = true }

function AmmoTypes.Of(tool: Instance): string
	local category = tool:GetAttribute("Category")
	if category == "Shotgun" then return "Shells" end
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	if base == "Flare Gun" then return "Flare" end
	if SMALL_ROUND[base] then return "Pistol" end
	if category == "Rifle" or RIFLE[base] then return "Rifle" end
	return "Pistol"
end


AmmoTypes.Calibres = {
	["Glock 17"] = "9mm", ["Glock 19"] = "9mm", ["Glock 19 Switch"] = "9mm", ["Beretta M9A3"] = "9mm", ["CZ-75"] = "9mm",
	["P320"] = "9mm", ["USP Compact"] = "9mm", ["MP5K"] = "9mm", ["Micro Uzi"] = "9mm", ["Mini Uzi"] = "9mm", ["Skorpion EVO"] = "9mm",
	["M1911"] = ".45 ACP", ["Walther PPK"] = ".380 ACP", ["Scrap Pistol"] = ".380 ACP", ["Desert Eagle"] = ".50 AE", ["S&W 500"] = ".500 Bushwhacker",
	["BFG-50"] = ".50 BMG",
	["FN 5-7"] = "5.7x28mm", ["P90"] = "5.7x28mm", ["MP7"] = "4.6x30mm",
	["AK-74U"] = "5.45x39mm", ["AKMS"] = "7.62x39mm", ["Draco"] = "7.62x39mm",
	["AR-15"] = "5.56x45mm", ["M4A1"] = "5.56x45mm", ["M249"] = "5.56x45mm", ["M240"] = "7.62x51mm", ["MG42"] = "7.92x57mm",
	["Ruger 10/22"] = ".22 LR", ["Winchester 94"] = ".30-30",
	["Remington 700"] = "7.62x51mm", ["Minigun"] = "7.62x51mm", ["M1 Garand"] = ".30-06",
	["Benelli M4"] = "12 gauge", ["Sawed-Off 870"] = "12 gauge", ["Shockwave"] = "12 gauge", ["Double Barrel"] = "12 gauge",
	["Flare Gun"] = "Flare",
}


function AmmoTypes.Infinite(tool: Instance): boolean
	if tool:GetAttribute("InfiniteAmmo") == true then return true end
	if tool:HasTag("MountedGun") then return false end
	local holder = tool.Parent
	local owner = holder and (if holder:IsA("Backpack") then holder.Parent else game:GetService("Players"):GetPlayerFromCharacter(holder))
	return owner ~= nil and (owner:GetAttribute("AdminInfiniteAmmo") == true or owner:GetAttribute("AdminAllGuns") == true)
end



AmmoTypes.SHELL_TIME = 0.42
function AmmoTypes.ShellFed(tool: Instance): boolean
	return (tool:GetAttribute("Category") == "Shotgun" or tool:GetAttribute("TubeFed") == true) and not AmmoTypes.BreakOpen(tool)
end


local BREAK_OPEN = { ["Double Barrel"] = true }
function AmmoTypes.BreakOpen(tool: Instance): boolean
	return BREAK_OPEN[string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")] == true
end


function AmmoTypes.LoadTime(tool: Instance, rounds: number, seconds: number?): number?
	return if AmmoTypes.BreakOpen(tool) then AmmoTypes.SHELL_TIME * rounds else seconds
end

function AmmoTypes.Calibre(tool: Instance): string?
	return AmmoTypes.Calibres[string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")]
end




AmmoTypes.Variants = {
	HP = { Name = "Hollow point", Short = "HP", Blurb = "Strong up close. Armour stops it", Calibres = { Pistol = true, Rifle = true } },
	AP = { Name = "Armour piercing", Short = "AP", Blurb = "Goes through armour and cars. Drops more", Calibres = { Pistol = true, Rifle = true } },
	LT = { Name = "Low tracer", Short = "LT", Blurb = "No bright streak", Calibres = { Pistol = true, Rifle = true } },
	INC = { Name = "Incendiary", Short = "INC", Blurb = "Sets people alight. Wears the barrel", Calibres = { Rifle = true, Shells = true } },
	EXP = { Name = "Explosive", Short = "EXP", Blurb = "Explodes. Wears the barrel fast", Calibres = { Rifle = true, Shells = true } },
	SUB = { Name = "Subsonic", Short = "SUB", Blurb = "Silent with a suppressor. Drops more", Calibres = { Pistol = true, Rifle = true } },
}








local CURVES = {
	[""] = { Near = 1, Far = 0.5, FarRifle = 0.62, Reach = { Pistol = 180, Rifle = 450 } },
	HP = { Near = 1.35, Far = 0.55, FarRifle = 0.62, Reach = { Pistol = 80, Rifle = 150 } },
	AP = { Near = 0.95, Far = 1.3, Reach = { Pistol = 70, Rifle = 70 } },
	SUB = { Near = 1, Far = 0.45, FarRifle = 0.52, Reach = { Pistol = 140, Rifle = 300 } },
	INC = { Near = 1, Far = 0.5, FarRifle = 0.6, Reach = { Rifle = 380 } },
	EXP = { Near = 1.1, Far = 1.1, Reach = {} },
}
local SLUG = { Near = 1, Far = 0.5, Reach = { Shells = 220 } }
local DEARER = 0.16
local DRAGON_FULL, DRAGON_LEAST = 30, 0.2
function AmmoTypes.RangeScale(variant: string, distance: number, box: string, settings: any?): number
	if variant == "INC" and box == "Shells" then
		return math.clamp(1 - (distance - DRAGON_FULL) / 60, DRAGON_LEAST, 1)
	end
	local curve = CURVES[variant] or CURVES[""]
	if box == "Shells" and variant == "" and settings and settings.Pellets == 1 then curve = SLUG end
	local reach = curve.Reach[box]
	if not reach then return curve.Near end
	local far = if box == "Rifle" then curve.FarRifle or curve.Far else curve.Far
	if settings then
		far += ((settings.Quality or 0.5) - 0.5) * DEARER
		local carry = settings.Carry or 1
		reach = if far > curve.Near then reach / carry else reach * carry
	end
	return far + (curve.Near - far) * math.exp(-distance / reach)
end
AmmoTypes.Order = { "", "SUB", "HP", "AP", "LT", "INC", "EXP" }

function AmmoTypes.Split(kind: string): (string, string)
	local base, variant = string.match(kind, "^(%a+)/(%u+)$")
	if base then return base, variant end
	return kind, ""
end
function AmmoTypes.Kind(base: string, variant: string?): string
	return if variant and variant ~= "" then base .. "/" .. variant else base
end
function AmmoTypes.Valid(kind: any): boolean
	if type(kind) ~= "string" then return false end
	local base, variant = AmmoTypes.Split(kind)
	if not AmmoTypes.Boxes[base] then return false end
	return variant == "" or (AmmoTypes.Variants[variant] ~= nil and AmmoTypes.Variants[variant].Calibres[base] == true)
end

function AmmoTypes.Box(kind: string): Tool?
	local base = AmmoTypes.Split(kind)
	for _, box in game:GetService("ReplicatedStorage").Tools.Ammo:GetChildren() do
		if box:GetAttribute("AmmoType") == base then return box end
	end
	return nil
end

function AmmoTypes.BoxName(kind: string): string
	local base, variant = AmmoTypes.Split(kind)
	local name = AmmoTypes.Boxes[base] or base
	return if variant ~= "" then ("%s (%s)"):format(name, AmmoTypes.Variants[variant].Name) else name
end

AmmoTypes.DRAGON_RANGE = 90
local DRAGON = { Name = "Dragon's breath", Blurb = "Short-range fire. Wears the barrel" }
local function Dragon(variant: string, calibre: string?): boolean
	return variant == "INC" and calibre == "Shells"
end
AmmoTypes.IsDragon = Dragon
function AmmoTypes.VariantName(variant: string, calibre: string?): string
	if Dragon(variant, calibre) then return DRAGON.Name end
	return if variant == "" then "Standard" else AmmoTypes.Variants[variant].Name
end
function AmmoTypes.VariantBlurb(variant: string, calibre: string?): string
	if Dragon(variant, calibre) then return DRAGON.Blurb end
	return if variant == "" then "" else AmmoTypes.Variants[variant].Blurb
end

function AmmoTypes.Reach(tool: Instance, variant: string, range: number): number
	return if Dragon(variant, AmmoTypes.Of(tool)) then math.min(range, AmmoTypes.DRAGON_RANGE) else range
end

local STANDARD_ONLY = { ["Scrap Pistol"] = true }
function AmmoTypes.StandardOnly(tool: Instance): boolean
	return STANDARD_ONLY[(tool:GetAttribute("SaveId") or tool.Name)] == true
end

function AmmoTypes.Loaded(tool: Instance): string
	if STANDARD_ONLY[(tool:GetAttribute("SaveId") or tool.Name)] then return "" end
	local variant = tool:GetAttribute("LoadedAmmo")
	return if type(variant) == "string" and AmmoTypes.Variants[variant] then variant else ""
end


function AmmoTypes.Count(kind: string, containers: { Instance? }): number
	local total = 0
	for _, container in containers do
		if container then
			for _, item in container:GetChildren() do
				local rounds = item:IsA("Tool") and item:GetAttribute("AmmoType") == kind and item:FindFirstChild("Rounds")
				if rounds then total += rounds.Value end
			end
		end
	end
	return total
end


function AmmoTypes.Fits(tool: Instance, variant: string): boolean
	if STANDARD_ONLY[(tool:GetAttribute("SaveId") or tool.Name)] then return variant == "" end
	local GunMods = require(script.Parent:WaitForChild("GunMods"))

	if AmmoTypes.Infinite(tool) then
		return variant == "" or (AmmoTypes.Variants[variant] ~= nil and AmmoTypes.Variants[variant].Calibres[AmmoTypes.Of(tool)] == true)
	end

	if (variant == "INC" or variant == "EXP") and AmmoTypes.Of(tool) == "Rifle" and not GunMods.Fitted(tool).TitaniumBarrel then return false end
	return variant == "" or (AmmoTypes.Variants[variant] ~= nil and AmmoTypes.Variants[variant].Calibres[AmmoTypes.Of(tool)] == true)
end


function AmmoTypes.Silent(tool: Instance): boolean
	return AmmoTypes.Loaded(tool) == "SUB" and require(script.Parent:WaitForChild("GunMods")).IsSuppressed(tool)
end

function AmmoTypes.Loudness(tool: Instance): number
	local GunMods = require(script.Parent:WaitForChild("GunMods"))
	return GunMods.Loudness(tool) * (if AmmoTypes.Loaded(tool) == "SUB" and not GunMods.IsSuppressed(tool) then GunMods.HALF_QUIET else 1)
end



local NEEDS = { INC = "Needs a titanium barrel", EXP = "Needs a titanium barrel" }
function AmmoTypes.Choices(tool: Instance, containers: { Instance? }): { { any } }
	local base, loaded, infinite = AmmoTypes.Of(tool), AmmoTypes.Loaded(tool), AmmoTypes.Infinite(tool)
	local list = {}
	for _, variant in AmmoTypes.Order do
		if variant ~= "" and (STANDARD_ONLY[(tool:GetAttribute("SaveId") or tool.Name)] or not AmmoTypes.Variants[variant].Calibres[base]) then continue end
		local rounds = AmmoTypes.Count(AmmoTypes.Kind(base, variant), containers)
		if variant == loaded then
			for _, name in { "Ammo", "ReserveAmmo" } do
				local value = tool:FindFirstChild(name)
				rounds += if value then value.Value else 0
			end
		end
		local fits = AmmoTypes.Fits(tool, variant)
		table.insert(list, { variant, if infinite then math.huge else rounds, if fits then nil else NEEDS[variant] })
	end
	return list
end


function AmmoTypes.SpecialCapable(tool: Instance): { string }
	local GunMods = require(script.Parent:WaitForChild("GunMods"))
	local calibre, list = AmmoTypes.Of(tool), {}
	for _, variant in { "INC", "EXP" } do
		if AmmoTypes.Variants[variant].Calibres[calibre] and (calibre ~= "Rifle" or GunMods.TakesTitanium(tool)) then table.insert(list, variant) end
	end
	return list
end


function AmmoTypes.Carried(tool: Instance, containers: { Instance? }): { { any } }
	local base = AmmoTypes.Of(tool)
	local list = {}
	for _, variant in AmmoTypes.Order do
		if AmmoTypes.Fits(tool, variant) then
			local rounds = AmmoTypes.Count(AmmoTypes.Kind(base, variant), containers)
			if rounds > 0 then table.insert(list, { variant, rounds }) end
		end
	end
	return list
end

return AmmoTypes
