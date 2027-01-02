


local fs = require("./gamefiles")
local luau = require("@lune/luau")

local client = string.gsub(fs.readFile("src/StarterPlayerScripts/MapClient.client.luau"), "\r\n", "\n")
local every = client:match("\n(local PHONE_EVERY = [^\n]*)")
local away = client:match("\n(\tif not shown or mini%.Folded then\n.-\n\tend)\n")
local rest = client:match("\n(\tlocal drew = .-if mini%.Since > 0 then return end)\n")
assert(every and away and rest, "the lines that decide it have moved")


local function Map(touch: boolean)
	local mini: any = { Folded = false }
	local Frame = luau.load(`{every}\nreturn function(dt, shown)\n{away}\n{rest}\n\treturn dt\nend`, { environment = {
		mini = mini, UIStyle = { Touch = function() return touch end },
	} })()
	return Frame, mini
end

math.randomseed(7)
for _, case in { { 10, 2 }, { 15, 2 }, { 20, 2 }, { 25, 2 }, { 29, 2 }, { 30, 2 }, { 31, 2 }, { 40, 2 }, { 45, 2 }, { 50, 2 }, { 60, 2 }, { 90, 3 }, { 120, 4 } } do
	local fps, gap = case[1], case[2]
	for _, wobble in { 0, 0.05 } do
		local Frame = Map(true)
		local drawn, last, time, told = 0, nil, 0, 0
		for i = 1, fps * 20 do
			local dt = 1 / fps * (1 + wobble * (2 * math.random() - 1))
			time += dt
			local given = Frame(dt, true)
			if not given then continue end
			assert(not last or i - last == gap, `{fps} a second: a gap of {last and i - last} frames, not {gap}`)
			drawn, last, told = drawn + 1, i, told + given
		end
		assert(drawn / time < 31, `{fps} a second: drawn {drawn / time} times a second`)
		assert(math.abs(told - time) < gap * 1.1 / fps, `{fps} a second: the zoom lost time`)
	end
end

local Frame, mini = Map(true)
assert(Frame(0.05, true) and not Frame(0.05, true), "the first frame isn't drawn, or the second is")
Frame(0.05, false)
assert(Frame(0.05, true), "not drawn at once when it comes back")
mini.Folded = true
assert(not Frame(0.05, true), "drawn while folded")
mini.Folded = false
assert(Frame(0.05, true), "not drawn at once when it's unfolded")

for _, fps in { 15, 60, 240 } do
	local Pc = Map(false)
	for _ = 1, 100 do assert(Pc(1 / fps, true) == 1 / fps, `a PC rested at {fps} a second`) end
end

print("minimaprate_test ok")
