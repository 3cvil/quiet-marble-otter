--!strict


local Base = require(script.Parent:WaitForChild("Base"))

local Siren = {}

Siren.ID = 9125718994
Siren.FROM, Siren.TO, Siren.FADE = 1.5, 28.5, 3
local TURN = Siren.TO - Siren.FROM - Siren.FADE


function Siren.Share(t: number): number
	local long = Siren.TO - Siren.FROM
	if t <= 0 or t >= long then return 0 end
	return math.sin(math.pi / 2 * math.clamp(math.min(t, long - t) / Siren.FADE, 0, 1))
end


function Siren.Run(speed: number, loud: () -> number?)
	local turns: { { Sound: Sound, At: number, First: boolean } } = {}
	local nextAt, level, ending = 0, 0, false
	local began = os.clock()
	Base.Every(function(_, dt)
		local want = loud()
		if want == nil then ending = true end
		level += ((want or 0) - level) * (1 - math.exp(-(if ending then 1.1 else 5) * dt))
		if ending and level < 0.01 then
			for _, one in turns do one.Sound:Destroy() end
			return true
		end
		local t = (os.clock() - began) * speed
		if t >= nextAt then
			table.insert(turns, { At = t, First = nextAt == 0, Sound = Base.Say(Siren.ID, nil, { Loud = 0.01, Speed = speed, Skip = Siren.FROM, Lasts = (Siren.TO - Siren.FROM) / speed + 1 }) })
			nextAt = t + TURN
		end
		for i = #turns, 1, -1 do
			local one = turns[i]
			if t - one.At > Siren.TO - Siren.FROM then
				one.Sound:Destroy()
				table.remove(turns, i)
			else

				one.Sound.Volume = level * (if one.First and t < Siren.FADE + 1 then 1 else Siren.Share(t - one.At))
			end
		end
		return false
	end)
end

return Siren
