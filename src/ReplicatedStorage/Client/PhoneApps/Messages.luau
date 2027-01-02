


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local Places = require(script.Parent.Parent:WaitForChild("Places"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PhoneMessages")
local player = Players.LocalPlayer

local RGB = Color3.fromRGB
local BLACK, RAISED, LIFT = RGB(8, 9, 10), RGB(35, 37, 41), RGB(56, 59, 65)
local WHITE, SOFT, LINE = RGB(240, 241, 243), RGB(152, 157, 166), RGB(34, 36, 40)
local GREEN, GREEN_DOWN, RED = RGB(22, 128, 76), RGB(16, 98, 58), RGB(255, 128, 118)
local LIVE = RGB(66, 200, 120)
local KEEP = 50
local QUIET = 5 * 60
local ASK = "Where are you?"


type Line = { Kind: string, Text: string, Time: string, At: number }
type Thread = { Name: string, Lines: { Line }, Unread: number, Channel: TextChannel?, Reply: (() -> string)? }

return function(App: any)
	local New, Corner, Icon = App.New, App.Corner, App.Icon
	local REGULAR, MEDIUM, BOLD = App.Font("Roboto"), App.Font("Roboto", Enum.FontWeight.Medium), App.Font("Roboto", Enum.FontWeight.Bold)
	local Text = App.Writer(REGULAR, WHITE)
	local Messages = {}

	local listPage, page = App.Screen("Messages", BLACK, BLACK), App.Screen("Thread", BLACK, RGB(20, 21, 24), BLACK)
	App.Splash("Messages", GREEN, function(cover)

		New("Frame", { BackgroundColor3 = WHITE, Position = UDim2.new(0.5, -44, 0.5, -40), Size = UDim2.fromOffset(64, 34), Parent = cover }, { Corner(17) })
		New("Frame", { BackgroundColor3 = RGB(12, 74, 44), Position = UDim2.new(0.5, -14, 0.5, 2), Size = UDim2.fromOffset(58, 34), Parent = cover }, { Corner(17) })
	end)

	local threads: { [any]: Thread } = {}
	local openThread: any = nil



	local contacts = App.List({ Parent = listPage })
	New("UIPadding", { PaddingBottom = UDim.new(0, 8), Parent = contacts })
	local heading = Text("Messages", 28, { LayoutOrder = -1, FontFace = BOLD, Size = UDim2.new(1, 0, 0, 52), Parent = contacts })
	New("UIPadding", { PaddingLeft = UDim.new(0, 18), Parent = heading })

	local function DrawContacts()
		for _, child in contacts:GetChildren() do
			if child:IsA("TextButton") then child:Destroy() end
		end
		local people: { { any } } = {}
		for id in threads do if type(id) == "string" then table.insert(people, { id, id }) end end
		for _, other in Players:GetPlayers() do
			if other ~= player or RunService:IsStudio() then table.insert(people, { other.UserId, ShownAs.Name(other) }) end
		end

		local function Last(id: any): Line? return threads[id] and threads[id].Lines[#threads[id].Lines] end
		table.sort(people, function(a, b)
			local x, y = Last(a[1]), Last(b[1])
			if x and y then return x.At > y.At end
			if x or y then return x ~= nil end
			return a[2]:lower() < b[2]:lower()
		end)
		for i, person in people do
			local id, name = person[1], person[2]
			local line, unread = Last(id), if threads[id] then threads[id].Unread else 0
			local row = App.Button({ Name = name, LayoutOrder = i, BackgroundColor3 = BLACK, Size = UDim2.new(1, 0, 0, 66), Parent = contacts }, RAISED)
			App.Face(id, name, 46, LIFT, WHITE, { Position = UDim2.fromOffset(16, 10), Parent = row })
			Text(name, 16, { FontFace = if unread > 0 then BOLD else MEDIUM, Position = UDim2.fromOffset(74, 12), Size = UDim2.new(1, if line then -154 else -90, 0, 21), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			if line then
				Text(line.Time, 12, { TextColor3 = if unread > 0 then LIVE else SOFT, TextXAlignment = App.Right, Position = UDim2.new(1, -78, 0, 13), Size = UDim2.fromOffset(62, 18), Parent = row })
			end

			local preview = New("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(74, 34), Size = UDim2.new(1, if unread > 0 then -118 else -90, 0, 19), Parent = row })
			Text(if not line then "Say hello" elseif line.Kind == "Mine" then "You: " .. line.Text else line.Text, 14, { TextColor3 = if unread > 0 then WHITE else SOFT,
				Size = UDim2.new(4, 0, 1, 0), Parent = preview })
			if unread > 0 then
				New("TextLabel", { Text = tostring(unread), TextSize = 12, FontFace = BOLD, TextColor3 = BLACK, BackgroundColor3 = LIVE, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 34),
					Size = UDim2.fromOffset(if unread > 9 then 26 else 20, 20), Parent = row }, { Corner(10) })
			end
			if i < #people then App.Line(LINE, { Position = UDim2.new(0, 74, 1, -1), Size = UDim2.new(1, -74, 0, 1), Parent = row }) end
			row.Activated:Connect(function() Messages.Open(id, name) end)
		end
	end



	local bar = New("Frame", { BackgroundColor3 = RGB(20, 21, 24), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), Parent = page })
	local function BarKey(name: string, x: number, wide: number): any
		return (App.Button({ Name = name, BackgroundColor3 = bar.BackgroundColor3, Position = UDim2.new(if x < 0 then 1 else 0, x, 0, 3), Size = UDim2.fromOffset(wide, 44), Parent = bar }, LIFT, { Corner(22) }))
	end
	local back = BarKey("Back", 0, 44)
	Icon("Arrow", 20, WHITE, { Parent = back })
	local faceHolder = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 8), Size = UDim2.fromOffset(34, 34), Parent = bar })
	local title = Text("", 17, { FontFace = MEDIUM, Position = UDim2.fromOffset(88, 0), Size = UDim2.new(1, -184, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = bar })
	local callKeys = { BarKey("Call", -92, 44), BarKey("Video", -46, 44) }
	Icon("Phone", 21, LIVE, { Parent = callKeys[1] })
	New("Frame", { BackgroundColor3 = LIVE, AnchorPoint = App.Middle, Position = UDim2.new(0.5, -3, 0.5, 0), Size = UDim2.fromOffset(16, 13), Parent = callKeys[2] }, { Corner(4) })
	Icon("Play", 13, LIVE, { Rotation = 180, Position = UDim2.new(0.5, 9, 0.5, 0), Parent = callKeys[2] })
	for i, key in callKeys do
		key.Activated:Connect(function()
			if type(openThread) == "number" then App.Calls.Start(openThread, i == 2) end
		end)
	end

	local lines = App.List({ Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -106), Parent = page }, 0)
	New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = lines })
	local write = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 52), Parent = page })
	local box = New("TextBox", { Text = "", PlaceholderText = "Message", ClearTextOnFocus = false, FontFace = REGULAR, TextSize = 16, TextColor3 = WHITE, PlaceholderColor3 = SOFT, BackgroundColor3 = RAISED,
		Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -76, 0, 44), TextXAlignment = App.Left, ClipsDescendants = true, Parent = write },
		{ Corner(22), New("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 12) }) })
	local go = App.Button({ Name = "Send", BackgroundColor3 = GREEN, Position = UDim2.new(1, -56, 0, 4), Size = UDim2.fromOffset(44, 44), Parent = write }, GREEN_DOWN, { Corner(22) })
	Icon("Arrow", 22, WHITE, { Rotation = 90, Parent = go })

	local ask = App.Button({ Name = "Ask", BackgroundColor3 = BLACK, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4), Size = UDim2.fromOffset(142, 44), Parent = write }, RAISED,
		{ Corner(22), New("UIStroke", { Color = GREEN, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	Text(ASK, 15, { FontFace = MEDIUM, TextColor3 = LIVE, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = ask })

	local function DrawThread()
		App.Clear(lines)
		local thread = threads[openThread]
		if not thread then return end
		for i, line in thread.Lines do
			local before, after = thread.Lines[i - 1], thread.Lines[i + 1]
			if not before or line.At - before.At > QUIET then
				Text(line.Time, 12, { LayoutOrder = i * 2 - 1, TextColor3 = SOFT, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 28), Parent = lines })
			end
			if line.Kind == "Note" then
				local note = Text(line.Text, 13, { LayoutOrder = i * 2, TextColor3 = RED, TextWrapped = true, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = lines })
				New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12), Parent = note })
				continue
			end

			local together = after ~= nil and after.Kind == line.Kind and after.At - line.At <= QUIET
			local side = if line.Kind == "Mine" then 1 else 0
			local row = New("Frame", { LayoutOrder = i * 2, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = lines },
				{ New("UIPadding", { PaddingBottom = UDim.new(0, if together then 3 else 11) }) })
			local bubble = Text(line.Text, 16, { AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), AutomaticSize = Enum.AutomaticSize.XY, TextWrapped = true, RichText = false,
				BackgroundTransparency = 0, BackgroundColor3 = if side == 1 then GREEN else RAISED, TextColor3 = WHITE, Parent = row })
			New("UISizeConstraint", { MaxSize = Vector2.new(204, math.huge), Parent = bubble })
			New("UIPadding", { PaddingLeft = UDim.new(0, 13), PaddingRight = UDim.new(0, 13), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = bubble })
			Corner(18).Parent = bubble
		end
		task.defer(function() lines.CanvasPosition = Vector2.new(0, math.max(0, lines.AbsoluteCanvasSize.Y - lines.AbsoluteWindowSize.Y)) end)
	end

	local function Thread(id: any, name: string): Thread
		local thread = threads[id]
		if not thread then
			thread = { Name = name, Lines = {}, Unread = 0 }
			threads[id] = thread
		end
		return thread
	end

	local function Add(id: any, kind: string, text: string, quiet: boolean?)
		local thread = threads[id]
		if not thread then return end
		table.insert(thread.Lines, { Kind = kind, Text = text, Time = App.Time(), At = os.clock() })
		if #thread.Lines > KEEP then table.remove(thread.Lines, 1) end
		if App.Up("Thread") and openThread == id then
			DrawThread()
		elseif not quiet then
			thread.Unread += 1
			Notify.Show(thread.Name, text)
		end
		if App.Up("Messages") then DrawContacts() end
	end

	function Messages.Show()
		DrawContacts()
		App.Go("Messages")
	end
	function Messages.Open(id: any, name: string)
		local thread = Thread(id, name)
		openThread, thread.Unread = id, 0
		title.Text, box.Text = name, ""
		App.Clear(faceHolder)
		App.Face(id, name, 34, LIFT, WHITE, { Parent = faceHolder })
		local real = thread.Reply == nil
		box.Visible, go.Visible, ask.Visible = real, real, not real
		for _, key in callKeys do key.Visible = real end
		title.Size = UDim2.new(1, if real then -184 else -100, 1, 0)
		App.Go("Thread")
		DrawThread()
	end
	function Messages.Back(): boolean
		if App.Current() ~= "Thread" then return false end
		Messages.Show()
		return true
	end
	back.Activated:Connect(Messages.Show)

	function Messages.Note(id: number, name: string, text: string)
		Thread(id, name)
		Add(id, "Note", text)
	end
	function Messages.Problem(id: number, name: string, text: string)
		Thread(id, name)
		Add(id, "Note", text, true)
	end




	local function Follow(channel: Instance)
		if not channel:IsA("TextChannel") then return end
		if not channel:GetAttribute("PhoneThread") then return end
		local a, b = channel.Name:match("^Text (%-?%d+)%-(%-?%d+)$")
		local one, two = tonumber(a), tonumber(b)
		if one ~= player.UserId and two ~= player.UserId then return end
		local id = if one == player.UserId then two else one
		local other = id and Players:GetPlayerByUserId(id)
		if not other then return end
		Thread(id, ShownAs.Name(other)).Channel = channel
		channel.MessageReceived:Connect(function(message: TextChatMessage)
			if not message.TextSource then return end
			local mine = message.TextSource.UserId == player.UserId
			Add(id, if mine then "Mine" else "Theirs", message.Text, mine)
		end)
	end

	local function Meet(other: Player)
		other:GetAttributeChangedSignal("ShownName"):Connect(function()
			local thread = threads[other.UserId]
			if thread then thread.Name, thread.Unread = ShownAs.Name(other), 0 table.clear(thread.Lines) end
			if App.Current() == "Thread" and openThread == other.UserId then Messages.Show() elseif App.Up("Messages") then DrawContacts() end
		end)
	end
	Players.PlayerAdded:Connect(Meet)
	for _, other in Players:GetPlayers() do Meet(other) end
	local channels = TextChatService:WaitForChild("TextChannels")
	channels.ChildAdded:Connect(Follow)
	for _, channel in channels:GetChildren() do Follow(channel) end

	local busy = false
	local function Send()
		local id = openThread
		local thread = threads[id]
		if not thread or busy then return end
		local text = box.Text:match("^%s*(.-)%s*$")
		if text == "" then return end
		busy = true
		local problem
		if not (thread.Channel and thread.Channel.Parent) then
			local ok, channel, why = pcall(remote.InvokeServer, remote, "Open", id)
			if ok and channel then
				if not thread.Channel or not thread.Channel.Parent then Follow(channel) end
			else
				problem = if ok then why else "No signal. Try again"
			end
		end
		if not problem and thread.Channel then
			local ok, message = pcall(thread.Channel.SendAsync, thread.Channel, text)
			if not ok or message.Status ~= Enum.TextChatMessageStatus.Success and message.Status ~= Enum.TextChatMessageStatus.Sending then
				problem = "Not sent. Try again"
			end
		end
		busy = false
		if problem then
			Add(id, "Note", problem, true)
		elseif openThread == id then
			box.Text = ""
		end
	end
	go.Activated:Connect(Send)
	box.FocusLost:Connect(function(enter) if enter then Send() end end)
	ask.Activated:Connect(function()
		local id = openThread
		local thread = threads[id]
		if busy or not thread or not thread.Reply then return end
		busy = true
		Add(id, "Mine", ASK, true)
		task.wait(1.2)
		busy = false
		Add(id, "Theirs", thread.Reply())
	end)

	local function Pin(kind: string, found: string)
		return function(): string
			local where = Places.Nearest(kind)
			if not where then return "Not around right now." end
			App.Waypoint(where)
			return found
		end
	end
	Thread("Porch Pirate", "Porch Pirate").Reply = Pin("Job", "Dropped you a pin. Come alone.")
	Thread("Scrap Dealer", "Scrap Dealer").Reply = Pin("Scrap", "At the yard. Pin's on your map. Scrap copper wire, I take it all.")

	Players.PlayerAdded:Connect(function() if App.Up("Messages") then DrawContacts() end end)
	Players.PlayerRemoving:Connect(function(other)
		threads[other.UserId] = nil
		task.defer(function()
			if App.Up("Messages") or App.Up("Thread") and openThread == other.UserId then Messages.Show() end
		end)
	end)

	return Messages
end
