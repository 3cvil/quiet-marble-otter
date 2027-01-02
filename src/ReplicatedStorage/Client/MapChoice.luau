--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLegend = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapLegend"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings")) :: any

local MapChoice = {}

local MOST = 60
local LONG = 3800

type Kinds = { [string]: boolean }

local function Signs(on: Kinds): string
	local text = ""
	for _, group in MapLegend.GROUPS do
		for _, kind in group.Kinds do text ..= (if on[kind] then "+" else "-") .. kind end
	end
	return text
end


local function ReadSigns(text: string, new: boolean): Kinds
	local said: Kinds, on: Kinds = {}, {}
	for sign, kind in string.gmatch(text, "([%+%-])(%a+)") do said[kind :: string] = sign == "+" end
	for _, group in MapLegend.GROUPS do
		for _, kind in group.Kinds do
			if said[kind] or (said[kind] == nil and new) then on[kind] = true end
		end
	end
	return on
end



function MapChoice.Write(shown: Kinds, before: Kinds?, off: Kinds, there: (string) -> boolean): string
	local here: { string }, gone: { string } = {}, {}
	for key in off do table.insert(if there(key) then here else gone, key) end
	table.sort(here)
	table.sort(gone)
	table.move(gone, 1, #gone, #here + 1, here)
	local text = Signs(shown) .. ";" .. (if before then Signs(before) else "")
	for i = 1, math.min(#here, MOST) do
		local key = here[i]
		if string.find(key, "[;%c]") or #text + #key > LONG then continue end
		text ..= ";" .. (if off[key] then "-" else "+") .. key
	end
	return text
end

function MapChoice.Read(text: string): (Kinds, Kinds?, Kinds)
	if text == "" then return table.clone(MapLegend.START) :: any, nil, {} end
	local parts = string.split(text, ";")
	local rest = parts[2] or ""
	local off: Kinds = {}
	for i = 3, #parts do
		local sign, key = string.match(parts[i], "^([%+%-])(.+)$")
		if sign and key then off[key] = sign == "-" end
	end

	return ReadSigns(parts[1], rest == ""), if rest ~= "" then ReadSigns(rest, true) else nil, off
end


function MapChoice.Keep(state: MapLegend.State, off: Kinds, there: (string) -> boolean)
	local last, reading = "", false
	function state.Save()
		if reading then return end
		last = MapChoice.Write(state.Shown, state.Before, off, there)
		PlayerSettings.Set("MapShown", last)
	end
	local was = state.Changed
	state.Changed = function(alone, all)
		was(alone, all)
		state.Save()
	end
	local function Load()
		local text = PlayerSettings.Get("MapShown")
		if text == last then return end
		last, reading = text, true
		local shown, before, places = MapChoice.Read(text)
		state.Shown, state.Before = shown, before
		table.clear(off)
		for key, hidden in places do off[key] = hidden end
		state.Changed(false)
		reading = false
	end
	PlayerSettings.Changed:Connect(Load)
	Load()
end

return MapChoice
