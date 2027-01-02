

local fs = require("./gamefiles")
local luau = require("@lune/luau")

local MagRounds = luau.load(fs.readFile("src/ReplicatedStorage/Client/MagRounds.luau"), { debugName = "MagRounds" })()
local function Same(got: any, want: any, what: string)
	if got ~= want then error(`{what}: got {got}, wanted {want}`, 2) end
end


Same(MagRounds.InMagazine(10, true), 9, "loaded and chambered")
Same(MagRounds.InMagazine(10, false), 10, "loaded, not racked")
Same(MagRounds.InMagazine(1, true), 0, "last round is in the chamber")
Same(MagRounds.InMagazine(0, true), 0, "empty")


Same(MagRounds.After(20, 30, 50), 50, "topped up")
Same(MagRounds.After(20, 5, 50), 25, "only five to load")
Same(MagRounds.After(0, 500, 50), 50, "never more than a magazine")


Same(MagRounds.Shown(50, 50, 55), 55, "full")
Same(MagRounds.Shown(0, 50, 55), 0, "none")
Same(MagRounds.Shown(1, 50, 55), 2, "one left still shows")
Same(MagRounds.Shown(60, 50, 55), 55, "over full")
Same(MagRounds.Shown(5, 0, 55), 0, "no size yet")
for left = 1, 50 do
	local step = MagRounds.Shown(left, 50, 55) - MagRounds.Shown(left - 1, 50, 55)
	if step < 1 or step > 2 then error(`P90 at {left}: {step} rounds in one shot`) end
end


Same(MagRounds.Spent(0, 5, 4, true, 5), 1, "one fired")
Same(MagRounds.Spent(1, 4, 2, true, 5), 3, "two fired between looks")
Same(MagRounds.Spent(2, 3, 0, false, 5), 0, "unloaded")
Same(MagRounds.Spent(5, 0, 3, false, 5), 0, "reloaded with three")
Same(MagRounds.Spent(2, 3, 3, false, 5), 2, "nothing happened")


local function Cylinder(live: number, spent: number): string
	local text = ""
	for _, holds in MagRounds.Chambers(8, live, spent) do text ..= string.sub(holds, 1, 1) end
	return text
end
Same(Cylinder(5, 0), "elllllee", "full")
Same(Cylinder(4, 1), "slllleee", "one fired: the cylinder has turned one on")
Same(Cylinder(3, 2), "sllleees", "two fired")
Same(Cylinder(0, 5), "seeessss", "all fired")
Same(Cylinder(0, 0), "eeeeeeee", "emptied")
for fired = 0, 5 do
	local _, live = string.gsub(Cylinder(5 - fired, fired), "l", "")
	local _, spent = string.gsub(Cylinder(5 - fired, fired), "s", "")
	Same(live, 5 - fired, "live rounds")
	Same(spent, fired, "empty cases")
end


for _, name in { "MagazineRounds.client", "GunPoses.client" } do
	luau.compile(fs.readFile(`src/StarterPlayerScripts/{name}.luau`))
end
print("magrounds: all good")
