





local GunPrices = {

	["Scrap Pistol"] = 150,
	["Walther PPK"] = 3200,
	["Walther PPK - Extended Magazine"] = 3700,
	["Walther PPK - Suppressed"] = 4050,
	["Beretta M9A3"] = 4000,
	["M1911"] = 4700,
	["Glock 19"] = 5900,
	["CZ-75"] = 7000,
	["USP Compact"] = 8200,
	["P320"] = 9600,
	["FN 5-7"] = 11000,
	["Glock 17"] = 12800,
	["Desert Eagle"] = 17500,
	["Micro Uzi"] = 21000,
	["S&W 500"] = 27000,
	["Glock 19 Switch"] = 35000,


	["Mini Uzi"] = 9800,
	["MP5K"] = 15500,
	["Skorpion EVO"] = 20000,
	["MP7"] = 30000,
	["P90"] = 45000,


	["Double Barrel"] = 2500,
	["Sawed-Off 870"] = 7800,
	["Shockwave"] = 11500,
	["Benelli M4"] = 36000,


	["Ruger 10/22"] = 1200,
	["Winchester 94"] = 12000,
	["Draco"] = 13800,
	["AR-15"] = 26000,
	["M1 Garand"] = 48000,
	["AK-74U"] = 65000,
	["AKMS"] = 95000,
	["Remington 700"] = 200000,


	["Flare Gun"] = 17000,
	["BFG-50"] = 225000,
	["M249"] = 255000,
	["M4A1"] = 290000,
	["Minigun"] = 600000,
	["MG42"] = 450000,
}


local EXTENDED, DRUM, SUPPRESSED = 0.15, 0.4, 0.25
local VERSIONS = {
	["Beretta M9A3"] = { ["Extended Magazine"] = EXTENDED, ["Drum Magazine"] = DRUM, Suppressed = SUPPRESSED },
	["Glock 19"] = { ["Extended Magazine"] = EXTENDED, ["Drum Magazine"] = DRUM, Suppressed = SUPPRESSED },
	["M1911"] = { ["Extended Magazine"] = EXTENDED },
	["FN 5-7"] = { ["Extended Magazine"] = EXTENDED, ["Drum Magazine"] = DRUM, Suppressed = SUPPRESSED },
	["Glock 17"] = { ["Extended Magazine"] = EXTENDED, ["Drum Magazine"] = DRUM, Suppressed = SUPPRESSED },
}
for base, versions in VERSIONS do
	for version, share in versions do
		GunPrices[base .. " - " .. version] = GunPrices[base] + math.round(GunPrices[base] * share / 50) * 50
	end
end

return GunPrices
