






local SERVICE = 2232697419
local COMPACT = 5651440920
local BERETTA = 84219792841255
local AK = 5652257395
local AKM = 81242705094014
local AKSU_BOLT = 122836641692660
local AR = 128335101203632
local M16 = 124349595603622
local BOLT_ACTION = 70392613645756
local CLIP_IN = 115729196269130
local FIFTY = 110253355759429
local FIFTY_MAG = 119135275284846
local MG_BOLT = 9116357355
local MAG_CLICK = 89922982008906
local MAG_PUSH = 73802422120699
local REVOLVER = 2041035308
local BREAK_OPEN = 139717586861911
local SMG_A = 100961202215282
local SMG_B = 139644400203673
local SMG_C = 107027907490465
local MP5 = 5675144072

local Sets = {
	SmallPistol = { Speed = 1.1, { SERVICE, 0, 0.5 }, { SERVICE, 0.68, 1.08 }, { SERVICE, 1.25, 1.5 } },
	ServicePistol = { { COMPACT, 0, 0.5 }, { COMPACT, 0.75, 1.15 }, { COMPACT, 1.25, 1.65 } },
	Beretta = { Speed = 1.05, { BERETTA, 0, 0.6 }, { BERETTA, 1.45, 1.9 }, { BERETTA, 2.4, 2.75 } },
	BigPistol = { Speed = 0.84, { COMPACT, 0, 0.5 }, { BERETTA, 1.45, 1.9 }, { COMPACT, 1.25, 1.75 } },
	Revolver = { Speed = 0.92, { REVOLVER, 0, 0.5 }, { REVOLVER, 0.6, 0.95 }, { REVOLVER, 1.35, 2.15 } },
	BreakOpen = { { BREAK_OPEN, 0, 0.75 }, { BREAK_OPEN, 1.45, 1.75 }, { BREAK_OPEN, 2.35, 2.68 } },
	DoubleBarrel = { At = { 0.04, 0.57, 0.84 }, { BREAK_OPEN, 0, 0.4 }, { BREAK_OPEN, 1.45, 1.75 }, { BREAK_OPEN, 2.35, 2.68 } },
	Uzi = { { SMG_A, 0, 0.25 }, { SMG_A, 0.58, 0.82 }, { SMG_A, 1.25, 1.85 } },
	SmallSmg = { Speed = 1.04, { SMG_B, 0, 0.5 }, { SMG_B, 0.65, 1.05 } },
	MP5 = { { MP5, 0.15, 0.55 }, { MP5, 0.85, 1.1 }, { MP5, 1.85, 2.35 }, { MP5, 2.65, 2.95 } },
	BigSmg = { { SMG_C, 0.05, 0.5 }, { SMG_C, 0.65, 1.2 }, { SMG_C, 1.65, 1.85 } },
	AK = { { AK, 0.55, 0.95 }, { AK, 1.9, 2.5 }, { AK, 2.65, 3.2 } },
	ShortAK = { Speed = 1.05, { AKM, 0.55, 0.95 }, { AKM, 2.15, 2.65 }, { AKM, 2.75, 3.15 } },
	AR = { { AR, 0.95, 1.4 }, { AR, 3.25, 3.5 }, { AR, 3.75, 4.1 } },
	M4 = { { M16, 0, 0.5 }, { M16, 1.65, 1.9 }, { M16, 2.15, 2.4 } },
	BoltAction = { At = { 0.105, 0.33, 0.66, 0.845 }, { BOLT_ACTION, 0, 0.33 }, { CLIP_IN, 0, 0.5 }, { MAG_PUSH, 0, 0.5 }, { BOLT_ACTION, 0.35, 0.55 } },
	Garand = { Speed = 0.95, { CLIP_IN, 0, 0.5 }, { MAG_PUSH, 0.1, 0.5 }, { AKSU_BOLT, 0.25, 0.5 } },
	TwentyTwo = { Speed = 1.25, { MAG_CLICK, 0, 0.5 }, { MAG_PUSH, 0, 0.5 }, { AKSU_BOLT, 0.25, 0.5 } },
	Fifty = { Speed = 0.85, { FIFTY, 0, 0.5 }, { FIFTY_MAG, 0, 0.5 }, { FIFTY, 1.3, 1.7 }, { FIFTY, 2.1, 2.85 } },
	MachineGun = { Speed = 0.85, { MG_BOLT, 0, 0.95 }, { FIFTY_MAG, 0, 0.5 }, { FIFTY, 0.55, 1 }, { AK, 1.9, 2.5 }, { AK, 2.65, 3.2 } },

	LeverRound = { Speed = 1.1, { CLIP_IN, 0.05, 0.4 } },
	TubeShell = { { CLIP_IN, 0.05, 0.4 } },
}

local GUNS = {
	["Walther PPK"] = "SmallPistol",
	["Scrap Pistol"] = "SmallPistol",
	["FN 5-7"] = "SmallPistol",
	["CZ-75"] = "Beretta",
	["Beretta M9A3"] = "Beretta",
	["P320"] = "ServicePistol",
	["USP Compact"] = "ServicePistol",
	["M1911"] = "BigPistol",
	["Desert Eagle"] = "BigPistol",
	["S&W 500"] = "Revolver",
	["Flare Gun"] = "BreakOpen",
	["Double Barrel"] = "DoubleBarrel",
	["Micro Uzi"] = "Uzi",
	["Mini Uzi"] = "Uzi",
	["Skorpion EVO"] = "SmallSmg",
	["MP7"] = "SmallSmg",
	["MP5K"] = "MP5",
	["P90"] = "BigSmg",
	["AKMS"] = "AK",
	["Draco"] = "AK",
	["AK-74U"] = "ShortAK",
	["AR-15"] = "AR",
	["M4A1"] = "M4",
	["Remington 700"] = "BoltAction",
	["M1 Garand"] = "Garand",
	["Ruger 10/22"] = "TwentyTwo",
	["BFG-50"] = "Fifty",
	["M249"] = "MachineGun",
	["M240"] = "MachineGun",
	["MG42"] = "MachineGun",
	["Minigun"] = "MachineGun",
	["Winchester 94"] = "LeverRound",

	["Benelli M4"] = "TubeShell",
	["Shockwave"] = "TubeShell",
	["Sawed-Off 870"] = "TubeShell",
}

local ReloadClips = {}


function ReloadClips.For(tool: Instance)
	local name = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	return Sets[GUNS[name]]
end

return ReloadClips
