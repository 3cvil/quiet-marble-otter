
local fs = require("./gamefiles")
local luau = require("@lune/luau")

local PhoneOrder = luau.load(fs.readFile("src/ReplicatedStorage/PhoneOrder.luau"), { debugName = "PhoneOrder" })()
local Clean, Read, Write = PhoneOrder.Clean, PhoneOrder.Read, PhoneOrder.Write
local SIZES = { Clock = { 2, 1 }, Money = { 2, 1 }, Rat = { 2, 2 }, Alive = { 2, 1 }, Music = { 4, 1 }, Fortune = { 4, 1 } }

local function Same(got, want, what)
	if got ~= want then error(`{what}: got {got}, wanted {want}`, 2) end
end
local function Row(text) return if text == "" then {} else text:split(",") end


local phone = fs.readFile("src/StarterPlayerScripts/Phone.client.luau")
local count = 0
for name in phone:match("local APPS = (%b{})"):gmatch('{ Name = "(%a+)"') do
	count += 1
	assert(table.find(PhoneOrder.Apps, name), `{name} is not in PhoneOrder.Apps`)
end
Same(#PhoneOrder.Apps, count, "PhoneOrder.Apps")
count = 0
for name, wide, high in fs.readFile("src/ReplicatedStorage/Client/PhoneWidgets.luau"):gmatch("widgets%.(%a+) = {.-Wide = (%d), High = (%d)") do
	count += 1
	assert(table.find(PhoneOrder.Widgets, name), `{name} is not in PhoneOrder.Widgets`)
	Same(`{SIZES[name][1]}x{SIZES[name][2]}`, `{wide}x{high}`, name)
end
Same(#PhoneOrder.Widgets, count, "PhoneOrder.Widgets")


Same(Write(Read("")), PhoneOrder.Start, "start")
Same(Clean(PhoneOrder.Start), PhoneOrder.Start, "start saved")
for _, name in PhoneOrder.Apps do assert(PhoneOrder.Start:find(name, 1, true), name) end


local ODD = { ";", "-", ";-,-,-", "Bank", "Bank,Bank;Bank", "Bank,Messages,Map,Jobs,Crew;", "Clock,Money;Rat", "Nothing;Nope,Bank", "-,-;-,Bank,-,-,Map,-", ";;;", "a;b;Bank", ";Bank,\0,Map",
	(","):rep(600), (";"):rep(600), (";" .. ("-,"):rep(290)), ";bank,BANK, Bank" }
for i, value in ODD do
	local once = Clean(value)
	Same(Clean(once), once, `twice, odd value {i}`)
	local docked, order = Read(once)
	local seen = {}
	for _, list in { docked, order } do
		for at, name in list do
			if name == "-" then
				assert(list == order and at > 1 and at < #list and list[at - 1] ~= "-", `a page break in the wrong place, odd value {i}`)
				continue
			end
			assert(not seen[name], `{name} twice, odd value {i}`)
			assert(table.find(PhoneOrder.Apps, name) or (list == order and table.find(PhoneOrder.Widgets, name)), `{name}, odd value {i}`)
			seen[name] = true
		end
	end
	for _, name in PhoneOrder.Apps do assert(seen[name], `{name} is missing, odd value {i}`) end
	assert(#docked <= PhoneOrder.DOCK_MOST, `dock, odd value {i}`)
end
for _, value in { 5, {}, true, 0 / 0, "", ("x"):rep(PhoneOrder.MAX + 1), ("Bank,"):rep(5000) } do Same(Clean(value), "", "refused") end
Same(Clean(nil), "", "nil")


local all = table.clone(PhoneOrder.Apps)
table.move(PhoneOrder.Widgets, 1, #PhoneOrder.Widgets, #all + 1, all)
local longest = ";" .. table.concat(all, ",-,")
assert(#longest <= PhoneOrder.MAX, `the longest is {#longest}, over MAX`)
Same(Clean(longest), longest, "longest")


local saved = PhoneOrder.Start:gsub(",Grow", ""):gsub(",Jobs", ",OldApp")
local docked, order = Read(saved)
Same(order[#order - 1] .. "," .. order[#order], "Jobs,Grow", "new apps")
assert(not table.find(order, "OldApp"), "an old app stayed")
Same(table.concat(docked, ","), "Bank,Messages,Map,Spoonify", "dock kept")


local function Put(from, name, page, column, row, want)
	local list = Row(from)
	Same(table.concat(PhoneOrder.Put(list, name, SIZES, 2, page, column, row), ","), want, `{name} to page {page}, {column}, {row}`)
	Same(table.concat(list, ","), from, "the list given is left alone")
end
local PAGE = "Bank,Map,Jobs,Crew,Guide,Homes,Cars,Grow"
Put(PAGE, "Bank", 1, 0, 0, PAGE)
Put(PAGE, "Bank", 1, 2, 0, "Map,Jobs,Bank,Crew,Guide,Homes,Cars,Grow")
Put(PAGE, "Grow", 1, 0, 0, "Grow,Bank,Map,Jobs,Crew,Guide,Homes,Cars")
Put(PAGE, "Bank", 1, 3, 1, "Map,Jobs,Crew,Guide,Homes,Cars,Grow,Bank")
Put(PAGE, "Shop", 1, 1, 0, "Bank,Shop,Map,Jobs,Crew,Guide,Homes,Cars,Grow")
Put("Bank,Map", "Bank", 1, 3, 1, "Map,Bank")
Put("Bank,Map,Jobs", "Map", 2, 0, 0, "Bank,Jobs,-,Map")
Put("Bank,Jobs,-,Map", "Map", 2, 0, 0, "Bank,Jobs,-,Map")
Put("Bank,Jobs,-,Map", "Map", 3, 0, 0, "Bank,Jobs,-,Map")
Put("Bank,Jobs,-,Map", "Map", 1, 0, 0, "Map,Bank,Jobs")
Put("Bank", "Bank", 1, 0, 0, "Bank")
Put("Bank,-,Map,-,Jobs", "Map", 2, 0, 0, "Bank,-,Map,-,Jobs")
Put("Music,Bank,Map", "Map", 1, 2, 0, "Map,Music,Bank")

local function Dock(from, app, place, want)
	local got = PhoneOrder.PutInDock(Row(from), app, place)
	Same(got and table.concat(got, ","), want, `{app} in the dock`)
end
Dock("Bank,Map,Jobs", "Crew", 2, "Bank,Crew,Map,Jobs")
Dock("Bank,Map,Jobs", "Crew", 9, "Bank,Map,Jobs,Crew")
Dock("Bank,Map,Jobs,Crew", "Grow", 1, nil)
Dock("Bank,Map,Jobs,Crew", "Crew", 1, "Crew,Bank,Map,Jobs")
Dock("", "Grow", 1, "Grow")
Dock("", "Music", 1, nil)


local random = 7
local function Any(most)
	random = (random * 1103515245 + 12345) % 2 ^ 31
	return random // 65536 % most + 1
end
for _, rows in { 2, 3, 5, 7 } do
	docked, order = Read(PhoneOrder.Start .. ",Clock")
	local things = #docked + #order
	for _ = 1, 400 do
		local name = all[Any(#all)]
		local _, _, sheets = PhoneOrder.Pour(order, SIZES, rows)
		local inDock = if Any(4) == 1 then PhoneOrder.PutInDock(docked, name, Any(5)) else nil
		if inDock then
			docked, order = inDock, PhoneOrder.Lifted(order, name)
		else
			local at = table.find(docked, name)
			if at then table.remove(docked, at) end
			order = PhoneOrder.Put(order, name, SIZES, rows, Any(sheets + 1), Any(4) - 1, Any(rows) - 1)
		end
		order = PhoneOrder.Tidy(order)
		Same(Clean(Write(docked, order)), Write(docked, order), "saved")
		local at = PhoneOrder.Pour(order, SIZES, rows)
		local taken, found = {}, #docked
		for thing, place in at do
			found += 1
			local size = SIZES[thing] or { 1, 1 }
			for column = place[2], place[2] + size[1] - 1 do
				for row = place[3], place[3] + size[2] - 1 do
					local key = `{place[1]} {column} {row}`
					assert(not taken[key] and column < 4 and row < rows, `{thing} at {key}`)
					taken[key] = true
				end
			end
		end
		Same(found, things, "things on the phone")
	end
end
print("phone order ok")
