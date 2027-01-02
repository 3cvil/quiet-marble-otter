--!strict









export type Command = { Name: string, Also: { string }?, Menu: string?, Do: string?, Arg: string?, Loose: boolean?, Roblox: boolean? }
export type Choice = { Name: string, Also: { string }?, Note: string?, Value: any }
export type Choices = (kind: string) -> { Choice }
export type Line = { Command: Command?, Choice: Choice?, Amount: (number | string)?, Missing: boolean?, Problem: string? }
export type Row = { Text: string, Show: string, Note: string?, Ready: boolean }

local ChatCommands = {}

local EMOTE: Command = { Name = "emote", Also = { "e", "dance" }, Do = "Emote", Arg = "Emote" }
ChatCommands.List = {
	{ Name = "waypoint", Also = { "wp", "way", "gps", "route", "goto", "waypont", "waypoit" }, Do = "Waypoint", Arg = "Place" },
	{ Name = "map", Menu = "Map" },
	{ Name = "phone", Also = { "mobile" }, Menu = "Phone" },
	{ Name = "deposit", Also = { "deposite", "dep", "payin", "diposit" }, Do = "Deposit", Arg = "Amount" },
	{ Name = "withdraw", Also = { "withdrawl", "withdrawal", "wd", "takeout", "widthdraw" }, Do = "Withdraw", Arg = "Amount" },
	{ Name = "bank", Also = { "balance", "money" }, Menu = "Bank" },
	{ Name = "emotes", Also = { "dances" }, Menu = "Emotes" },
	EMOTE,
	{ Name = "hands", Also = { "handsup", "surrender" }, Do = "Hands", Arg = "Hands", Loose = true },
	{ Name = "inventory", Also = { "inv", "bag", "items", "inventry" }, Menu = "Inventory" },
	{ Name = "settings", Also = { "setting", "options" }, Menu = "Settings" },
	{ Name = "crew", Also = { "gang", "crews" }, Menu = "Crew" },
	{ Name = "shop", Also = { "store", "robux" }, Menu = "Shop" },
	{ Name = "outfit", Also = { "outfits", "clothes" }, Menu = "Outfit" },
	{ Name = "cars", Also = { "car", "garage" }, Menu = "Cars" },
	{ Name = "callcar", Also = { "spawncar" }, Menu = "Call a car" },
	{ Name = "homes", Also = { "home", "house", "houses" }, Menu = "Homes" },
	{ Name = "jobs", Also = { "job", "work" }, Menu = "Jobs" },
	{ Name = "skills", Also = { "skill" }, Menu = "Skills" },
	{ Name = "rewards", Also = { "reward", "daily" }, Menu = "Rewards" },
	{ Name = "races", Also = { "race" }, Menu = "Races" },
	{ Name = "music", Also = { "radio", "song" }, Menu = "Music" },
	{ Name = "spoonify", Also = { "spotify" }, Menu = "Spoonify" },
	{ Name = "messages", Also = { "message", "texts", "sms" }, Menu = "Messages" },
	{ Name = "players", Also = { "leaderboard", "scoreboard" }, Menu = "Players" },
	{ Name = "invite", Also = { "friends" }, Menu = "Invite friends" },
	{ Name = "servers", Also = { "server" }, Menu = "Servers" },
	{ Name = "waypoints", Also = { "places" }, Menu = "Waypoints" },
	{ Name = "guide", Also = { "goals", "tutorial" }, Menu = "Guide" },
	{ Name = "wiki", Menu = "Wiki" },
	{ Name = "controls", Also = { "keys", "keybinds" }, Menu = "Controls" },
	{ Name = "actions", Menu = "Actions" },
	{ Name = "menu", Menu = "Interaction Menu" },
	{ Name = "hud", Also = { "edithud" }, Menu = "Edit HUD" },
	{ Name = "quikclean", Also = { "wash" }, Menu = "QuikClean" },
	{ Name = "grow", Menu = "Grow" },
	{ Name = "ober", Also = { "order", "delivery", "runner" }, Menu = "Runner" },
	{ Name = "market", Also = { "flea", "fleamarket", "prices" }, Menu = "Market" },
	{ Name = "customise", Also = { "customize", "wallpaper" }, Menu = "Customise" },
	{ Name = "report", Menu = "Report" },
	{ Name = "commands", Also = { "cmds", "cmd", "command", "help" }, Do = "Commands" },
	{ Name = "w", Also = { "whisper" }, Roblox = true, Arg = "Player" },
	{ Name = "mute", Roblox = true, Arg = "Player" },
	{ Name = "unmute", Roblox = true, Arg = "Player" },
} :: { Command }

local AMOUNTS: { Choice } = {}
for _, name in { "all", "100", "500", "1000", "5000" } do table.insert(AMOUNTS, { Name = name, Value = name }) end
local HANDS: { Choice } = { { Name = "up", Value = true }, { Name = "down", Value = false } }


ChatCommands.Places = {
	ATM = { "ATM", "cash machine", "cashpoint", "bank" },
	Guns = { "Gun shop", "guns", "gun store", "ammo", "weapons" },
	Shop = { "Clothes", "clothing", "jewellery", "jewelry", "jeweller", "jeweler", "outfits" },
	Barber = { "Barber", "barbershop", "hair", "haircut" },
	Surgery = { "Surgery", "plastic surgery", "face" },
	Laundromat = { "Laundromat", "launderette", "laundrette", "laundry", "wash" },
	Cars = { "Cars & motorbikes", "vehicle dealership", "car dealer", "dealership", "cars", "motorbikes" },
	Bikes = { "Bike store", "bikes", "bicycles", "bike shop", "bmx" },
	Tuning = { "Car tuning", "customs", "tuning", "mechanic", "garage" },
	Lockers = { "Lockers", "storage lockers", "storage" },
	Housing = { "Housing", "homes", "house" },
	Scrap = { "Scrap dealer", "scrapyard" },
	Job = { "Porch pirate", "parcels" },
	Fun = { "Things to do", "fun", "activities" },
	Gym = { "Gym" },
	Food = { "Food", "eat", "restaurant" },
	Wok = { "Food orders", "wok" },
	Nails = { "Nails", "nail salon" },
	Boats = { "Boats", "jet ski", "jetski" },
	Skydive = { "Skydiving", "parachute", "helipad" },
	Meet = { "Car meet", "meet" },
	Supplies = { "Food & supplies", "supplies", "groceries" },
	Subway = { "Subway", "metro", "train" },
	Market = { "Flea market", "market" },
	Delivery = { "Box delivery", "delivery" },
	Ober = { "Ober HQ", "ober", "drones" },
	Homeless = { "Homeless people" },
	CardSeller = { "Card seller", "card dealer", "card man" },
} :: { [string]: { string } }




function ChatCommands.IsCommand(text: string): boolean
	return string.match(text, "^%s*/%a") ~= nil
end


ChatCommands.Unsaid = function(_: string): boolean return false end

local function Simple(text: string): string
	return (string.gsub(string.lower(text), "[^%w]", ""))
end
ChatCommands.Simple = Simple


local function Distance(a: string, b: string): number
	local rows: { { number } } = {}
	for i = 0, #a do
		rows[i] = { [0] = i }
		for j = 1, #b do
			if i == 0 then rows[0][j] = j continue end
			local same = string.byte(a, i) == string.byte(b, j)
			local least = math.min(rows[i - 1][j] + 1, rows[i][j - 1] + 1, rows[i - 1][j - 1] + (if same then 0 else 1))
			if i > 1 and j > 1 and string.byte(a, i) == string.byte(b, j - 1) and string.byte(a, i - 1) == string.byte(b, j) then
				least = math.min(least, rows[i - 2][j - 2] + 1)
			end
			rows[i][j] = least
		end
	end
	return rows[#a][#b]
end
local function Slack(word: string): number return if #word >= 7 then 2 elseif #word >= 4 then 1 else 0 end
local MOST_TYPED = 60


local function Rank(names: { string }, typed: string): number?
	local best: number? = nil
	local function At(rank: number) best = math.min(best or rank, rank) end
	for _, name in names do
		local simple = Simple(name)
		if simple == "" then continue
		elseif simple == typed then At(1)
		elseif string.sub(simple, 1, #typed) == typed then At(2)
		elseif #typed >= 3 and string.find(simple, typed, 1, true) then At(3)
		elseif Distance(simple, typed) <= Slack(typed) then At(4) end
	end
	return best
end
local function Names(of: { Name: string, Also: { string }? }): { string }
	local names = { of.Name }
	for _, other in of.Also or {} do table.insert(names, other) end
	return names
end


local function Matching(choices: { Choice }, typed: string, worst: number): { Choice }
	local simple = Simple(string.sub(typed, 1, MOST_TYPED))
	if simple == "" then return if string.match(typed, "%S") then {} else choices end
	local ranked: { { any } } = {}
	for i, choice in choices do
		local rank = Rank(Names(choice), simple)
		if rank and rank <= worst then table.insert(ranked, { rank, i, choice }) end
	end
	table.sort(ranked, function(a, b) return if a[1] ~= b[1] then a[1] < b[1] else a[2] < b[2] end)
	local list = {}
	for _, entry in ranked do table.insert(list, entry[3]) end
	return list
end
ChatCommands.Matching = Matching

local function ByWord(word: string): Command?
	for _, command in ChatCommands.List do
		if command.Name == word or (command.Also and table.find(command.Also, word)) then return command end
	end
	return nil
end


local function Starts(body: string): boolean
	local typed = string.lower(body)
	for _, command in ChatCommands.List do
		for _, name in Names(command) do
			if string.sub(name, 1, #typed) == typed then return true end
		end
	end
	return false
end


function ChatCommands.Amount(text: string): (number | string)?
	local typed = string.lower((string.gsub(text, "[%s,%$]", "")))
	if typed == "all" or typed == "max" or typed == "everything" then return "all" end
	local digits, times = string.match(typed, "^(%d+%.?%d*)([km]?)$")
	if not digits or #digits > 12 then return nil end
	local amount = math.floor((tonumber(digits) :: number) * (if times == "k" then 1e3 elseif times == "m" then 1e6 else 1))
	return if amount >= 1 and amount <= 1e9 then amount else nil
end

local function ChoicesOf(kind: string, choices: Choices): { Choice }
	return if kind == "Amount" then AMOUNTS elseif kind == "Hands" then HANDS else choices(kind)
end


local function Split(text: string): (string, string, string)
	local body = string.match(text, "^%s*/?%s*(.-)%s*$") :: string
	local word, rest = string.match(body, "^(%S*)%s*(.*)$")
	return body, string.lower(word :: string), rest :: string
end



local WANTED = { Place = "place", Emote = "emote", Hands = "way to do that", Player = "player" }


function ChatCommands.Read(text: string, choices: Choices): Line
	local body, word, rest = Split(text)
	local command = ByWord(word)
	if not command then

		local simple = Simple(string.sub(body, 1, MOST_TYPED))
		local emote = if #simple >= 2 then Matching(choices("Emote"), body, 2)[1] else nil

		if emote and (Simple(emote.Name) == simple or string.match(string.lower(emote.Name), "^%S+") == word or not Starts(body)) then
			return { Command = EMOTE, Choice = emote }
		end
		local near = ChatCommands.Suggest("/" .. word, choices)[1]
		local close = near and string.match(near.Text, "^/%S+")
		return { Problem = ("No /%s.%s"):format(string.sub(word, 1, 20), if close then (" Try %s"):format(close) else "") }
	end
	if command.Roblox or not command.Arg then return { Command = command } end
	if rest == "" or string.lower(rest) == "list" then
		return { Command = command, Missing = if command.Loose then nil else true }
	end
	if command.Arg == "Amount" then
		local amount = ChatCommands.Amount(rest)
		return { Command = command, Amount = amount, Problem = if amount then nil else "Type an amount" }
	end
	local choice = Matching(ChoicesOf(command.Arg, choices), rest, 4)[1]
	return { Command = command, Choice = choice,
		Problem = if choice then nil else ('No %s "%s"'):format(WANTED[command.Arg] or "match", string.sub(rest, 1, 20)) }
end



local MOST_ROWS = 40


function ChatCommands.Suggest(text: string, choices: Choices): { Row }
	local rows: { Row } = {}
	if not string.match(text, "^%s*/") then return rows end
	local body, word, rest = Split(text)
	local command = ByWord(word)
	if string.match(text, "^%s*/?%s*%S+%s") and command then
		if not command.Arg then return rows end
		local keepCase = command.Arg == "Player"
		for _, choice in Matching(ChoicesOf(command.Arg, choices), rest, if command.Arg == "Amount" then 2 else 4) do
			table.insert(rows, { Text = ("/%s %s"):format(word, if keepCase then choice.Name .. " " else string.lower(choice.Name)), Show = choice.Name,
				Note = choice.Note, Ready = not (keepCase and command.Name == "w") })
			if #rows >= MOST_ROWS then break end
		end
		return rows
	end
	local function Add(found: Command)
		local open = found.Arg ~= nil and not found.Loose
		table.insert(rows, { Text = "/" .. found.Name .. (if found.Arg then " " else ""), Show = "/" .. found.Name,
			Note = if found.Arg then string.lower(found.Arg) else nil, Ready = not open })
	end
	if not string.find(body, "%s") then
		local typed = Simple(string.sub(word, 1, MOST_TYPED))
		if typed == "" and body ~= "" then return rows end
		local named: { { any } } = {}
		for i, found in ChatCommands.List do
			local rank = if typed == "" then 2 elseif string.sub(found.Name, 1, #typed) == typed then (if found.Name == typed then 0 else 1) else Rank(Names(found), typed)
			if rank and (rank < 3 or #typed >= 4) then table.insert(named, { rank, i, found }) end
		end
		table.sort(named, function(a, b) return if a[1] ~= b[1] then a[1] < b[1] else a[2] < b[2] end)
		for _, entry in named do
			if entry[1] < 3 or #rows == 0 then Add(entry[3]) end
		end
	end
	local simple = Simple(string.sub(body, 1, MOST_TYPED))
	for _, emote in if #simple >= 2 then Matching(choices("Emote"), body, 2) else {} do
		if ByWord((string.match(string.lower(emote.Name), "^%w+") or "") :: string) then continue end
		table.insert(rows, { Text = "/" .. string.lower(emote.Name), Show = "/" .. string.lower(emote.Name), Note = emote.Note, Ready = true })
	end
	return rows
end


function ChatCommands.Enter(text: string, rows: { Row }, picked: number?, choices: Choices): (string, boolean)
	local row = if picked then rows[picked] else nil
	if row then return row.Text, row.Ready end
	if not string.match(text, "^%s*/") then return text, true end
	local line = ChatCommands.Read(text, choices)
	if line.Missing then return "/" .. string.match(text, "^%s*/?%s*(%S+)") .. " ", false end

	if line.Problem and rows[1] and not (line.Command and line.Command.Arg == "Amount") then return rows[1].Text, false end
	return text, true
end



export type Alias = { Primary: string, Secondary: string, Shown: boolean }

function ChatCommands.Aliases(emotes: { string }): { Alias }
	local list: { Alias }, used: { [string]: boolean } = {}, {}
	for _, command in ChatCommands.List do
		if command.Roblox then continue end
		local names = Names(command)
		for i = 1, #names, 2 do
			table.insert(list, { Primary = "/" .. names[i], Secondary = if names[i + 1] then "/" .. names[i + 1] else "", Shown = i == 1 })
		end
		for _, name in names do used[name] = true end
	end

	for _, emote in emotes do
		local whole = string.lower(emote)
		local first, joined = string.match(whole, "^%S+") :: string, Simple(emote)
		if used[first] then continue end
		used[first] = true
		table.insert(list, { Primary = "/" .. whole, Secondary = if first ~= whole then "/" .. first else "", Shown = true })
		local extra = {}
		for _, name in { joined, Simple(first) } do
			if not used[name] and name ~= whole then
				used[name] = true
				table.insert(extra, "/" .. name)
			end
		end
		if extra[1] then table.insert(list, { Primary = extra[1], Secondary = extra[2] or "", Shown = false }) end
	end
	return list
end




type Doer = { Run: (value: any) -> string?, List: (() -> { Choice })? }
local doers: { [string]: Doer } = {}


function ChatCommands.Provide(name: string, run: (value: any) -> any, list: (() -> { Choice })?)
	doers[name] = { Run = run, List = list }
end
function ChatCommands.Doer(name: string): Doer?
	return doers[name]
end

return ChatCommands
