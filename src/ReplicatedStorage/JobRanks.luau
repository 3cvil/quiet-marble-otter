


local JobRanks = {}


JobRanks.Jobs = { "Box delivery", "Ironing", "Car wash", "Nails", "Food orders", "Arms restock" }
JobRanks.Top = 10
JobRanks.Each = 0.05
local PACE = 1000


function JobRanks.Needs(level: number): number
	return PACE * level * (level + 1)
end

function JobRanks.Level(points: number): number
	local level = 0
	while level < JobRanks.Top and points >= JobRanks.Needs(level + 1) do level += 1 end
	return level
end


function JobRanks.Pay(level: number, member: boolean, double: boolean, pay: number): number
	pay = math.floor(pay * (1 + level * JobRanks.Each + (if member then 0.1 else 0)) + 0.5)
	return if double then pay * 2 else pay
end


function JobRanks.Pack(points: { [string]: number }): string
	local parts = {}
	for _, job in JobRanks.Jobs do
		if points[job] then table.insert(parts, ("%s=%d"):format(job, points[job])) end
	end
	return table.concat(parts, "|")
end


function JobRanks.Of(player: Player, job: string): number
	for part in string.gmatch(player:GetAttribute("JobXP") or "", "[^|]+") do
		local name, points = string.match(part, "^(.+)=(%d+)$")
		if name == job then return tonumber(points) or 0 end
	end
	return 0
end

return JobRanks
