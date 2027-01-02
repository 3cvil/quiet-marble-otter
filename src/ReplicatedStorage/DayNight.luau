

local DayNight = {}

DayNight.CYCLE = 24 * 60
DayNight.DAY_SHARE = 0.75
local SUNRISE, SUNSET = 6, 18

function DayNight.Clock(): number
	local start = workspace:GetAttribute("DayCycleStart") or 0
	local elapsed = workspace:GetAttribute("DayCycleStopped") or workspace:GetServerTimeNow() - start
	local p = (elapsed / DayNight.CYCLE) % 1
	if p < DayNight.DAY_SHARE then
		return SUNRISE + p / DayNight.DAY_SHARE * (SUNSET - SUNRISE)
	end
	return (SUNSET + (p - DayNight.DAY_SHARE) / (1 - DayNight.DAY_SHARE) * (24 - SUNSET + SUNRISE)) % 24
end


function DayNight.OffsetFor(clock: number): number
	local share
	if clock >= SUNRISE and clock < SUNSET then
		share = (clock - SUNRISE) / (SUNSET - SUNRISE) * DayNight.DAY_SHARE
	else
		share = DayNight.DAY_SHARE + ((clock - SUNSET) % 24) / (24 - SUNSET + SUNRISE) * (1 - DayNight.DAY_SHARE)
	end
	return share * DayNight.CYCLE
end


function DayNight.Note(opens: number, closes: number): string
	local clock = DayNight.Clock()
	local on = (clock - opens) % 24 < (closes - opens) % 24
	if workspace:GetAttribute("DayCycleStopped") then return if on then "On now" else DayNight.Format(opens) end
	local left = (DayNight.OffsetFor(if on then closes else opens) - DayNight.OffsetFor(clock)) % DayNight.CYCLE
	return (if on then "%d min left" else "In %d min"):format(math.max(math.ceil(left / 60), 1))
end


function DayNight.Format(clock: number): string
	local hour = math.floor(clock)
	local minute = math.floor((clock - hour) * 60)
	local suffix = if hour < 12 then "AM" else "PM"
	local shown = hour % 12
	if shown == 0 then shown = 12 end
	return ("%d:%02d %s"):format(shown, minute, suffix)
end

return DayNight
