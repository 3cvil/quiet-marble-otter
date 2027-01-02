


export type Row = { Id: string, Key: string? }

local MenuRows = {}

MenuRows.Start = { "Crew", "Waypoints", "Call a car", "Emotes", "Outfit", "Shop", "Rewards", "Skills", "Races", "Tutorial", "Wiki", "Report", "Escape hell" }
MenuRows.More = { "Phone", "Music", "Map", "Players", "Settings", "Servers", "Invite friends", "Actions", "Controls", "Inventory", "Edit HUD", "Admin" }
MenuRows.Apps = { "Bank", "Messages", "Jobs", "QuikClean", "Spoonify", "Homes", "Cars", "Grow", "Runner", "Market", "Guide", "Customise" }
MenuRows.Pad = { "Map", "Settings", "Controls" }

local LABELS: { [string]: string } = { Runner = "Ober", Market = "Flea market", ["Call a car"] = "Personal vehicle" }
function MenuRows.Label(name: string): string return LABELS[name] or name end

local RENAMED: { [string]: string } = { ["Nearest place"] = "Waypoints" }
local known: { [string]: boolean } = {}
for _, names in { MenuRows.Start, MenuRows.More, MenuRows.Apps } do
	for _, name in names do known[name] = true end
end

local NUMBERS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero" }
MenuRows.Numbers = NUMBERS

MenuRows.Refused = { Escape = true, BackSlash = true, Slash = true, Up = true, Down = true, Return = true, Backspace = true, Unknown = true, None = true } :: { [string]: boolean }


function MenuRows.Read(text: string, pad: boolean?): ({ Row }, { [string]: boolean })
	local halves = text:split(";")
	local rows: { Row }, gone, has = {}, {}, {}
	for _, part in halves[1]:split(",") do
		local pieces = part:split(":")
		local id = RENAMED[pieces[1]] or pieces[1]
		if known[id] and not has[id] then
			has[id] = true
			table.insert(rows, { Id = id, Key = pieces[2] })
		end
	end
	for _, saved in (halves[2] or ""):split(",") do
		local id = RENAMED[saved] or saved
		if known[id] and not has[id] then gone[id] = true end
	end
	for _, id in MenuRows.Start do
		if not has[id] and not gone[id] then table.insert(rows, { Id = id }) end
	end
	for _, id in if pad then MenuRows.Pad else {} do
		if not has[id] and not gone[id] then table.insert(rows, { Id = id }) end
	end
	return rows, gone
end

function MenuRows.Write(rows: { Row }, gone: { [string]: boolean }): string
	local parts, out = {}, {}
	for _, row in rows do table.insert(parts, if row.Key then row.Id .. ":" .. row.Key else row.Id) end
	for id in gone do table.insert(out, id) end
	table.sort(out)
	return table.concat(parts, ",") .. ";" .. table.concat(out, ",")
end


function MenuRows.Clean(value: any, isKey: (string) -> boolean): string
	if type(value) ~= "string" or value == "" or #value > 1000 then return "" end
	local rows, gone = MenuRows.Read(value)
	local used: { [string]: boolean } = {}
	for _, row in rows do
		local key = row.Key
		if not key then continue end
		if used[key] or MenuRows.Refused[key] or not isKey(key) then row.Key = nil else used[key] = true end
	end
	return MenuRows.Write(rows, gone)
end



function MenuRows.Keys(rows: { Row }, refused: { [string]: boolean }): { [number]: string }
	local keys: { [number]: string }, used: { [string]: boolean } = {}, {}
	local function Give(i: number, key: string?): boolean
		if not key or used[key] or refused[key] then return false end
		keys[i], used[key] = key, true
		return true
	end
	for i, row in rows do Give(i, row.Key) end
	local ten = math.min(#rows, 10)
	for i = 1, ten do if not keys[i] then Give(i, NUMBERS[i]) end end
	for i = 1, ten do
		if keys[i] then continue end
		for _, number in NUMBERS do if Give(i, number) then break end end
	end
	return keys
end


function MenuRows.SetKey(rows: { Row }, index: number, key: string)
	local row = rows[index]
	for _, other in rows do
		if other ~= row and other.Key == key then other.Key = row.Key end
	end
	row.Key = if NUMBERS[index] == key then nil else key
end

return MenuRows
