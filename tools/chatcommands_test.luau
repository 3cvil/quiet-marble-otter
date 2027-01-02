



local fs, luau = require("./gamefiles"), require("@lune/luau")

local function Load(path: string, environment: any?): any
	return luau.load(fs.readFile(path), { debugName = path, environment = environment or {} })()
end
local ChatCommands = Load("src/ReplicatedStorage/Client/ChatCommands.luau")
local MenuRows = Load("src/ReplicatedStorage/MenuRows.luau")
local AnimationOrder = Load("src/ReplicatedStorage/AnimationOrder.luau")

local emotes = { { Name = "Hands up", Value = "Hands up", Note = "Others can rob you" } }
local names = {}
for _, level in AnimationOrder do
	for _, emote in level do
		table.insert(emotes, { Name = emote[1], Value = emote[1] })
		table.insert(names, emote[1])
	end
end
do
	local top = 0
	for level, list in AnimationOrder do
		top = math.max(top, tonumber(level) :: number)
		assert(level == "0" or #list == 1, `level {level} unlocks {#list} emotes at once`)
	end
	assert(top == 100, `the last emote is at level {top}`)
end
local places = { { Name = "Off", Also = { "clear", "none", "stop", "remove" }, Value = false } }
for _, kind in { "ATM", "Guns", "Shop", "Barber", "Laundromat", "Cars", "Housing", "Scrap", "Gym" } do
	local words = ChatCommands.Places[kind]
	table.insert(places, { Name = words[1], Also = { table.unpack(words, 2) }, Value = kind })
end
table.insert(places, { Name = "Mo' Guns & Ammo", Value = "Mo" })
local function Choices(kind: string): any
	return if kind == "Emote" then emotes elseif kind == "Place" then places elseif kind == "Player" then { { Name = "BuilderMan", Also = { "Dave" }, Value = 1 } } else {}
end
local function Read(text: string): any return ChatCommands.Read(text, Choices) end
local function Is(text: string, command: string, value: any?)
	local line = Read(text)
	assert(not line.Problem and not line.Missing and line.Command, `{text}: {line.Problem or "nothing"}`)
	assert(line.Command.Name == command, `{text} is /{line.Command.Name}, wanted /{command}`)
	local got = if line.Choice then line.Choice.Value else line.Amount
	assert(got == value, `{text}: {got}, wanted {value}`)
end



for text, command in { ["/map"] = "map", ["  /MAP  "] = "map", ["/ map"] = "map", ["/inv"] = "inventory", ["/setting"] = "settings", ["/home"] = "homes", ["/cmds"] = "commands", ["/map now"] = "map", ["/help"] = "commands" } do
	Is(text, command)
end
Is("/waypoint atm", "waypoint", "ATM") Is("/wp ATM", "waypoint", "ATM") Is("/gps gun shop", "waypoint", "Guns") Is("/wp gunshop", "waypoint", "Guns") Is("/waypoint gun store", "waypoint", "Guns")
Is("/wp barbr", "waypoint", "Barber") Is("/wp hair", "waypoint", "Barber") Is("/wp laundry", "waypoint", "Laundromat") Is("/wp mo guns", "waypoint", "Mo") Is("/wp cash machine", "waypoint", "ATM")
Is("/waypoint off", "waypoint", false) Is("/wp clear", "waypoint", false) Is("/wp gym", "waypoint", "Gym")
Is("/deposit 50", "deposit", 50) Is("/deposite 50", "deposit", 50) Is("/dep all", "deposit", "all") Is("/deposit $1,250", "deposit", 1250) Is("/withdraw 2.5k", "withdraw", 2500) Is("/withdrawl max", "withdraw", "all")
Is("/hands up", "hands", true) Is("/hands down", "hands", false) Is("/hands", "hands") Is("/handsup", "hands") Is("/surrender", "hands")
Is("/thriller", "emote", "Thriller") Is("/e thriller", "emote", "Thriller") Is("/emote noob dance", "emote", "Noob Dance") Is("/noob dance", "emote", "Noob Dance") Is("/noob", "emote", "Noob Dance") Is("/e fresh", "emote", "Fresh")
Is("/noobdance", "emote", "Noob Dance") Is("/e pp", "emote", "PP Music") Is("/e l", "emote", "Loud Laugh") Is("/you are done", "emote", "You. Are. Done") Is("/e hands up", "emote", "Hands up") Is("/emotes", "emotes")
Is("/w BuilderMan hi there", "w") Is("/mute BuilderMan", "mute") Is("/whisper x", "w")
for _, text in { "/deposit", "/wp", "/waypoint  ", "/withdraw", "/e", "/emote", "/e list" } do assert(Read(text).Missing, text .. " should ask for the rest") end

local function Wrong(text: string, says: string)
	local problem = Read(text).Problem
	assert(problem == says, `{text}: {problem}, wanted {says}`)
	assert(#problem <= 60, text .. ": too many words")
end
Wrong("/wayponit", "No /wayponit. Try /waypoint") Wrong("/setings", "No /setings. Try /settings") Wrong("/zzzqqq", "No /zzzqqq.") Wrong("/wp narnia", 'No place "narnia"') Wrong("/e moonwalk", 'No emote "moonwalk"')
for _, amount in { "-5", "0", "0.4", "nan", "inf", "-inf", "1e9", "0x10", "5 5x", "ten", "99999999999999", "1.2.3", "k", "$", "--5", "2b" } do
	assert(Read("/deposit " .. amount).Problem, amount .. " was taken as an amount")
	assert(not Read("/deposit " .. amount).Amount, amount .. " got through")
end

for _, odd in { "/", "//", "/ ", "", "   ", "/%", "/%d+", "/[", "/wp %", "/wp (", "/e .", "/\0", "/" .. ("a"):rep(5000), "/wp " .. ("b "):rep(3000), "/é", "/hands sideways", "/;ban me" } do
	local line = Read(odd)
	assert(line.Problem or line.Command, "nothing to say to " .. odd:sub(1, 20))
	assert(#(line.Problem or "") <= 70, "a long answer to " .. odd:sub(1, 20))
	ChatCommands.Suggest(odd, Choices)
	ChatCommands.Enter(odd, {}, nil, Choices)
end
assert(ChatCommands.IsCommand("/map") and ChatCommands.IsCommand("  /zzz") and not ChatCommands.IsCommand("and/or") and not ChatCommands.IsCommand("/ 10") and not ChatCommands.IsCommand(";ban x"))



local function Rows(text: string): { string }
	local list = {}
	for _, row in ChatCommands.Suggest(text, Choices) do table.insert(list, row.Text) end
	return list
end
local function First(text: string, wanted: { string })
	local got = Rows(text)
	for i, want in wanted do assert(got[i] == want, `{text}: {i} is "{got[i]}", wanted "{want}"`) end
end
assert(#Rows("/") >= #ChatCommands.List, "/ alone lists them all")
First("/w", { "/w " }) First("/wa", { "/waypoint " }) First("/way", { "/waypoint " }) First("/wp", { "/waypoint " }) First("/dep", { "/deposit " }) First("/deposite", { "/deposit " }) First("/ma", { "/map" })
First("/wayponit", { "/waypoint " }) First("/thr", { "/thriller" }) First("/hands", { "/hands " }) First("/ph", { "/phone" }) First("/emo", { "/emotes", "/emote " })
First("/waypoint ", { "/waypoint off", "/waypoint atm", "/waypoint gun shop" }) First("/wp a", { "/wp atm" }) First("/wp gu", { "/wp gun shop" }) First("/waypoint bar", { "/waypoint barber" })
First("/deposit ", { "/deposit all", "/deposit 100" }) First("/deposit 5", { "/deposit 500", "/deposit 5000" }) First("/hands ", { "/hands up", "/hands down" }) First("/hands u", { "/hands up" })
First("/e ", { "/e hands up" }) First("/e thr", { "/e thriller" }) First("/noob d", { "/noob dance" }) First("/w bui", { "/w BuilderMan " }) First("/mute dave", { "/mute BuilderMan " })
assert(#Rows("/e ") == #emotes, "every emote is offered") assert(#Rows("/waypoint ") == #places, "every place is offered")
assert(#Rows("/map ") == 0 and #Rows("/zzzqqq") == 0 and #Rows("/deposit 37") == 0)

for _, start in { "/", "/waypoint ", "/deposit ", "/withdraw ", "/hands ", "/e " } do
	for _, row in ChatCommands.Suggest(start, Choices) do
		local line = Read(row.Text)
		assert(not line.Problem, `{row.Text}: {line.Problem}`)
		if not line.Command.Roblox then assert((line.Missing == nil) == row.Ready, row.Text .. ": ready to send, or not") end
	end
end



local function Enter(text: string, picked: number?): (string, boolean)
	return ChatCommands.Enter(text, ChatCommands.Suggest(text, Choices), picked, Choices)
end
local function Enters(text: string, picked: number?, becomes: string, sent: boolean)
	local got, ready = Enter(text, picked)
	assert(got == becomes and ready == sent, `{text}: "{got}" {ready}`)
end
Enters("/map", nil, "/map", true) Enters("/wp atm", nil, "/wp atm", true) Enters("/deposit 37", nil, "/deposit 37", true) Enters("/deposit", nil, "/deposit ", false) Enters("/wp ", 2, "/wp atm", true)
Enters("/deposit -50", nil, "/deposit -50", true) Enters("/withdraw .5", nil, "/withdraw .5", true) Enters("/han", nil, "/hands ", false) Enters("/re", nil, "/rewards", false) Enters("hello", nil, "hello", true)
assert(#Rows("hello") == 0 and #Rows("map") == 0 and #Rows("") == 0, "suggestions without a slash")
Wrong("/ha", "No /ha. Try /hands") Is("/clean", "emote", "Clean Groove") Is("/take", "emote", "Take the L")
Enters("/setings", nil, "/settings", false) Enters("/zzzqqq", nil, "/zzzqqq", true) Enters("/way", 1, "/waypoint ", false) Enters("/hands", nil, "/hands", true) Enters("/e list", nil, "/e ", false)



local ROBLOX = { "/whisper", "/w", "/mute", "/m", "/unmute", "/um", "/team", "/t", "/?", "/version", "/v", "/console", "/clear", "/cls" }
local menus = { ["Interaction Menu"] = true }
for _, list in { MenuRows.Start, MenuRows.More, MenuRows.Apps } do for _, name in list do menus[name] = true end end
local seen = {}
for _, command in ChatCommands.List do
	assert(command.Name:match("^%l+$"), command.Name)
	for _, name in { command.Name, table.unpack(command.Also or {}) } do
		assert(not seen[name], name .. " is there twice")
		assert(name:match("^%l+$"), name .. ": small letters only")
		seen[name] = true
	end
	assert(command.Roblox or (command.Menu == nil) ~= (command.Do == nil), command.Name .. " does nothing, or two things")
	if command.Menu then
		assert(menus[command.Menu], command.Name .. ": no menu " .. command.Menu)
		assert(command.Menu ~= "Admin", "staff's menu is offered to everyone")
	end
end
for _, word in { "admin", "kick", "ban", "fly", "noclip", "god", "give", "bring", "tp", "jail", "freeze", "spectate", "esp" } do assert(not seen[word], word .. " is staff's") end

local reached = {}
for _, command in ChatCommands.List do if command.Menu then reached[command.Menu] = true end end
for name in menus do assert(reached[name] or name == "Admin" or name == "Tutorial" or name == "Escape hell", "no command opens " .. name) end

local heard, shown = {}, 0
for _, alias in ChatCommands.Aliases(names) do
	assert(alias.Primary:match("^/%w") and alias.Primary ~= alias.Secondary, alias.Primary)
	for _, name in { alias.Primary, alias.Secondary } do
		if name == "" then continue end
		assert(not heard[name], name .. " is given to Roblox twice")
		assert(not table.find(ROBLOX, name), name .. " is Roblox's own")
		assert(name == name:lower(), name)
		heard[name] = true
		local line = Read(name)
		assert(not line.Problem, `{name}: {line.Problem}`)
	end
	if alias.Shown then shown += 1 end
end
for _, name in { "/map", "/deposite", "/wp", "/e", "/emote", "/hands", "/handsup", "/noob dance", "/noob", "/noobdance", "/thriller" } do assert(heard[name], "Roblox isn't told of " .. name) end

print(`chatcommands ok: {#ChatCommands.List} commands, {shown} offered by Roblox`)
