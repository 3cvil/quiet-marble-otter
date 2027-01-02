--!strict




local Kept = {}

local EVERY = 20

local all: { [{ [any]: any }]: { [any]: boolean } } = {}

function Kept.Sweep()
	for kept, away in all do
		local out = {}
		for key: any in kept do
			if typeof(key) ~= "Instance" or key:IsDescendantOf(game) then continue end
			if away[key] then kept[key] = nil else out[key] = true end
		end
		all[kept] = out
	end
end

local running = false
local function Run()
	Kept.Sweep()
	task.delay(EVERY, Run)
end


function Kept.New(): any
	local kept = {}
	all[kept] = {}
	if not running then
		running = true
		task.delay(EVERY, Run)
	end
	return kept
end

return Kept
