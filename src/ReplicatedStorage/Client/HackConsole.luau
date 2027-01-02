--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HackLines = require(script.Parent:WaitForChild("HackLines"))
local HackTerm = require(script.Parent:WaitForChild("HackTerm"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local New = UIStyle.Make

local MOST_ROWS = 30
local LEAST, SHARE, MOST = 170, 0.36, 0.62
local GAP, EDGE = 12, 6
local ASIDE = 0.14
local FACE, TOP, FOOT, PAD = 5, 22, 24, 6
local FOOT_FROM = 380
local FAST, SLOW, TYPED = { 0.03, 0.1 }, { 0.6, 1.4 }, 0.22
local WAITING = 6
local CHATTY: { [string]: number } = { Route = 0.25, Tune = 0.45, Dial = 0.45 }
local OK = Color3.fromRGB(78, 154, 6)

local function Box(name: string, colour: Color3, corner: number, props: { [string]: any }): Frame
	local box = New("Frame", { Name = name, BackgroundColor3 = colour, BorderSizePixel = 0 }, { New("UICorner", { CornerRadius = UDim.new(0, corner) }) })
	for property, value in props do box[property] = value end
	return box
end

local device = New("Frame", { Name = "Device", AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1, Visible = false, Active = true })
device:SetAttribute("KeepColour", true)
Box("Cable", Color3.fromRGB(14, 15, 16), 2, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(GAP + 8, 6), ZIndex = 0, Parent = device })
local body = Box("Rubber", Color3.fromRGB(20, 21, 23), 12, { Size = UDim2.fromScale(1, 1), Parent = device })
local face = Box("Face", Color3.fromRGB(50, 53, 57), 8, { Position = UDim2.fromOffset(FACE, FACE), Size = UDim2.new(1, -FACE * 2, 1, -FACE * 2), Parent = body })
New("TextLabel", { Name = "Make", BackgroundTransparency = 1, Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -40, 0, TOP), FontFace = HackTerm.Font, Text = "ROOK 2", TextSize = 12, TextColor3 = Color3.fromRGB(178, 184, 188), TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
local lamp = Box("Lamp", HackTerm.Colours.Ok, 4, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -PAD - 2, 0, TOP / 2), Size = UDim2.fromOffset(8, 8), Parent = face })
local foot = New("Frame", { Name = "Keys", AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 1, Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, FOOT), Parent = face }, {
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8) }),
})
for _ = 1, 4 do Box("Key", Color3.fromRGB(28, 30, 32), 3, { Size = UDim2.fromOffset(30, 10), Parent = foot }) end
local term = HackTerm.New(MOST_ROWS, { Position = UDim2.fromOffset(PAD, TOP), Parent = face })

local status = New("TextLabel", { Name = "Status", AnchorPoint = Vector2.new(0, 1), AutoLocalize = false, BackgroundColor3 = OK, BorderSizePixel = 0, FontFace = HackTerm.Font, Text = "", TextColor3 = HackTerm.Back,
	TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
local host = status:Clone()
host.Name, host.AnchorPoint, host.Position, host.Size, host.BackgroundTransparency, host.TextXAlignment, host.Parent = "Host", Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1), 1, Enum.TextXAlignment.Right, status



local placed: { any } = {}
local aside = 0



local function Place(room: number, size: Vector2): number
	if placed[1] == room and placed[2] == size and placed[3] == HackTerm.Measured then return aside end
	placed[1], placed[2], placed[3] = room, size, HackTerm.Measured
	local least = math.max(LEAST, size.X * SHARE)
	local free = room / 2 - size.X / 2 - GAP - EDGE
	aside = math.ceil(math.max(0, least - free))
	device.Visible = aside <= room * ASIDE and room / 2 - size.X / 2 - aside >= EDGE
	if not device.Visible then
		aside = 0
		return 0
	end
	local across, high = math.floor(math.clamp(free, least, size.X * MOST)), math.floor(size.Y)
	local keys = if high >= FOOT_FROM then FOOT else PAD
	device.Position = UDim2.new(0.5, math.floor(size.X / 2) + GAP - aside, 0.5, 14)
	device.Size = UDim2.fromOffset(across, high)
	foot.Visible = keys == FOOT
	local text = across - (FACE + PAD + HackTerm.Pad) * 2
	local tall = HackTerm.Biggest
	while tall > HackTerm.Smallest and HackTerm.Letter(tall) * HackLines.Columns > text do tall -= 1 end
	local each = math.ceil(tall * 1.14)
	term.Frame.Size = UDim2.new(1, -PAD * 2, 1, -TOP - keys - each)
	status.Position, status.Size, status.TextSize = UDim2.new(0, PAD, 1, -keys), UDim2.new(1, -PAD * 2, 0, each), tall
	host.TextSize = tall
	HackTerm.Fit(term, tall, Vector2.new(text, high - FACE * 2 - TOP - keys - each - HackTerm.Pad))
	return aside
end



type Run = { Talker: HackLines.Talker, Facts: (string?) -> HackLines.Facts, Queue: { string }, Slow: boolean, Over: boolean, Next: thread?, Small: number }
local run: Run? = nil

local function Between(range: { number }): number return range[1] + math.random() * (range[2] - range[1]) end


local function News(tone: string)
	local news = HackTerm.Colours[tone]
	if news then lamp.BackgroundColor3, status.BackgroundColor3 = news, if tone == "Ok" then OK else news end
end


local function Pump()
	local mine = run
	if not mine then return end
	if #mine.Queue == 0 then mine.Queue = HackLines.Say(mine.Talker, "Idle", mine.Facts()) end
	local line = table.remove(mine.Queue, 1) :: string
	local long = if HackLines.Typed(line) or HackLines.Load(line, 0) ~= line then TYPED else 0
	if device.Visible then HackTerm.Write(term, line, long * 0.8) end
	if not mine.Over then News(HackLines.Tone(line)) end
	mine.Slow = #mine.Queue == 0
	if mine.Slow and mine.Over then return end
	mine.Next = task.delay(if long > 0 then long elseif mine.Slow then Between(SLOW) else Between(FAST), Pump)
end

local HackConsole = { Frame = device, Place = Place }

local function Halt()
	if run and run.Next and coroutine.status(run.Next) == "suspended" then task.cancel(run.Next) end
	run = nil
end
function HackConsole.Stop()
	Halt()
	HackTerm.Shut(term)
end


function HackConsole.Start(talker: HackLines.Talker, facts: (string?) -> HackLines.Facts)
	Halt()
	HackTerm.Open(term)
	status.Text, host.Text = `[0] 0:{HackLines.Jobs[talker.Kind][1]}*`, `"{talker.Host}" `
	News("Ok")
	local mine: Run = { Talker = talker, Facts = facts, Queue = HackLines.Say(talker, "Start", {}), Slow = false, Over = false, Small = 0 }
	for _, line in HackLines.Say(talker, "Game", facts()) do table.insert(mine.Queue, line) end
	run = mine
	mine.Next = task.delay(FAST[2], Pump)
end


function HackConsole.Say(what: string)
	local mine = run
	if not mine or (mine.Over and what ~= "Late") then return end
	local facts = mine.Facts(what)
	if what == "good" and not HackLines.Further(mine.Talker, facts) then
		local now = os.clock()
		if #mine.Queue >= WAITING or now - mine.Small < (CHATTY[mine.Talker.Kind] or 0) then return end
		mine.Small = now
	else
		table.clear(mine.Queue)
		mine.Over = not (what == "good" or what == "round" or what == "bad" or what == "Low")
		if mine.Over then News(HackTerm.Ends[what]) end
	end
	local slow = mine.Slow
	for _, line in HackLines.Say(mine.Talker, what, facts) do table.insert(mine.Queue, line) end
	if slow then
		if mine.Next and coroutine.status(mine.Next) == "suspended" then task.cancel(mine.Next) end
		Pump()
	end
end

return HackConsole
