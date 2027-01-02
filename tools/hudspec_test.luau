
local fs = require("./gamefiles")
local luau = require("@lune/luau")

local function Load(name, modules)
	local fake = { Parent = { WaitForChild = function(_, child) return assert(modules[child], child) end } }
	return luau.load(fs.readFile(`src/ReplicatedStorage/{name}.luau`), { debugName = name, environment = { script = fake, require = function(module) return module end } })()
end
local MenuRows = Load("MenuRows", {})
local HudSpec = Load("HudSpec", { MenuRows = MenuRows })
local Clean, Read, Write = HudSpec.Clean, HudSpec.Read, HudSpec.Write

local function Same(got, want, what)
	if got ~= want then error(`{what}: got {got}, wanted {want}`, 2) end
end


local gos = {}
for _, id in HudSpec.Order do
	if HudSpec.Widgets[id].Action and #gos < 7 then table.insert(gos, id .. ":v=1") end
end
local seven = "1;" .. table.concat(gos, ";")
local ODD = { 5, {}, true, "", "1", "1;", "2;x", "2;Health:s=120", ("x"):rep(5000), "1;" .. ("Health:s=120;"):rep(300), "1;Health:a=99,x=1,y=1", "1;Health:a=8,x=nan,y=0", "1;Health:s=1e9",
	"1;Health:s=0x9", "1;Health:a=8", "1;Health:a=8,x=5", "1;Health:s=120;Health:s=130", "1;Nothing:s=120", "1;Health:c=12", "1;Health:c=gggggg",
	"1;Icons:v=0", "1;Compass:v=0", "1;Stick:a=1,x=0,y=0,h=1", "1;Health:a=8,x=-0,y=-90", "1;Map:g=0,m=0,p=0", "1;:::;;,,==", "1;Health:s=-5", seven }
Same(Clean(nil), "", "nil")
for i, value in ODD do
	local once = Clean(value)
	Same(Clean(once), once, `twice, odd value {i}`)
end
for _, case in {
	{ "1;Health:a=8,x=0,y=-90,s=120,o=80,c=6cc070,k=2;Level:v=0;GoPhone:a=6,x=-20,y=0,v=1", "1;Health:a=8,x=0,y=-90,s=120,o=80,c=6CC070,k=2;Level:v=0;GoPhone:a=6,x=-20,y=0,v=1" },
	{ "2;Health:s=120", "" }, { "1;Health:a=99,x=1,y=1", "1;Health:a=9,x=1,y=1" }, { "1;Health:a=8,x=nan,y=0", "" }, { "1;Health:s=1e9", "" }, { "1;Health:s=0x9", "" },
	{ "1;Health:a=8,x=5", "" }, { "1;Health:s=120;Health:s=130", "1;Health:s=120" }, { "1;Nothing:s=120", "" }, { "1;Health:c=12", "" },
	{ "1;Icons:v=0", "" }, { "1;Compass:v=0", "" }, { "1;Stick:a=1,x=0,y=0,h=1", "1;Stick:h=1" }, { "1;Health:a=8,x=-0,y=-90", "1;Health:a=8,x=0,y=-90" },
	{ "1;Level:s=120;Health:s=120", "1;Health:s=120;Level:s=120" }, { "1;Health:s=5", "1;Health:s=70" }, { "1;Crew:o=50,c=FFFFFF,k=2", "" },
	{ "1;Health:s=100,o=100,k=1,v=1,n=1,t=0;Clock:v=0;Map:z=1", "" }, { "1;Health:n=0;Clock:v=1;Map:z=0", "1;Health:n=0;Map:z=0;Clock:v=1" },
	{ "1;Map:f=2;Crew:f=1;Keys:f=0", "1;Map:f=2;Crew:f=1" }, { "1;Keys:f=2", "1;Keys:f=2" }, { "1;Map:f=9;Crew:f=2;Health:f=1", "1;Map:f=2;Crew:f=1" },
	{ "1;Map:g=0,m=0,p=0", "" }, { seven, "1;" .. table.concat(gos, ";", 1, 6) },
} do
	Same(Clean(case[1]), case[2], case[1])
end


for _, value in { "1;" .. ("a"):rep(3990), "1;Health:" .. ("a"):rep(3980), "1;Health:a=" .. ("1"):rep(3980), "1;" .. (";"):rep(3990), "1;Health:" .. ("n=1,"):rep(990) } do
	local start = os.clock()
	Clean(value)
	local took = os.clock() - start
	assert(took < 0.05, `{value:sub(1, 12)} took {took} s`)
end


local full = {}
for id, spec in HudSpec.Widgets do
	local own = { a = 9, x = -4000, y = -4000, s = spec.Size[2], o = 20, c = "FFFFFF", k = if spec.Styles then #spec.Styles else nil, v = if spec.Extra then 1 else 0 }
	for _, option in spec.Options or {} do own[option.Key] = if (option.Default or 0) == 0 then #option.Values - 1 else 0 end
	full[id] = own
end
local biggest = #Write(full)
assert(biggest <= HudSpec.MAX, `the biggest layout is {biggest}, over MAX`)
assert(#Clean(Write(full)) > biggest / 2, "the biggest layout was thrown away")


local count = 0
for id, spec in HudSpec.Widgets do
	count += 1
	assert(id:match("^%a+$"), id)
	assert(table.find(HudSpec.Order, id), `{id} is not in Order`)
	local used = { a = true, x = true, y = true, s = true, o = true, c = true, k = true, v = true }
	for _, option in spec.Options or {} do
		assert(option.Key:match("^%l$") and not used[option.Key], `{id} {option.Key}`)
		used[option.Key] = true
	end
end
Same(#HudSpec.Order, count, "Order")


for _, device in { "Pc", "Phone", "Tablet" } do
	for _, name in { "Default", "Small", "Large", "Bare", "Left hand" } do
		local text = Write(HudSpec.Preset(name, device, {}))
		Same(Clean(text), text, `{name} on {device}`)
		for id in Read(text) do assert(HudSpec.For(id, device), `{name} on {device} has {id}`) end
	end
	Same(Write(HudSpec.Preset("Default", device, Read("1;Health:s=120"))), "", "Default")
end
local left = HudSpec.Preset("Left hand", "Phone", Read("1;Health:s=120"))
Same(Write(left), "1;Health:s=120;Stick:h=1", "Left hand")
Same(Write(HudSpec.Preset("Left hand", "Phone", left)), "1;Health:s=120", "Left hand and back")
assert(HudSpec.Locked("Toolbar", "Phone") and not HudSpec.Locked("Toolbar", "Pc") and HudSpec.Locked("Icons", "Pc") and not HudSpec.Locked("Health", "Phone"))
assert(HudSpec.For("Keys", "Pc") and not HudSpec.For("Keys", "Tablet") and not HudSpec.For("Fire", "Pc") and HudSpec.For("Map", "Phone") and not HudSpec.For("Nothing", "Pc"))

print(`HudSpec ok: {count} widgets, biggest layout {biggest} of {HudSpec.MAX}`)
