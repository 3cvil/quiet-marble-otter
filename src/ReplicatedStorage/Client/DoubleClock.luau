--!strict


local DoubleClock = {}


function DoubleClock.Read(value: any, now: number): (string?, number, boolean)
	if type(value) ~= "string" then return nil, 0, false end
	local mode, seconds, at = string.match(value, "^(%a+)|(%d+)|([%d%.]+)$")
	local left, from = tonumber(seconds), tonumber(at)
	if not mode or not left or not from then return nil, 0, false end
	return mode, math.max(left - (if from > 0 then math.max(now - from, 0) else 0), 0), from > 0
end

function DoubleClock.Text(mode: string?, seconds: number): string
	local whole = math.ceil(seconds)
	return ("%s%d:%02d"):format(if mode == "On" then "2x " else "2x in ", whole // 60, whole % 60)
end



local BOOSTS = { { "DoubleXP", "XP" }, { "DoubleJobMoney", "jobs" }, { "DoubleRobMoney", "robs" } }
function DoubleClock.Boosts(player: Player, now: number): ({ string }, number)
	local ends: { number }, kinds: { [number]: { string } } = {}, {}
	for _, boost in BOOSTS do
		local at = player:GetAttribute("Boost" .. boost[1])
		if type(at) ~= "number" or not (at > now) then continue end
		if not kinds[at] then
			kinds[at] = {}
			table.insert(ends, at)
		end
		table.insert(kinds[at], boost[2])
	end
	table.sort(ends)
	local lines, soonest = {}, math.huge
	for _, at in ends do
		local left = math.ceil(at - now)
		local time, step = nil, (at - now) % 1
		if left > 5940 then
			time, step = ("%dh"):format(math.round(left / 3600)), (at - now) % 60
		elseif left > 60 then
			time, step = ("%dm"):format(math.ceil(left / 60)), (at - now) % 60
		else
			time = ("0:%02d"):format(left)
		end
		soonest = math.min(soonest, step)
		if #kinds[at] == #BOOSTS then
			table.insert(lines, "2x all " .. time)
		else
			for _, kind in kinds[at] do table.insert(lines, `2x {kind} {time}`) end
		end
	end
	return lines, soonest
end

function DoubleClock.On(player: Player): boolean
	return (DoubleClock.Read(player:GetAttribute("DoubleTime"), workspace:GetServerTimeNow())) == "On"
end

return DoubleClock
