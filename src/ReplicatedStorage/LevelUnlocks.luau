

local AnimationOrder = require(script.Parent:WaitForChild("AnimationOrder"))
local ActivityConfig = require(script.Parent:WaitForChild("ActivityConfig"))
local GunMods = require(script.Parent:WaitForChild("GunMods"))
local ShopCatalog = require(script.Parent:WaitForChild("ShopCatalog"))

local LevelUnlocks = {}


LevelUnlocks.HomeLevels = { Low = 0, Medium = 8, High = 20 }
local HOME_NAMES = { Medium = "mid-range homes", High = "high-end homes" }

function LevelUnlocks.HomeLevel(tier: string?): number
	return LevelUnlocks.HomeLevels[tier or ""] or 0
end


function LevelUnlocks.At(level: number): { string }
	local names = {}
	for _, activity in ActivityConfig do
		if activity.Level == level then table.insert(names, activity.Unlock) end
	end
	for tier, name in HOME_NAMES do
		if LevelUnlocks.HomeLevels[tier] == level then table.insert(names, name) end
	end
	for _, mod in GunMods.List do
		if GunMods.Level(mod.Id) == level and level > 0 and mod.Slot ~= "Finish" then table.insert(names, mod.Name) end
	end
	for _, emote in if level > 0 then AnimationOrder[tostring(level)] or {} else {} do table.insert(names, emote[1] .. " emote") end
	return names
end


function LevelUnlocks.Next(level: number): (string?, number?)
	for ahead = level + 1, level + 10 do
		local name = LevelUnlocks.At(ahead)[1] or ShopCatalog.UnlockedAt(ahead)[1]
		if name then return name, ahead end
	end
	return nil, nil
end

return LevelUnlocks
