

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RangeRules = {}

RangeRules.Rooms = { { "Store", 25 }, { "Alley", 60 }, { "Street", 120 }, { "Rooftops", 180 }, { "Highway", 300 } }

RangeRules.Numbers = {
	{ Key = "Bots", Name = "Number", Min = 0, Max = 12, Step = 1, Unit = "" },
	{ Key = "Accuracy", Name = "Accuracy", Min = 0, Max = 100, Step = 1, Unit = "%" },
	{ Key = "Health", Name = "Health", Min = 10, Max = 500, Step = 10, Unit = "" },
	{ Key = "Speed", Name = "Speed", Min = 25, Max = 200, Step = 5, Unit = "%" },
	{ Key = "Reaction", Name = "Reaction time", Min = 0, Max = 300, Step = 5, Unit = "%" },
}
RangeRules.Moves = { "Still", "Walk", "Strafe", "Run", "Peek", "Pop up", "Mix" }
RangeRules.Views = { "Third", "First" }
RangeRules.Defaults = { Bots = 2, Accuracy = 25, Health = 100, Speed = 100, Reaction = 100, Gun = "AKMS", Move = "Strafe", View = "Third", Crouch = false, Shoot = true }

local LEFT_OUT = { ["Flare Gun"] = true }


function RangeRules.Guns(): { string }
	local names = {}
	for _, tool in ReplicatedStorage:WaitForChild("Tools"):WaitForChild("Weapons"):GetChildren() do
		if tool:HasTag("Gun") and not tool.Name:find(" - ", 1, true) and not LEFT_OUT[(tool:GetAttribute("SaveId") or tool.Name)] then table.insert(names, tool.Name) end
	end
	table.sort(names)
	return names
end

function RangeRules.Valid(key: any, value: any): boolean
	if key == "Crouch" or key == "Shoot" then return type(value) == "boolean" end
	if key == "Gun" then return value == "Random" or table.find(RangeRules.Guns(), value) ~= nil end
	for _, number in RangeRules.Numbers do
		if number.Key == key then return type(value) == "number" and value >= number.Min and value <= number.Max and value % number.Step == 0 end
	end
	local list = ({ Move = RangeRules.Moves, View = RangeRules.Views } :: any)[key]
	return list ~= nil and table.find(list, value) ~= nil
end

return RangeRules
