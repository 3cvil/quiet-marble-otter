


local HousingPrices = {
	SAFE_SLOTS = 6,
	TierNames = { Low = "Budget", Medium = "Mid-range", High = "High end" },

	Rents = { Low = 70, Medium = 240, High = 850 },
	RentTime = 30 * 60,

	Pictures = {
		PoorApartment = "rbxassetid://77454051593724",
		MidApartment = "rbxassetid://85932744326894",
		RichApartment = "rbxassetid://81435402675593",
	},


	Perks = {
		Low = { Safe = 0, Pots = 2, Machines = 1, Outfits = 4 },
		Medium = { Safe = 8, Pots = 4, Machines = 2, Outfits = 8, Garage = true },
		High = { Safe = 18, Pots = 6, Machines = 4, Outfits = 12, Garage = true },
	},

	Prices = { Low = { 2500, 3500, 4500 }, Medium = { 9000, 12000, 15000 }, High = { 30000, 42000, 55000 } },
	Interiors = { Low = "PoorApartment", Medium = "MidApartment", High = "RichApartment" },
}

function HousingPrices.Rent(tier: string?): number
	return HousingPrices.Rents[tier or ""] or HousingPrices.Rents.Low
end

function HousingPrices.Perk(tier: string?): { Safe: number, Pots: number, Machines: number, Outfits: number, Garage: boolean? }
	return HousingPrices.Perks[tier or ""] or HousingPrices.Perks.Low
end


function HousingPrices.Facts(tier: string?): { { string } }
	local perk = HousingPrices.Perk(tier)
	return { { "Safe", ("%d slots"):format(HousingPrices.SAFE_SLOTS + perk.Safe) }, { "Pots", tostring(perk.Pots) }, { "Machines", tostring(perk.Machines) },
		{ "Outfits", tostring(perk.Outfits) }, { "Garage", if perk.Garage then "Yes" else "No" } }
end

HousingPrices.RentEvery = ("every %d min"):format(HousingPrices.RentTime / 60)

return HousingPrices
