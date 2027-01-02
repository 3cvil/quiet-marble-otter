


local fs, luau = require("./gamefiles"), require("@lune/luau")
local source = string.gsub(fs.readFile("src/StarterPlayerScripts/OldBody.client.luau"), "\r\n", "\n")
local checks = 0
local function Same(got: any, want: any, what: string) checks += 1 if got ~= want then error(`{what}: got {got}, wanted {want}`, 2) end end

local function Signal()
	local listeners = {}
	return { Connect = function(_, f) table.insert(listeners, f) end, Fire = function(_, ...) for _, f in listeners do f(...) end end }
end
local now, later = 0, {}
local task = { delay = function(seconds, f, ...) table.insert(later, { At = now + seconds, Run = f, With = { ... } }) end }
local function Pass(seconds: number)
	now += seconds
	local due = {}
	for i = #later, 1, -1 do if later[i].At <= now then table.insert(due, 1, table.remove(later, i)) end end
	for _, one in due do one.Run(table.unpack(one.With)) end
end

local list = {}
local Players = { PlayerAdded = Signal(), PlayerRemoving = Signal(), GetPlayers = function() return list end }
local function Person() return { Parent = Players, CharacterAdded = Signal(), CharacterRemoving = Signal() } :: any end
local function Body() return { Parent = "workspace", Gone = 0, Destroy = function(self) self.Gone += 1 self.Parent = nil end } :: any end
local function Out(player)
	local body = player.Character
	player.CharacterRemoving:Fire(body)
	player.Character, body.Parent = nil, nil
	return body
end
local function In(player, body)
	body.Parent, player.Character = "workspace", body
	player.CharacterAdded:Fire(body)
	return body
end
local function Join() local player = Person() table.insert(list, player) Players.PlayerAdded:Fire(player) return player end

local me, here = Person(), Person()
Players.LocalPlayer, list = me, { me, here }
luau.load(source, { debugName = "OldBody", environment = setmetatable({ task = task, game = { GetService = function() return Players end } }, { __index = getfenv() }) })()
local joined = Join()

for name, player in { me = me, ["somebody already here"] = here, ["somebody who joined"] = joined } do
	In(player, Body())
	local old = Out(player)
	local new = In(player, Body())
	Pass(29) Same(old.Gone, 0, name .. ": kept at first")
	Pass(1) Same(old.Gone, 1, name .. ": gone after 30 s")
	Pass(60) Same(new.Gone, 0, name .. ": the new one stays")
end

local mine = Out(me)
Pass(30) Same(mine.Gone, 1, "mine goes with no new one yet (the main menu)")

local far = Out(here)
Pass(300) Same(far.Gone, 0, "out of sight: kept")
In(here, far) Same(far.Gone, 0, "the same one back: kept")
Pass(300) Same(far.Gone, 0, "and still kept later")
Out(here) Pass(10) In(here, far) Pass(300) Same(far.Gone, 0, "away for a moment: kept")
Out(here) Pass(300)
In(here, Body()) Same(far.Gone, 1, "a new one at last: the old one goes")

In(joined, Body())
local still = joined.Character
joined.CharacterRemoving:Fire(still) joined.Character = nil
In(joined, Body())
Pass(30) Same(still.Gone, 0, "still in the world: left alone")
still.Parent = nil
Out(joined) In(joined, Body()) Same(still.Gone, 1, "and gone once it's out")


local early, last = Out(here), Out(joined)
Pass(60) Same(early.Gone, 0, "still here, no new one: kept")
Players.PlayerRemoving:Fire(here) here.Parent = nil
Pass(30) Same(early.Gone, 1, "left: the one waiting goes")
In(joined, last)
Players.PlayerRemoving:Fire(joined) joined.Parent, last.Parent = nil, nil
Pass(30) Same(last.Gone, 1, "left with no word of the body: it goes")

print(`oldbody: {checks} checks`)
