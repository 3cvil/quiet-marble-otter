--!strict


local StreamIn = {}

StreamIn.LIGHTS = { "PointLight", "SpotLight", "SurfaceLight" }

type React = (thing: any) -> ()
local wanted: { [string]: { React } } = {}
local listening = false

local function Added(thing: Instance)
	local list = wanted[thing.ClassName]
	if not list then return end
	for _, react in list do task.spawn(react, thing) end
end


function StreamIn.Each(classes: { string }, react: React)
	for _, class in classes do
		local list = wanted[class]
		if list then table.insert(list, react) else wanted[class] = { react } end
	end
	if listening then return end
	listening = true
	workspace.DescendantAdded:Connect(Added)
end

return StreamIn
