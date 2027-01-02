



local ATMConfig = {}


ATMConfig.BankName = "Brimsdon Savings"
ATMConfig.BankColour = Color3.fromRGB(20, 60, 110)
ATMConfig.MaxWithdraw = 50_000


ATMConfig.ServerOnGamePage = false



ATMConfig.Pay = { Cash = 200, Minutes = 15, Most = 3 }
export type Spot = { X: number, Z: number }
local SAME = 8
function ATMConfig.Spots(text: string): { Spot }
	local list = {}
	for x, z in string.gmatch(text, "(%-?%d+),(%-?%d+)") do table.insert(list, { X = tonumber(x) :: number, Z = tonumber(z) :: number }) end
	return list
end
function ATMConfig.UsedAt(text: string, at: Spot): string
	local before = string.match(text, "^%-?%d+,%-?%d+")
	return ("%d,%d"):format(math.round(at.X), math.round(at.Z)) .. (if before then ";" .. before else "")
end

function ATMConfig.Pays(text: string, at: Spot, working: { Spot }): boolean
	local last = ATMConfig.Spots(text)
	local function Is(a: Spot, b: Spot?): boolean
		return b ~= nil and math.abs(a.X - b.X) < SAME and math.abs(a.Z - b.Z) < SAME
	end
	if Is(at, last[1]) then return false end
	if not Is(at, last[2]) then return true end
	for _, other in working do
		if not Is(other, last[1]) and not Is(other, last[2]) then return false end
	end
	return true
end

ATMConfig.Strength = 3
ATMConfig.DyeChance = 0.5
ATMConfig.JammedChance = 0.05
ATMConfig.JammerPrice = 500
ATMConfig.DyeStunRadius = 14
ATMConfig.DyeStunTime = 4
ATMConfig.DyeCloudTime = 9


ATMConfig.SmashBundles = { 5, 8 }
ATMConfig.HackBundles = { 8, 11 }
ATMConfig.PullBundles = { 8, 11 }


ATMConfig.EmptyFor = 8 * 60
ATMConfig.RespawnAfter = 10 * 60


ATMConfig.SmashGo, ATMConfig.DyeGo = 0.7, 0.5



ATMConfig.DevicePrice = 750
ATMConfig.DeviceUses = 10


ATMConfig.ChainReach = 9
ATMConfig.ChainSlack = 3
ATMConfig.PullFor = 1.5

return ATMConfig
