

local HANDGUNS = { "Walther PPK", "Glock 17", "Glock 19", "M1911", "CZ-75", "USP Compact", "P320", "Beretta M9A3", "FN 5-7" }

return {

	{ Kind = "Cash", Cash = 500, Label = "$500" },
	{ Kind = "Item", Items = HANDGUNS, Label = "Random handgun" },
	{ Kind = "Cash", Cash = 1000, XP = 250, Label = "$1,000 and 250 XP" },
	{ Kind = "Melee", Label = "A melee weapon" },
	{ Kind = "Cash", Cash = 2000, Label = "$2,000" },
	{ Kind = "Cash", Cash = 1500, XP = 750, Label = "$1,500 and 750 XP" },
	{ Kind = "PassTrial", Hours = 72, Big = true, Label = "Random gun gamepass (3 days)" },

	{ Kind = "Cash", Cash = 2500, Label = "$2,500" },
	{ Kind = "Item", Items = HANDGUNS, Label = "Random handgun" },
	{ Kind = "Cash", Cash = 3000, XP = 1000, Label = "$3,000 and 1,000 XP" },
	{ Kind = "Melee", Label = "A melee weapon" },
	{ Kind = "Cash", Cash = 4000, Label = "$4,000" },
	{ Kind = "Cash", Cash = 3000, XP = 1500, Label = "$3,000 and 1,500 XP" },
	{ Kind = "Item", Item = "MG42", Fallback = "M4A1", Big = true, Label = "OP gun" },

	{ Kind = "Cash", Cash = 5000, Label = "$5,000" },
	{ Kind = "PassTrial", Hours = 24, Label = "A gun gamepass for 1 day" },
	{ Kind = "Cash", Cash = 6000, XP = 2000, Label = "$6,000 and 2,000 XP" },
	{ Kind = "Item", Items = HANDGUNS, Label = "Random handgun" },
	{ Kind = "Cash", Cash = 7500, Label = "$7,500" },
	{ Kind = "Cash", Cash = 5000, XP = 3000, Label = "$5,000 and 3,000 XP" },
	{ Kind = "Cash", Cash = 50000, XP = 10000, Big = true, Label = "$50,000 and 10,000 XP" },

	{ Kind = "Cash", Cash = 8000, Label = "$8,000" },
	{ Kind = "PassTrial", Hours = 48, Label = "A gun gamepass for 2 days" },
	{ Kind = "Cash", Cash = 10000, XP = 4000, Label = "$10,000 and 4,000 XP" },
	{ Kind = "Melee", Label = "A melee weapon" },
	{ Kind = "Cash", Cash = 12500, Label = "$12,500" },
	{ Kind = "Cash", Cash = 10000, XP = 5000, Label = "$10,000 and 5,000 XP" },
	{ Kind = "Item", Item = "Minigun", Big = true, Label = "OP gun" },
}
