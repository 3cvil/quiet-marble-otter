
local fs = require("./gamefiles")
local luau = require("@lune/luau")
local function Load(path) return luau.load((string.gsub(fs.readFile("src/ReplicatedStorage/" .. path .. ".luau"), "\r\n", "\n")), { debugName = path })() end

local Games, Lines = Load("HackGames"), Load("Client/HackLines")
local source = fs.readFile("src/ReplicatedStorage/HackGames.luau")



local NEVER = { "ncr", "diebold", "nixdorf", "wincor", "hyosung", "genmega", "hantle", "triton", "nautilus", "grg", "fujitsu", "sargent", "greenleaf", "visa", "mastercard", "amex", "barclay", "hsbc", "citibank",
	"santander", "chase", "wells", "ploutus", "cutlet", "tyupkin", "skimer", "jackpot", "xfs", "cve", "exploit", "payload", "shellcode", "metasploit", "msf", "hydra", "hashcat", "aircrack", "airmon", "sqlmap",
	"kali", "burp", "mimikatz", "flipper", "john", "nikto", "ettercap", "bettercap", "proxmark", "hackrf", "ubuntu", "debian", "windows", "cisco", "fleeca", "maze", "roblox", "server", "remote", "cheat", "kick",
	"banned", "hackgames", "password", "http", "www" }
local REAL = {}
for name in string.gmatch("acpi amixer aplay arecord arping aubio aubioonset brctl cat cksum cmp crc32 date dd diff dmesg evtest file fuser gpiodetect gpioget grep head hostname i2cget id ip journalctl ls lsmod lsusb "
	.. "md5sum mii-tool nmap picocom ping ps rec rm rtl_fm rtl_test screen sigrok-cli sox soxi ssh strings stty sudo tail tcpdump traceroute tty uptime wc whoami xxd", "%S+") do REAL[name] = true end
local WORST = { hex2 = "ff", hex4 = "ffff", hex8 = "ffffffff", hex32 = string.rep("f", 32), n = "9", nn = "99", nnn = "999", pid = "9999", us = "999999", sec = "59", oct = "377", bits = "11111111", crc = "4294967295",
	copied = "0.000100 s, 41.0 MB/s", year = "2026", stamp = "Dec 24 23:59", utc = "2026-12-24 23:59", time = "23:59:59", epoch = "1798156799", addr = "00000ff8", done = "20", total = "5", misses = "9", left = "50",
	bar = "[##########]", load = "[##########] 100%", date = "Wed Dec 24 23:59:59", dump = "ffff ffff ffff ffff  ........", host = "safe-9999", ip = "198.51.100.49", me = "198.51.100.99", gw = "198.51.100.1",
	net = "198.51.100.0", mac = "02:FF:FF:FF:FF:FF", dev = "9" }
local TALKER = { host = true, job = true, hint = true, load = true, ip = true, me = true, gw = true, net = true, mac = true, dev = true }

local function Nobodys(line)
	for address in string.gmatch(line, "%d+%.%d+%.%d+%.%d+") do
		assert(string.find(address, "^192%.0%.2%.%d+$") or string.find(address, "^198%.51%.100%.%d+$") or string.find(address, "^203%.0%.113%.%d+$"), "somebody's address: " .. line)
	end
	for card in string.gmatch(line, "%x%x:%x%x:%x%x:%x%x:%x%x:%x%x") do assert(string.sub(card, 1, 3) == "02:", "somebody's network card: " .. line) end
end
Nobodys(fs.readFile("src/ReplicatedStorage/Client/HackLines.luau"))
local PLAIN = "^%w[%w ,]+$"


local function Burst(burst, where)
	assert(#burst > 0, where .. ": an empty burst")
	for _, line in burst do
		for name in string.gmatch(line, "{([^}]*)}") do assert(Lines.MadeUp[name] or Lines.Facts[name] or TALKER[name], `{where}: \{{name}} isn't a fact or made up`) end
		local session = string.find(where, "Session") ~= nil
		for kind, job in Lines.Jobs do
			if session and (string.find(where, "^Safe") ~= nil) ~= (kind == "Dial" or kind == "Wheels") then continue end
			WORST.job, WORST.hint = job[1], job[2]
			local long = string.gsub(string.gsub(line, "{(%w+)}", WORST), "^%$ ", Lines.Prompt)
			local room = if session then Lines.Session else Lines.Columns
			if string.sub(long, 1, 2) == "~ " then long = string.rep("0", Lines.Stamp - 2) .. long end
			assert(#long <= room, `{where}: "{long}" is {#long} long, {room} fit`)
			if session then continue end

			local text = string.gsub(string.gsub(line, "{(%w+)}", WORST), "^%$ ", Lines.Prompt)
			local short = Lines.Fit(text, Lines.Narrow)
			assert(#Lines.Fold(short, Lines.Narrow) <= 2 and (#short > 1 or #text == 1), `{where}: "{short}" is too long for a phone`)
			if Lines.Typed(text) or string.find(line, "{load}") then assert(#short <= Lines.Narrow, `{where}: "{short}" has to fit on one row of a phone`) end
		end
		assert(string.find(line, "^[%w%p ]+$") and not string.find(line, "%.%.%.$"), `{where}: "{line}" has something odd in it`)
		for _, word in NEVER do assert(not string.find(string.lower(line), word, 1, true), `{where}: "{line}" says {word}`) end
		local typed = string.match(line, "^%$ (.+)$") or string.match(line, "^%l+@{host}:~[%$#] (.+)$")
		if typed then
			for part in string.gmatch(string.gsub(typed, "^sudo (%l)", "%1"), "[^|]+") do
				local command = string.match(part, "^ *(%S+)")
				assert(REAL[command] or command == "./{job}" or (command == "cash" and string.sub(line, 1, 1) ~= "$"), `{where}: "{command}" isn't a real command`)
			end
		end
	end
end
local function Deck(deck, where, least)
	assert(deck, where .. ": no lines")
	assert(#deck >= least, `{where}: only {#deck}, wants {least}`)
	local seen = {}
	for _, burst in deck do
		Burst(burst, where)
		local text = table.concat(burst, "\n")
		assert(not seen[text], where .. ": twice: " .. text)
		seen[text] = true
	end
end


local kinds = 0
for modeName, mode in Games.Modes do
	local device = if modeName == "Safe" then "Safe" else "ATM"
	for _, what in { "Start", "Won", "Lost", "Stopped", "Late", "Low", "SessionStart", "SessionWon", "SessionLost", "SessionStopped", "SessionLate" } do Deck(Lines.Deck(device, mode.Set[1], what), `{device} {what}`, 2) end
	for _, kind in mode.Set do
		kinds += 1
		local rules = assert(string.match(source, "KINDS%." .. kind .. " = (%b{})"), kind .. " isn't in HackGames")
		Deck(Lines.Deck(device, kind, "Game"), kind .. " Game", 2)
		Deck(Lines.Deck(device, kind, "Idle"), kind .. " Idle", 10)
		for _, result in { "good", "round", "bad" } do
			if string.find(rules, `"{result}"`, 1, true) then Deck(Lines.Deck(device, kind, result), `{kind} {result}`, if result == "good" then 5 else 2) end
		end
	end
end
for kind, decks in Lines.Kinds do
	for _, deck in { decks.Start, decks.Idle, Lines.Deck("ATM", kind, "Start"), Lines.Deck("Safe", kind, "Start") } do
		for _, burst in deck do for _, line in burst do assert(Lines.Tone(line) ~= "Fail" and Lines.Tone(line) ~= "Warn", "bad news before anything went wrong: " .. line) end end
	end
	for what, deck in decks do Deck(deck, `{kind} {what}`, 2) end
end


for _, burst in Lines.Kinds.Dial.good do
	for _, word in { "click", "gate", "brush", "drop", "[+]" } do assert(not string.find(burst[1], word, 1, true), "a hint about the dial: " .. burst[1]) end
end


local ENDS = { Won = "Ok", Lost = "Fail", Late = "Fail", Stopped = "Warn" }
for _, device in { "ATM", "Safe" } do
	for what, tone in ENDS do
		for _, burst in Lines.Deck(device, "Match", "Session" .. what) do
			local at, count = nil, 0
			for i, line in burst do
				if Lines.Banner(line) then
					at, count = i, count + 1
					assert(Lines.Tone(line) == tone and #Lines.Banner(line) <= 16, line)
				end
			end
			assert(count == 1 and at <= 4, `{device} {what}: the row that matters`)
			assert(#burst <= 12, `{device} {what}: more than one screen`)
			assert(string.find(burst[#burst], "[%$#] $"), `{device} {what}: ends at a prompt`)
		end
	end
	for _, burst in Lines.Deck(device, "Match", "SessionStart") do assert(string.find(burst[2], "^%$ %./{job} .*  # {hint}$"), burst[2]) end
end
for kind, job in Lines.Jobs do
	assert(Lines.Kinds[kind] and string.find(job[1], "^%l+$") and #job[2] <= 26 and string.find(job[2], PLAIN), kind)
	Burst(job, "Jobs " .. kind)
end


local UNESCAPE = { ["&amp;"] = "&", ["&lt;"] = "<", ["&gt;"] = ">", ["&quot;"] = '"', ["&apos;"] = "'" }
local function Coloured(row)
	local rich = Lines.Colour(row)
	local bare, open = string.gsub(rich, '<font color="#%x%x%x%x%x%x">([^<>]*)</font>', "%1")
	assert(not string.find(bare, "[<>\"']") and select(2, string.gsub(rich, "</font>", "")) == open, "tags: " .. rich)
	assert(not string.find(string.gsub(bare, "&%a+;", ""), "&"), "not escaped: " .. rich)
	assert(string.gsub(bare, "&%a+;", UNESCAPE) == row, `"{rich}" isn't "{row}"`)
	return open
end
for _, row in { "", "a < b & c > d", '|<b>&"\'.|', "rook@pocket:~$ ./a  # <i>", "root@atm-0417:~# ", "~$ ./x", "^C", "[####------]  40%", "&amp;", "00000000: 3c62 3e26 2227 2f2e  <b>&\"'/.", "[   41.283019] usb 1-1: Detected FT232R", "usb usb1-port1: over-current condition", "eth0: Link is Up" } do Coloured(row) end
assert(Coloured("[+] part 1 ok") == 2 and Coloured("rook@pocket:~$ ./match  # match") == 5 and Coloured("nothing here") == 0, "words, not whole rows")



local FACTS = { Done = true, Total = true, Misses = true, Left = true }
local MOVES = { Match = function(p, s) return if math.random(4) > 1 then math.random(#p.Tiles) else table.find(p.Tiles, p.Signal[s.At]) or 1 end, Route = function(p) return math.random(#p.Tiles) end, Recall = function(p, s) return if math.random(4) > 1 then p.Pads[s.At + 1] else math.random(9) end,
	Tune = function(_, s) local dial = math.random(#s.Dials) return dial * 100 + math.clamp(s.Dials[dial] + (if math.random(4) > 1 then math.sign(s.Goal[dial] - s.Dials[dial]) else 1), 0, Games.Notches) end,
	Dial = function(p, s) return if Games.Feel(s) > 0.99 or math.random(60) == 1 then Games.Set else (s.At + 1) % Games.Ticks end, Wheels = function() return 1 end,
	Wire = function(p, s) local into = math.random(#p.Wants) return if s.Into[into] then nil else (if math.random(4) > 1 then p.Wants[into] else math.random(#p.Wires)) * 10 + into end }
local said, results = 0, {}
for modeName, mode in Games.Modes do
	for _, kind in mode.Set do
		for _ = 1, 150 do
			local p = Games.Make(modeName, kind)
			local s, talker, t = Games.New(p), Lines.New(if modeName == "Safe" then "Safe" else "ATM", kind), Games.Boot
			assert(string.find(talker.Host, "^%l+%-%d%d%d%d$"), talker.Host)
			local last = {}
			local function Say(what, result)
				local facts = Lines.Read(Games, s, t, result)
				for name, value in facts do assert(FACTS[name] and type(value) == "number", `{kind}: {name} isn't a fact`) end
				if facts.Total and result ~= "won" then assert(facts.Done >= 0 and facts.Done <= facts.Total, `{kind} {what}: {facts.Done} of {facts.Total}`) end
				for i, line in Lines.Say(talker, what, facts) do
					said += 1
					Nobodys(line)
					assert(not string.find(string.gsub(line, "{load}", ""), "[{}]"), line)
					local session = string.find(what, "Session") ~= nil
					if i == 1 then assert(last[what] ~= line or not string.find(line, "%x%x%x%x") or session, "again: " .. line) last[what] = line end
					if Lines.Banner(line) then continue end
					for _, columns in if session then { Lines.Session } else { 24, 25, 27, 35, 44, 52 } do
						local fits = Lines.Fit(Lines.Load(line, math.random()), columns, 41.283019)
						local rows = Lines.Fold(fits, columns)
						for _, row in rows do
							assert(#row <= columns, row)
							Coloured(row)
						end
						assert(string.gsub(table.concat(rows), " ", "") == string.gsub(fits, " ", ""), "folded wrong: " .. line)
					end
				end
			end
			Say("Start") Say("SessionStart") Say("Game") Say("Idle")
			for _ = 1, 400 do
				t = math.max(t, s.Last) + Games.Gap[kind] + math.random() * 0.4
				local result = Games.Move(s, t, MOVES[kind](p, s))
				if result then
					results[`{kind} {result}`] = true
					if s.Over then
						Say(if result == "won" then "Won" else "Lost", result)
						Say(if result == "won" then "SessionWon" else "SessionLost", result)
						break
					end
					Say(result, result)
					Say("Idle")
				end
			end
		end
	end
end
for _, want in { "Match good", "Match bad", "Match won", "Route good", "Recall good", "Recall round", "Recall bad", "Tune good", "Tune round", "Tune won", "Dial good", "Dial round", "Dial bad", "Dial won",
	"Wheels round", "Wheels bad", "Match lost", "Recall lost", "Wheels lost" } do assert(results[want], "never came to " .. want) end


local screen = fs.readFile("src/ReplicatedStorage/Client/HackScreen.luau")
assert(select(2, string.gsub(screen, "mine%.State, os%.clock", "")) == 1 and not string.find(fs.readFile("src/ReplicatedStorage/Client/HackConsole.luau"), "Puzzle"), "HackConsole has the puzzle")
for _, tone in { { "[+] a", "Ok" }, { "[!] a", "Warn" }, { "[-] a", "Fail" }, { "a", "Plain" }, { "[*] a", "Plain" }, { "=+ A", "Ok" }, { "^C", "Plain" } } do assert(Lines.Tone(tone[1]) == tone[2], tone[1]) end
assert(Lines.Typed("rook@pocket:~$ ls") == 15 and Lines.Typed("~# ls") == 3 and not Lines.Typed("a ~ $ b"), "prompts")
assert(Lines.Fit("~ clip0: up", 44, 41.283019) == "[   41.283019] clip0: up" and Lines.Fit("~ clip0: up", 27) == "clip0: up", "the kernel's time")
assert(Lines.Fit("a  b  c", 4) == "a  b" and Lines.Fit("  heap  9K", 6) == "  heap" and Lines.Fit("root@atm-0417:~# id", 10) == "~# id" and Lines.Fit("rook@pocket:~$ id", 30) == "~$ id", "columns")
assert(Lines.Load("x {load}", 0.4) == "x [####------]  40%" and Lines.Load("x", 1) == "x", "bars")

assert(Coloured("[   41.283019] usb 1-1: Detected FT232R") == 2 and Coloured("00000000: 3c62 3e26 2227 2f2e  <b>&\"'/.") == 1, "who said it")
print(`hacklines ok: {kinds} games, {said} lines said`)
