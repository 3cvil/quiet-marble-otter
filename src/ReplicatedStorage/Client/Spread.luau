--!strict


local FRAMES = 6
local LEAST = 40

local Spread = {}


function Spread.New(each: (any) -> ()): ({ any }) -> ()
	local round = 0
	return function(list: { any })
		round += 1
		local mine, go = round, math.max(math.ceil(#list / FRAMES), LEAST)
		task.spawn(function()
			for i, thing in list do
				each(thing)
				if i % go == 0 then
					task.wait()
					if round ~= mine then return end
				end
			end
		end)
	end
end

return Spread
