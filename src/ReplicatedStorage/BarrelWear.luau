






local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))

local BarrelWear = {}

BarrelWear.LIFE = { EXP = 30, INC = 54 }
BarrelWear.FLARE_LIFE = 45
BarrelWear.DEAREST_BONUS = 0.5
BarrelWear.REPAIR_SHARE = 0.15

BarrelWear.SUPPRESSED = { Subsonic = 2000, Ordinary = 2000 / 3 }

BarrelWear.MAGAZINES = { ["Scrap Pistol"] = 2.5 }

function BarrelWear.Health(tool: Instance): number
	local health = tool:GetAttribute("BarrelHealth")
	return if type(health) == "number" then math.clamp(health, 0, 1) else 1
end

function BarrelWear.Broken(tool: Instance): boolean
	return BarrelWear.Health(tool) <= 0
end


function BarrelWear.Shots(tool: Instance): number?
	local magazines = BarrelWear.MAGAZINES[(tool:GetAttribute("SaveId") or tool.Name)]
	return if magazines then math.max(1, math.round(magazines * (ShopCatalog.MagSize(tool :: any) or 8))) else nil
end


function BarrelWear.Gone(tool: Instance): boolean
	return BarrelWear.MAGAZINES[(tool:GetAttribute("SaveId") or tool.Name)] ~= nil and BarrelWear.Broken(tool)
end


local cheapest, dearest
local function PriceRange(): (number, number)
	if cheapest then return cheapest, dearest end
	local low, high = math.huge, 0
	for _, store in ShopCatalog.Stores do
		for _, category in store.Categories do
			for _, entry in ShopCatalog.List(category) do
				for _, item in entry.Variants do
					local base = item.Kind == "Gun" and AmmoTypes.Of(item.Tool)
					if base == "Rifle" or base == "Shells" then
						low, high = math.min(low, item.Price), math.max(high, item.Price)
					end
				end
			end
		end
	end
	if low == math.huge then low, high = 0, 0 end
	cheapest, dearest = low, high
	return low, high
end


function BarrelWear.Life(tool: Instance, variant: string): number?
	if AmmoTypes.Of(tool) == "Flare" then return BarrelWear.FLARE_LIFE end
	local base = BarrelWear.LIFE[variant]
	if not base then return nil end
	local low, high = PriceRange()
	local price = ShopCatalog.Worth(tool.Name) or low
	local share = if high > low then math.clamp((price - low) / (high - low), 0, 1) else 0
	return base * (1 + BarrelWear.DEAREST_BONUS * share)
end



function BarrelWear.PerShot(tool: Instance, variant: string, rpm: number): number
	local shots = BarrelWear.Shots(tool)
	if shots then return if AmmoTypes.Infinite(tool) then 0 else 1 / shots end
	local suppressed = BarrelWear.SUPPRESSED
	local through = if not GunMods.IsSuppressed(tool) or AmmoTypes.Infinite(tool) then 0 else 1 / (if variant == "SUB" then suppressed.Subsonic else suppressed.Ordinary)
	local life = BarrelWear.Life(tool, variant)
	return through + (if life and rpm > 0 then (60 / rpm) / life else 0)
end



function BarrelWear.RepairPrice(tool: Instance): number?
	local worn = 1 - BarrelWear.Health(tool)
	local worth = ShopCatalog.Worth(tool.Name)
	if worn <= 0 or not worth or BarrelWear.MAGAZINES[(tool:GetAttribute("SaveId") or tool.Name)] then return nil end
	return math.max(1, math.ceil(worth * BarrelWear.REPAIR_SHARE * worn))
end

return BarrelWear
