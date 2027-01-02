


local HeavyArmour = {
	PROTECTION = 0.6,
	WALK = 0.8,
	SPRINT = 0.65,
	AIM = 0.7,
	DRAIN = 1.5,
	RELOAD = 1.3,
	MELEE = 1.25,
	HEAL = 1.4,
	DRAW = 0.35,
	JUMP = 0.75,
}

function HeavyArmour.Worn(character: Instance?): boolean
	return character ~= nil and character:GetAttribute("HeavyArmour") == true
end


function HeavyArmour.Scale(character: Instance?, what: string): number
	return if HeavyArmour.Worn(character) then HeavyArmour[what] else 1
end

function HeavyArmour.DrawDelay(character: Instance?): number
	return if HeavyArmour.Worn(character) then HeavyArmour.DRAW else 0
end

return HeavyArmour
