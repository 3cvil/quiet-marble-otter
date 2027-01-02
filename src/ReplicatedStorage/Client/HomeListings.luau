--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local HousingPrices = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("HousingPrices"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PropertyListings") :: RemoteFunction


export type Home = { Name: string, Tier: string, Rent: number, X: number, Z: number, Mine: boolean, Taken: boolean, Rob: boolean }

local HomeListings = {}

local TIERS: { [string]: string } = {}
for tier in HousingPrices.Rents do TIERS[string.sub(tier, 1, 1)] = tier end

local homes: { Home } = {}
local kinds: { string } = {}


function HomeListings.Ask(robbing: boolean?): { Home }?
	local ok, reply = pcall(remote.InvokeServer, remote, #homes > 0, robbing)
	if not ok or type(reply) ~= "table" then return nil end
	if reply.List then
		homes, kinds = {}, {}
		for letter, x, z, name in string.gmatch(reply.List, "(%a)(%-?%d+),(%-?%d+),([^\n]+)") do
			local tier = TIERS[letter :: string]
			table.insert(homes, { Name = name :: string, Tier = tier, Rent = 0, X = tonumber(x) :: number, Z = tonumber(z) :: number, Mine = false, Taken = false, Rob = false })
			table.insert(kinds, tier)
		end
	end
	for i, home in homes do
		home.Mine, home.Taken = i == reply.Mine, false
		home.Tier = if home.Mine then reply.Tier else kinds[i]
		home.Rent = Hell.Price(HousingPrices.Rent(home.Tier))
		if reply.Rob then home.Rob = false end
	end
	for _, i in reply.Taken do homes[i].Taken = true end
	for _, i in reply.Rob or {} do homes[i].Rob = true end
	return homes
end

return HomeListings
