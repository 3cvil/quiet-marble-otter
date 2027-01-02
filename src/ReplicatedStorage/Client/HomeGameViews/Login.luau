--!strict




local StealArt = require(script.Parent.Parent:WaitForChild("StealArt"))
local Rules = require(script.Parent.Parent:WaitForChild("HomeGameRules"):WaitForChild("Login"))
local Shape, Move = StealArt.Shape, StealArt.Move

local BAR = 28
local POP = 0.3
local ME, SPEED, SIGHT = -150, 240, 1.75
local LANE, FIRST_LANE = 55, -31
local TAIL = 6
local CELLS = 34
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local BACK, PANEL, KEY, EDGE = Color3.fromRGB(8, 10, 11), Color3.fromRGB(19, 22, 24), Color3.fromRGB(24, 28, 30), Color3.fromRGB(58, 66, 68)
local GREY, DIM = Color3.fromRGB(150, 160, 160), Color3.fromRGB(100, 110, 110)
local GREEN, GOOD, RED = Color3.fromRGB(78, 201, 116), Color3.fromRGB(16, 52, 30), Color3.fromRGB(224, 62, 58)
local PARTS = { Color3.fromRGB(104, 168, 214), Color3.fromRGB(190, 150, 208), Color3.fromRGB(214, 178, 104) }
local MONO = Font.new("rbxasset://fonts/families/Inconsolata.json")
local ROW, KEYS = 14, 45
local HOSTS = { "203.0.113.%d", "198.51.100.%d", "192.0.2.%d" }
local function In(colour: Color3, text: string): string return `<font color="#{colour:ToHex()}">{text}</font>` end
local STEPS: { [string]: Vector2? } = { Left = Vector2.new(-1, 0), Right = Vector2.new(1, 0), Up = Vector2.new(0, -1), Down = Vector2.new(0, 1) }

return function(ui: any)
	local Make, puzzle = ui.Make, ui.Puzzle
	local wide, tall = ui.Size.X, ui.Size.Y

	local screen = Make("Frame", { Name = "Screen", Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ClipsDescendants = true, Parent = ui.Body })


	local function Text(parent: Instance, text: string, size: number, x: number, y: number, w: number, h: number, colour: Color3, props: { [string]: any }?): any
		local label = ui.Label(text, size, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(w, h), TextColor3 = colour })
		local line = label:FindFirstChild("TextOutline")
		if line then line.Transparency = 1 end
		for name, value in props or {} do label[name] = value end
		label.Parent = parent
		return label
	end
	local MIDDLE = { TextXAlignment = Enum.TextXAlignment.Center, FontFace = MONO }
	local function Button(parent: Instance, name: string, text: string, x: number, y: number, w: number, h: number, colour: Color3): (any, UIStroke)
		local button = Make("TextButton", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = colour, BorderSizePixel = 0, AutoButtonColor = false, Selectable = false,
			Text = text, TextSize = 14, TextColor3 = WHITE, FontFace = MONO, Parent = parent })
		return button, ui.Line(button, EDGE, 1)
	end


	local clock, stage = 0, "Pick"
	local PROMPT = In(GREEN, "$ ")
	local typing: { any } = {}
	local function Row(parent: Instance, name: string, text: string, x: number, y: number, w: number, rows: number?): any
		return Text(parent, text, 13, x, y, w, ROW * (rows or 1), Color3.fromRGB(214, 219, 230), { Name = name, FontFace = MONO, RichText = true, TextWrapped = (rows or 1) > 1, TextYAlignment = Enum.TextYAlignment.Top })
	end
	local function Type(row: any, text: string)
		row.Text = text
		if ui.Calm then return end
		row.MaxVisibleGraphemes = 0
		table.insert(typing, { Row = row, From = clock, Long = #string.gsub(text, "<[^>]+>", "") })
	end
	local function Typing()
		for i = #typing, 1, -1 do
			local one = typing[i]
			local letters = math.floor((clock - one.From) * KEYS)
			local over = letters >= one.Long
			one.Row.MaxVisibleGraphemes = if over then -1 else letters
			if over then table.remove(typing, i) end
		end
	end

	local function Window(parent: Instance, name: string, title: string, x: number, y: number, w: number, h: number, top: number): (any, any)
		local window = Shape(ui, parent, x, y, w, h, BACK, 0, { Name = name })
		ui.Line(window, EDGE, 1)
		local head = Shape(ui, window, 0, (top - h) / 2, w, top, PANEL, 0)
		Text(head, title, 13, 0, 0, w - 60, 16, GREY, { FontFace = MONO, TextXAlignment = Enum.TextXAlignment.Center })
		for i, mark in { "-", "+", "x" } do Text(head, mark, 13, w / 2 - 46 + i * 12, 0, 12, 16, DIM, MIDDLE) end
		return window, head
	end


	local bar = Shape(ui, screen, 0, (BAR - tall) / 2, wide, BAR, PANEL, 0, { Name = "Bar", ZIndex = 40 })
	local menu = Shape(ui, bar, -202, 0, 22, 18, GREEN, 0)
	Text(menu, ">_", 13, 0, -1, 20, 16, BACK, { FontFace = MONO, TextXAlignment = Enum.TextXAlignment.Center })
	for i = 1, 3 do
		local space = Shape(ui, bar, -190 + i * 18, 0, 16, 16, if i == 1 then EDGE else BLACK, 0, { BackgroundTransparency = if i == 1 then 0 else 1 })
		Text(space, tostring(i), 12, 0, 0, 14, 14, if i == 1 then WHITE else DIM, { FontFace = MONO, TextXAlignment = Enum.TextXAlignment.Center })
	end
	local where = Text(bar, "rook@corvid: ~", 13, -24, 0, 196, 16, Color3.fromRGB(206, 210, 224), { FontFace = MONO, TextXAlignment = Enum.TextXAlignment.Center })
	Text(bar, "Trace", 12, 104, 0, 40, 16, GREY, MIDDLE)
	local lights: { any } = {}
	for i = 1, Rules.Alarms do
		lights[i] = Shape(ui, bar, 118 + i * 16, 0, 12, 12, EDGE, 0, { Name = "Alarm" .. i })
	end
	local flash = Shape(ui, screen, 0, 0, wide, tall, RED, 0, { Name = "Flash", BackgroundTransparency = 1, ZIndex = 39 })

	local who = 0
	local tries: { number }, lanes: { number } = {}, {}
	local alarms = 0
	local ringed = ui.OnPad()
	local stageFrame: any = nil

	local function Alarm()
		alarms += 1
		local light = lights[alarms]
		if light then light.BackgroundColor3 = RED end
		ui.Sound("Clunk", 0.5)
		ui.Thud()
		flash.BackgroundTransparency = if ui.Calm then 0.85 else 0.6
		ui.Tween(flash, 0.35, { BackgroundTransparency = 1 })
	end
	local function Stage(name: string, colour: Color3?): any
		if stageFrame then stageFrame:Destroy() end
		table.clear(typing)
		stage = name
		stageFrame = Shape(ui, screen, 0, BAR / 2, wide, tall - BAR, colour or WHITE, 0, { Name = name, BackgroundTransparency = if colour then 0 else 1 })
		return stageFrame
	end



	local picks: { any } = {}
	local pickAt = 2
	local function RingPick()
		for i, pick in picks do pick.Line.Color, pick.Line.Thickness = if ringed and i == pickAt then ui.Amber else EDGE, if ringed and i == pickAt then 3 else 1 end
	end
	local Page: () -> ()
	local function Pick(i: number)
		if stage ~= "Pick" then return end
		who = i
		ui.Sound("Click", 1.2)
		ui.Tap()
		Page()
	end
	do
		local frame = Stage("Pick")
		local window = Window(frame, "Terminal", "rook@corvid: ~", 0, 0, 424, 202, 20)
		Row(window, "Site", `{PROMPT}SITE={puzzle.Site}.test`, 0, -71, 408)
		Type(Row(window, "Find", "", 0, -56, 408), PROMPT .. "curl -s $SITE/new | jq .user  " .. In(GREEN, "# pick one"))
		for i, person in puzzle.People do
			local card, line = Button(window, "Pick" .. i, "", 0, -22 + (i - 1) * 49, 404, 48, KEY)
			Text(card, `[{i}]`, 14, -178, 0, 30, 16, GREEN, { FontFace = MONO })
			Text(card, person.Name, 15, -66, 0, 176, 18, WHITE, { FontFace = MONO })
			Text(card, person.Job, 13, 106, 0, 150, 16, GREY, { FontFace = MONO })
			ui.Pressed(card, function() Pick(i) end)
			picks[i] = { Button = card, Line = line }
		end
		RingPick()
	end



	local opened = 0
	local posts: { any } = {}
	local box: any, login: any, loginLine: any = nil, nil, nil
	local command: any, said: any = nil, nil
	local slots: { any } = {}
	local tiles: { any } = {}
	local typed: { number } = {}
	local order: { number } = {}
	local settled: { boolean } = {}
	local tileAt = 1
	local checking: number?, entering: number? = nil, nil

	local function Full(): boolean
		for _, tile in typed do if tile == 0 then return false end end
		return #typed > 0
	end
	local user = ""
	local function Show()
		local person = puzzle.People[who]
		for i, slot in slots do
			local tile = typed[i]
			slot.Word.Text = if tile > 0 then person.Tiles[tile] else ""
			slot.Box.BackgroundColor3 = if settled[i] then GOOD else BACK
			slot.Line.Color, slot.Line.Thickness = if settled[i] then GREEN else EDGE, 1
		end
		for i, tile in tiles do
			local own = typed[tile.Slot] == i
			local dead = tile.Wrong or settled[tile.Slot] and not own
			tile.Button.BackgroundColor3 = if settled[tile.Slot] and own then GOOD elseif own then WHITE elseif dead then BACK else KEY
			tile.Button.TextColor3 = if own and not settled[tile.Slot] then BACK elseif dead then DIM else WHITE
			tile.Cross.Visible = tile.Wrong == true
			local ring = ringed and tileAt == i
			tile.Line.Color, tile.Line.Thickness = if ring then ui.Amber elseif dead then KEY else EDGE, if ring then 3 else 1
		end
		local password = ""
		for i, tile in typed do password ..= In(if settled[i] then GREEN else PARTS[i], if tile > 0 then person.Tiles[tile] else "****") end
		command.Text = `{PROMPT}hydra -l {user} \\\n  -p {password} $SITE`
		local ready, ring = Full() and not checking and not entering, ringed and tileAt == Rules.Tiles + 1
		login.BackgroundColor3 = if ready then GREEN elseif entering then GOOD else PANEL
		login.TextColor3 = if ready then BACK elseif entering then WHITE else DIM
		login.Text = if entering then "Welcome" elseif checking then "Checking" else "Log in"
		loginLine.Color, loginLine.Thickness = if ring then ui.Amber else EDGE, if ring then 3 else 1
	end

	local function Choose(i: number)
		local tile = tiles[i]
		if stage ~= "Page" or not tile or checking or entering or tile.Wrong or settled[tile.Slot] then return end
		typed[tile.Slot] = if typed[tile.Slot] == i then 0 else i
		local before = table.find(order, tile.Slot)
		if before then table.remove(order, before) end
		if typed[tile.Slot] > 0 then table.insert(order, tile.Slot) end
		ui.Sound("Click", 1.1 + #order * 0.12)
		ui.Tap()
		if ringed and Full() then tileAt = Rules.Tiles + 1 end
		Show()
	end
	local function Enter()
		if stage ~= "Page" or not login or checking or entering then return end
		if not Full() then
			ui.Sound("Clunk", 0.8)
			return
		end
		table.insert(tries, Rules.Pack(typed))
		table.insert(tries, math.floor(clock * 1000))
		checking = clock + Rules.Check
		said.Text = In(GREY, "[DATA] attacking https $SITE")
		ui.Sound("Click", 0.9)
		Show()
	end
	local function Checked()
		checking = nil
		local right = true
		for i, tile in puzzle.People[who].Right do
			if typed[i] == tile then
				settled[i] = true
			else
				right = false
				tiles[typed[i]].Wrong = true
				typed[i] = 0
			end
		end
		table.clear(order)
		said.Text = if right then In(GREEN, "[443] 1 valid password found") else In(RED, "[443] 0 valid passwords found")
		if right then
			entering = clock + Rules.Enter
			ui.Sound("Ping", 1.3)
			ui.Tap()
		else
			Alarm()
			if not ui.Calm then
				Move(box, 118, 0)
				ui.Tween(box, 0.3, { Position = UDim2.new(0.5, 107, 0.5, 0) })
			end
			if ringed then
				for i, tile in tiles do if not tile.Wrong and not settled[tile.Slot] then tileAt = i break end end
			end
		end
		Show()
	end

	function Page()
		local person = puzzle.People[who]
		local frame = Stage("Page")
		opened = clock
		user = string.lower(string.sub(person.Name, 1, 1) .. string.match(person.Name, "%S+$") :: string)
		where.Text = "rook@corvid: ~/" .. user
		local terminal = Window(frame, "Terminal", person.Name, -110, 0, 212, 206, 20)
		Type(Row(terminal, "Read", "", 0, -67, 200), `{PROMPT}curl -s $SITE/{user}`)
		for i, words in person.Posts do
			posts[i] = Row(terminal, "Post" .. i, In(GREEN, "> ") .. words, 0, -43 + (i - 1) * 29, 200, 2)
			posts[i].Visible = false
		end
		command = Row(terminal, "Try", "", 0, 71, 200, 2)
		command.Visible = false
		said = Row(terminal, "Said", "", 0, 93, 200)

		box = Shape(ui, frame, 107, 0, 212, 206, PANEL, 0, { Name = "Login", Visible = false })
		ui.Line(box, EDGE, 1)
		local count = #person.Slots
		local each = (200 - (count - 1) * 4) / count
		for i, kind in person.Slots do
			local x = (i - (count + 1) / 2) * (each + 4)
			Text(box, kind, 12, x, -93, each, 14, PARTS[i], MIDDLE)
			local slot = Shape(ui, box, x, -71, each, 27, BACK, 0, { Name = "Slot" .. i })
			slots[i] = { Box = slot, Line = ui.Line(slot, EDGE, 1), Word = Text(slot, "", 13, 0, 0, each - 4, 24, WHITE, MIDDLE) }
			typed[i] = 0
		end
		for i, word in person.Tiles do
			local slot = Rules.Slot(count, i)
			local tile, line = Button(box, "Tile" .. i, word, ((i - 1) % 3 - 1) * 68, -28 + (i - 1) // 3 * 51, 64, 48, KEY)
			tile.TextSize = 13
			local cross = Shape(ui, tile, 0, 0, 52, 1.5, RED, 0, { Name = "Cross", Visible = false })
			tiles[i] = { Button = tile, Line = line, Slot = slot, Cross = cross, Wrong = false }
			ui.Pressed(tile, function() Choose(i) end)
		end
		login, loginLine = Button(box, "Log in", "", 0, 76, 200, 48, PANEL)
		login.TextSize = 15
		ui.Pressed(login, Enter)
		Show()
	end

	local Line: () -> ()
	local function Reading(dt: number)
		local since = clock - opened
		for i, post in posts do
			if post.Visible or since < i * POP then continue end
			post.Visible = true
			ui.Sound("Click", 1.6)
		end
		if not box.Visible then
			if since < Rules.Page then return end
			box.Visible, command.Visible = true, true
			if not ui.Calm then
				Move(box, 107, 14)
				ui.Tween(box, 0.2, { Position = UDim2.new(0.5, 107, 0.5, 0) })
			end
		end
		if checking and clock >= checking then Checked() end
		if entering and clock >= entering then Line() end
	end



	local ran, lane = 0, 2
	local me: any = nil
	local tail: { any }, height: { [number]: number } = {}, {}
	local traces: { { any } } = {}
	local drift: { any } = {}
	local progress: any = nil
	local hosts: { string }, log: any = {}, nil
	local hurt = 0

	local function LaneY(i: number): number return FIRST_LANE + (i - 1) * LANE end
	local function Hop(to: number)
		if stage ~= "Line" or to < 1 or to > Rules.Lanes or to == lane then return end
		lane = to
		ui.Sound("Click", 1.3 + (2 - lane) * 0.15)
		ui.Tap()
	end
	local function Bar(share: number)
		local full = math.floor(share * CELLS + 0.5)
		progress.Text = `[{In(GREEN, string.rep("#", full))}{In(EDGE, string.rep("-", CELLS - full))}] ` .. ("%d%%"):format(share * 100)
	end
	function Line()
		local frame = Stage("Line", BACK)
		where.Text = "rook@corvid: ~/card"
		for i, host in HOSTS do hosts[i] = string.format(host, 11 + (#puzzle.Site * 37 + #puzzle.People[who].Name * 11 + i * 23) % 200) end
		for i = 1, Rules.Lanes do
			local y = LaneY(i)
			local pad = Shape(ui, frame, 0, y, wide, LANE - 1, WHITE, 0, { Name = "Lane" .. i, Active = true, BackgroundTransparency = 0.97 })
			ui.Pressed(pad, function() Hop(i) end)
			Shape(ui, pad, 0, 0, wide, 2, EDGE, 0)
			Text(pad, hosts[i] .. ":1080", 12, -152, 18, 116, 14, DIM, { FontFace = MONO })
			Shape(ui, pad, 0, LANE / 2, wide, 1, KEY, 0)
			for n = 0, 3 do table.insert(drift, { Frame = Shape(ui, frame, 0, y, 10, 4, DIM, 0), X = n * 128 + i * 41, Y = y, Speed = 0.8, Wide = 512 }) end
		end
		local top = Shape(ui, frame, 0, -82, wide, 48, BACK, 0, { ZIndex = 20 })
		Type(Row(top, "Load", "", 0, -15, 420), PROMPT .. "proxychains4 ./cardload /dev/ttyUSB0")
		progress = Row(top, "Progress", "", 0, 1, 420)
		log = Row(top, "Log", "[*] dodge the trace", 0, 17, 420)
		Bar(0)
		for i = 1, TAIL do
			height[i] = LaneY(lane)
			tail[i] = Shape(ui, frame, ME - 10 - i * 11, height[i], 6, 6, GREEN, 0, { BackgroundTransparency = i * 0.13, ZIndex = 8 })
		end
		me = Make("Frame", { Name = "Me", BackgroundTransparency = 1, Size = UDim2.new(), ZIndex = 10, Parent = frame })
		Text(Shape(ui, me, 0, 0, 36, 20, GREEN, 0), "CARD", 13, 0, 0, 34, 16, BLACK, MIDDLE)
		Move(me, ME, LaneY(lane))
	end

	local function Passed(i: number)
		table.insert(lanes, lane)
		local met = table.find(puzzle.Traces[i], lane) ~= nil
		log.Text = `[proxychains] {hosts[lane]}:1080  ` .. if met then In(RED, "TRACED") else In(GREEN, "OK")
		if met then
			Alarm()
			hurt = clock + 0.35
			if alarms >= Rules.Alarms then
				stage = "Over"
				ui.Finish()
				return
			end
		else
			ui.Sound("Ping", 1 + i * 0.06)
		end
		local share = i / Rules.Traces
		Bar(share)
		if i == Rules.Traces then
			stage = "Over"
			ui.Finish()
		end
	end
	local function Running(dt: number)
		ran += dt
		local on = LaneY(lane)
		local was = height[0] or on
		height[0] = if ui.Calm then on else on + (was - on) * math.exp(-dt * 26)
		Move(me, ME, height[0])
		for i = 1, TAIL do
			height[i] += (height[i - 1] - height[i]) * math.min(dt * 32, 1)
			Move(tail[i], ME - 10 - i * 11, height[i])
		end
		local colour = if clock < hurt then RED else GREEN
		me:FindFirstChildOfClass("Frame").BackgroundColor3 = colour
		for _, thing in drift do Move(thing.Frame, (thing.X - ran * SPEED * thing.Speed) % thing.Wide - thing.Wide / 2, thing.Y) end
		for i = #lanes, Rules.Traces do
			if i == 0 then continue end
			local to = Rules.At(puzzle, i) - ran
			if to > SIGHT then break end
			if not traces[i] then
				traces[i] = {}
				for n, down in puzzle.Traces[i] do
					local trace = Shape(ui, stageFrame, 0, 0, 46, 24, RED, 0, { Name = "Trace" .. i .. "_" .. down })
					Text(trace, "TRACE", 13, 0, 0, 44, 16, BLACK, MIDDLE)
					trace.ZIndex = 12
					traces[i][n] = trace
				end
			end
			for n, trace in traces[i] do Move(trace, ME + to * SPEED, LaneY(puzzle.Traces[i][n])) end
		end
		while stage == "Line" and #lanes < Rules.Traces and ran >= Rules.At(puzzle, #lanes + 1) do Passed(#lanes + 1) end
	end



	local function Turn(key: string)
		local step = STEPS[key]
		if not step then return end
		if stage == "Line" then
			if step.Y ~= 0 then Hop(lane + step.Y) end
			return
		end
		if stage == "Pick" then
			if ringed then pickAt = (pickAt - 1 + step.X) % Rules.People + 1 end
			ringed = true
			RingPick()
		elseif stage == "Page" then
			if ringed then
				local x, y = (tileAt - 1) % 3, (tileAt - 1) // 3
				y = (y + step.Y) % 3
				tileAt = if y == 2 then Rules.Tiles + 1 else y * 3 + (x + step.X) % 3 + 1
			end
			ringed = true
			Show()
		end
		ui.Sound("Click", 1.5)
	end

	return {
		Key = function(key: string)
			if key ~= "Go" then
				Turn(key)
			elseif stage == "Pick" and ringed then
				Pick(pickAt)
			elseif stage == "Page" and ringed and box.Visible then
				if tileAt > Rules.Tiles then Enter() else Choose(tileAt) end
			elseif stage ~= "Line" and not ringed then
				ringed = true
				if stage == "Pick" then RingPick() else Show() end
			end
		end,
		Flick = Turn,

		Back = function(): boolean
			if stage ~= "Page" or checking or entering or #order == 0 then return false end
			typed[table.remove(order) :: number] = 0
			ui.Sound("Click", 0.8)
			Show()
			return true
		end,
		Step = function(dt: number)
			clock += dt
			Typing()
			if stage == "Page" then Reading(dt) elseif stage == "Line" then Running(dt) end
		end,

		Answer = function(): { any }?
			return if #tries > 0 then { who, tries, lanes } else nil
		end,
	}
end
