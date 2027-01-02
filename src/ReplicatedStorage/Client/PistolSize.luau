


local SIZES = {
	["Beretta M9A3"] = 1.32,
	["CZ-75"] = 1.28,
	["Desert Eagle"] = 1.4,
	["FN 5-7"] = 1.37,
	["Flare Gun"] = 1.21,
	["Glock 17"] = 1.41,
	["Glock 19"] = 1.45,
	["Glock 19 Switch"] = 1.45,
	M1911 = 1.5,
	["Micro Uzi"] = 1.9,
	P320 = 1.47,
	["S&W 500"] = 1.25,
	["Scrap Pistol"] = 1.34,
	["USP Compact"] = 1.2,
	["Walther PPK"] = 1.34,
}
local OTHER = 1.35

return function(tool: Tool): number
	if tool:GetAttribute("Hold") == "Rifle" then return 1 end
	return SIZES[((tool:GetAttribute("SaveId") or tool.Name):gsub(" %- .*", ""))] or OTHER
end
