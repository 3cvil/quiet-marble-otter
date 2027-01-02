



local HudActions = {}

type Action = { Name: string, Order: number, Run: () -> () }
local actions: { [string]: Action } = {}
local changed = Instance.new("BindableEvent")
HudActions.Changed = changed.Event

function HudActions.Register(name: string, order: number, run: () -> ())
	actions[name] = { Name = name, Order = order, Run = run }
	changed:Fire()
end

function HudActions.Remove(name: string)
	actions[name] = nil
	changed:Fire()
end

function HudActions.Has(name: string): boolean
	return actions[name] ~= nil
end

function HudActions.Run(name: string)
	local action = actions[name]
	if action then task.spawn(action.Run) end
end


function HudActions.List(): { Action }
	local list = {}
	for _, action in actions do table.insert(list, action) end
	table.sort(list, function(a, b) return a.Order < b.Order end)
	return list
end

return HudActions
