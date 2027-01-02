

local MagRounds = {}


function MagRounds.InMagazine(left: number, chambered: boolean): number
	return math.max(left - (if chambered then 1 else 0), 0)
end


function MagRounds.After(left: number, reserve: number, size: number): number
	return math.clamp(left + reserve, 0, size)
end


function MagRounds.Shown(left: number, size: number, modelled: number): number
	if not (left > 0 and size > 0) then return 0 end
	return math.min(math.ceil(left / size * modelled), modelled)
end


function MagRounds.Spent(spent: number, before: number, now: number, fired: boolean, size: number): number
	if now > before then return 0 end
	if now < before then spent = if fired then spent + before - now else 0 end
	return math.clamp(spent, 0, math.max(size - now, 0))
end



function MagRounds.Chambers(chambers: number, live: number, spent: number): { string }
	local list = table.create(chambers, "empty")
	for i = 1, math.min(live, chambers - 1) do list[1 + i] = "live" end
	for i = 0, math.min(spent, chambers - live) - 1 do list[(chambers - i) % chambers + 1] = "spent" end
	return list
end

return MagRounds
