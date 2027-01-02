




local ContextActionService = game:GetService("ContextActionService")
local GroupService = game:GetService("GroupService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ATMConfig = require(ReplicatedStorage:WaitForChild("ATMConfig"))
local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Client = ReplicatedStorage:WaitForChild("Client")
local ChatCommands = require(Client:WaitForChild("ChatCommands"))
local KeyMenu = require(Client:WaitForChild("KeyMenu"))
local PhoneLook = require(Client:WaitForChild("PhoneLook"))
local GuideSteps = require(Client:WaitForChild("GuideSteps"))
local StarterGun = require(Client:WaitForChild("StarterGun"))
local folder = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ATM")
local menuRE = folder:WaitForChild("Menu")
local bankRF = folder:WaitForChild("Bank")
local codesRF = folder:WaitForChild("Codes")

local player = Players.LocalPlayer
local New = UIStyle.Make
local REACH = 12
local QUICK = { 100, 500, 1000, 5000 }
local WAIT = 0.9
local LOG_KEPT, LOG_ROWS = 60, 6
local CODE_LONG = 16

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local NAVY = ATMConfig.BankColour
local PAPER, INK, FAINT = Color3.fromRGB(236, 240, 245), Color3.fromRGB(22, 30, 44), Color3.fromRGB(86, 96, 112)
local GREY, RED, GREEN = Color3.fromRGB(84, 94, 108), Color3.fromRGB(172, 44, 40), Color3.fromRGB(24, 112, 68)
local AMBER = Color3.fromRGB(146, 84, 0)
local DARK, METAL = Color3.fromRGB(34, 37, 39), Color3.fromRGB(206, 211, 214)
local BOLD = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Bold)
local PLAIN = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Medium)
local MONO = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium)



local WIDE, TALL = 680, 366
local GLASS = { X = 56, Y = 52, W = 336, H = 296 }
local KEY = 34
local ROW_TOP, ROW, ROW_EACH = 92, 48, 51
local PAD_X, PAD_Y, PAD_W, PAD_H, PAD_GAP = 452, 102, 50, 48, 6

local gui = New("ScreenGui", { Name = "ATMMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui") })
gui:SetAttribute("OwnSounds", true)
require(Client.MenuPrompts)(gui, "Enabled")
New("Frame", { Name = "Shade", Active = true, BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })

local function Box(parent: Instance, name: string, x: number, y: number, w: number, h: number, colour: Color3, corner: number?): Frame
	local box = New("Frame", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = colour, BorderSizePixel = 0 })
	if corner then New("UICorner", { CornerRadius = UDim.new(0, corner), Parent = box }) end
	box.Parent = parent
	return box
end
local function Write(parent: Instance, text: string, size: number, x: number, y: number, w: number, h: number, props: { [string]: any }?): TextLabel
	local label = New("TextLabel", { Text = text, TextSize = size, FontFace = BOLD, TextColor3 = INK, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		TextXAlignment = Enum.TextXAlignment.Left })
	for name, value in props or {} do (label :: any)[name] = value end
	label.Parent = parent
	return label
end
local CENTRE, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local machine = New("Frame", { Name = "Machine", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIDE, TALL), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, {
	New("UICorner", { CornerRadius = UDim.new(0, 10) }),
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(158, 165, 169), Color3.fromRGB(112, 119, 123)) }),
	New("UIStroke", { Color = DARK, Thickness = 2 }),
})
machine:SetAttribute("KeepColour", true)
local fit = New("UIScale", { Parent = machine })
machine.Parent = gui


local sign = Box(machine, "Sign", 0, 0, WIDE, 36, NAVY, 10)
Box(sign, "Square", 0, 18, WIDE, 18, NAVY)
Box(sign, "Edge", 0, 36, WIDE, 2, DARK)
local bankName = New("Frame", { Name = "Bank", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), ZIndex = 2, Parent = sign }, {
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local logo = PhoneLook.Logo("Bank")
if logo then
	logo.Size = UDim2.fromOffset(24, 24)
	logo.Parent = bankName
end
Write(bankName, ATMConfig.BankName, 20, 0, 0, 0, 36, { AutomaticSize = Enum.AutomaticSize.X, TextColor3 = WHITE, LayoutOrder = 1 })


local bezel = Box(machine, "Bezel", GLASS.X - 8, GLASS.Y - 8, GLASS.W + 16, GLASS.H + 16, DARK, 6)
local glass = Box(bezel, "Glass", 8, 8, GLASS.W, GLASS.H, PAPER)
glass.ClipsDescendants = true
local head = Box(glass, "Head", 0, 0, GLASS.W, 38, NAVY)
head.ZIndex = 2
local title = Write(head, "", 17, 12, 0, 170, 38, { TextColor3 = WHITE, TextTruncate = Enum.TextTruncate.AtEnd })
local headBalance = Write(head, "", 16, GLASS.W - 152, 0, 140, 38, { TextColor3 = WHITE, FontFace = MONO, TextXAlignment = RIGHT })

local pages: { [string]: Frame } = {}
for _, name in { "Main", "Withdraw", "Amount", "Wait", "Done", "Log", "Codes" } do
	pages[name] = New("Frame", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38), Visible = false, Parent = glass })
end
Write(pages.Main, "Balance", 14, 16, 43, 200, 18, { TextColor3 = FAINT, FontFace = PLAIN })
local balance = Write(pages.Main, "", 40, 16, 62, GLASS.W - 32, 46)
local carried = Write(pages.Main, "", 14, 16, 112, GLASS.W / 2 - 20, 18, { TextColor3 = FAINT, FontFace = PLAIN })
Write(pages.Withdraw, "Choose an amount", 16, 0, 14, GLASS.W, 26, { TextXAlignment = CENTRE })
Write(pages.Amount, "Your amount", 16, 0, 14, GLASS.W, 26, { TextXAlignment = CENTRE })
local field = Box(pages.Amount, "Field", 48, 58, GLASS.W - 96, 54, WHITE)
New("UIStroke", { Color = NAVY, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = field })
local typedLabel = Write(field, "", 30, 0, 0, GLASS.W - 112, 54, { FontFace = MONO, TextXAlignment = RIGHT })
local most = Write(pages.Amount, "", 13, 0, 118, GLASS.W, 20, { TextColor3 = FAINT, FontFace = PLAIN, TextXAlignment = CENTRE })
Write(pages.Wait, "Please wait", 22, 0, 78, GLASS.W, 30, { TextXAlignment = CENTRE })
local waitBar = Box(Box(pages.Wait, "Track", 88, 122, GLASS.W - 176, 8, Color3.fromRGB(198, 206, 217)), "Bar", 0, 0, 0, 8, NAVY)
local slip = Box(pages.Done, "Slip", 68, 0, GLASS.W - 136, 98, WHITE)
local slipLines = {}
for i = 1, 4 do
	slipLines[i] = { Write(slip, "", 13, 12, 6 + (i - 1) * 21, 176, 20, { FontFace = MONO }), Write(slip, "", 13, 12, 6 + (i - 1) * 21, 176, 20, { FontFace = MONO, TextXAlignment = RIGHT }) }
end
local answer = Write(pages.Done, "", 15, 20, 106, GLASS.W - 40, 44, { TextWrapped = true, TextXAlignment = CENTRE })
local logRows = {}
for i = 1, LOG_ROWS do
	local row = Box(pages.Log, "Row", 0, 6 + (i - 1) * 28, GLASS.W, 28, if i % 2 == 0 then PAPER else PAPER:Lerp(NAVY, 0.08))
	logRows[i] = { Row = row, At = Write(row, "", 13, 12, 0, 50, 28, { FontFace = MONO, TextColor3 = FAINT }), What = Write(row, "", 15, 66, 0, 120, 28, { FontFace = PLAIN }),
		Money = Write(row, "", 15, GLASS.W - 152, 0, 140, 28, { FontFace = MONO, TextXAlignment = RIGHT }) }
end
local nothing = Write(pages.Log, "Nothing yet", 16, 0, 78, GLASS.W, 30, { TextXAlignment = CENTRE, TextColor3 = FAINT })
Write(pages.Log, "Since you joined", 12, 0, 178, GLASS.W, 18, { TextXAlignment = CENTRE, TextColor3 = FAINT, FontFace = PLAIN })
Write(pages.Codes, if ATMConfig.ServerOnGamePage then "Community server: on our game page" else "Join our community", 15, 16, 46, GLASS.W - 32, 20, { TextXAlignment = CENTRE })
local codeBox = New("TextBox", { Name = "Code", Text = "", PlaceholderText = "Code", PlaceholderColor3 = FAINT, TextSize = 24, FontFace = MONO, TextColor3 = INK, BackgroundColor3 = WHITE, BorderSizePixel = 0,
	ClearTextOnFocus = false, Position = UDim2.fromOffset(24, 74), Size = UDim2.fromOffset(GLASS.W - 48, 46), Parent = pages.Codes }, {
	New("UIStroke", { Color = NAVY, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
})
local result = Write(pages.Codes, "", 17, 8, 126, GLASS.W - 16, 24, { Name = "Result", TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd })


Box(machine, "Plate", PAD_X - 6, PAD_Y - 6, 230, 222, Color3.fromRGB(88, 94, 98), 8)
local reader = Box(machine, "Reader", PAD_X, 44, 218, 50, DARK, 6)
Write(reader, "Card", 13, 12, 0, 60, 50, { TextColor3 = METAL })
Box(reader, "Slot", 70, 14, 122, 6, BLACK, 3)
local card = Box(reader, "Card", 82, 17, 98, 22, NAVY:Lerp(WHITE, 0.16), 3)
Box(card, "Stripe", 0, 6, 98, 5, BLACK)
Box(reader, "Light", 200, 13, 8, 8, Color3.fromRGB(110, 226, 140), 4)
local cash = Box(machine, "Cash", PAD_X, 320, 218, 36, DARK, 6)
Write(cash, "Cash", 13, 12, 0, 50, 36, { TextColor3 = METAL })
Box(cash, "Slot", 62, 6, 146, 6, BLACK, 3)
local tray = New("Frame", { Name = "Tray", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(70, 9), Size = UDim2.fromOffset(130, 24), Parent = cash })
local notes = {}
for i = 1, 3 do
	notes[i] = Box(tray, "Note", (i - 1) * 3, -26, 120, 20, Color3.fromRGB(150, 178, 140):Lerp(BLACK, (3 - i) * 0.12), 2)
	Box(notes[i], "Band", 50, 0, 20, 20, Color3.fromRGB(108, 140, 100))
end




local sounds = {}
for name, info in { Beep = { "rbxasset://sounds/electronicpingshort.wav", 0.15 }, Click = { "rbxassetid://9120098454", 0.3 }, Clunk = { "rbxassetid://89922982008906", 0.5 } } do
	sounds[name] = New("Sound", { Name = "ATM" .. name, SoundId = info[1], Volume = info[2], Parent = SoundService })
end
local function Play(name: string, pitch: number)
	sounds[name].PlaybackSpeed, sounds[name].TimePosition = pitch * (if name == "Beep" then 0.6 else 1), 0
	sounds[name]:Play()
end


local function Raise(key: GuiObject)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(192, 196, 200)), Parent = key })
end


local function Hover(button: GuiButton, over: GuiObject, corner: number)
	local lit = New("Frame", { Name = "Lit", BackgroundColor3 = WHITE, BackgroundTransparency = 0.86, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, Parent = over }, {
		New("UICorner", { CornerRadius = UDim.new(0, corner) }),
	})
	button.MouseEnter:Connect(function() lit.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse end)
	button.MouseLeave:Connect(function() lit.Visible = false end)
	button:GetPropertyChangedSignal("Visible"):Connect(function() lit.Visible = false end)
end


local function Sink(key: GuiObject, colour: Color3)
	key.BackgroundColor3 = colour:Lerp(BLACK, 0.3)
	TweenService:Create(key, TweenInfo.new(0.2), { BackgroundColor3 = colour }):Play()
	Play("Click", 1.2)
end

type Option = { Text: string, Run: () -> (), Quiet: boolean? }
local options: { [number]: Option } = {}
local sides = {}
for i = 1, 8 do
	local right = i > 4
	local y = GLASS.Y + ROW_TOP + ((i - 1) % 4) * ROW_EACH
	local key = Box(machine, "SideKey", if right then GLASS.X + GLASS.W + 12 else GLASS.X - 12 - KEY, y + (ROW - KEY) / 2, KEY, KEY, METAL, 5)
	New("UIStroke", { Color = DARK, Thickness = 1.5, Parent = key })
	Raise(key)

	local hit = New("TextButton", { Name = "Option", Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(if right then GLASS.X + GLASS.W / 2 + 3 else GLASS.X - 12 - KEY, y),
		Size = UDim2.fromOffset(GLASS.W / 2 - 3 + 12 + KEY, ROW), ZIndex = 5, Visible = false, Parent = machine })
	local tab = Box(hit, "Tab", if right then 0 else KEY + 12, 3, GLASS.W / 2 - 3, ROW - 6, NAVY)
	local label = Write(tab, "", 17, 12, 0, GLASS.W / 2 - 27, ROW - 6, { TextColor3 = WHITE, TextXAlignment = if right then RIGHT else Enum.TextXAlignment.Left })
	Hover(hit, tab, 0)
	sides[i] = { Hit = hit, Tab = tab, Label = label }
	hit.Activated:Connect(function()
		local option = options[i]
		if not option then return end
		Sink(key, METAL)
		Play("Beep", 1.7)
		option.Run()
	end)
end


local tabs = Box(glass, "Tabs", 0, 38, GLASS.W, 38, NAVY)
local tabKeys: { [string]: { Hit: TextButton, Line: Frame } } = {}
for i, info in { { "Main", "ATM" }, { "Codes", "Codes" } } do
	local hit = New("TextButton", { Name = info[2], Text = info[2], TextSize = 16, FontFace = BOLD, AutoButtonColor = false, BorderSizePixel = 0,
		Position = UDim2.fromOffset((i - 1) * GLASS.W / 2, 0), Size = UDim2.fromOffset(GLASS.W / 2, 38), Parent = tabs })
	tabKeys[info[1]] = { Hit = hit, Line = Box(hit, "Line", 0, 35, GLASS.W / 2, 3, NAVY) }
end



local page = "Main"
local typed = ""
local visit = 0
local busy, doing = false, nil :: string?
local logFrom = 0
local log: { { At: string, What: string, Change: number } } = {}
local padKeys: { [string]: TextButton } = {}

local function Money(n: number): string
	local text = tostring(math.floor(math.abs(n)))
	repeat
		local changed
		text, changed = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	until changed == 0
	return (if n < 0 then "-$" else "$") .. text
end


local had: number? = player:GetAttribute("BankBalance")
local function ShowBalance()
	local now = player:GetAttribute("BankBalance") or 0
	balance.Text, headBalance.Text = Money(now), Money(now)
	balance.TextSize = if #balance.Text > 12 then 30 else 40
end
player:GetAttributeChangedSignal("BankBalance"):Connect(function()
	local now: number? = player:GetAttribute("BankBalance")
	if had and now and now ~= had then
		table.insert(log, 1, { At = os.date("%H:%M") :: string, What = doing or (if now > had then "Paid in" else "Paid out"), Change = now - had })
		log[LOG_KEPT + 1] = nil
	end
	had = now
	ShowBalance()
end)

local Show: (string) -> ()
local Close: () -> ()

local function ShowTyped()
	typedLabel.Text = if typed == "" then "$0" else Money(tonumber(typed) :: number)
	typedLabel.TextColor3 = if typed == "" then FAINT else INK
	most.Text, most.TextColor3 = "Up to " .. Money(ATMConfig.MaxWithdraw), FAINT
end

local elsewhere = false
local function Ask(action: string, amount: number?)
	if busy then
		Play("Beep", 0.6)
		return
	end
	busy, doing = true, if action == "Deposit" then "Cash in" elseif action == "Collect" then "Pay" else "Cash out"
	local mine, started = visit, os.clock()
	Show("Wait")
	local ok, success, message = pcall(bankRF.InvokeServer, bankRF, action, amount)
	task.wait(math.max(0, WAIT - (os.clock() - started)))
	local what = doing
	busy, doing = false, nil
	if visit ~= mine then return end
	success = ok and success
	elsewhere = ok and message == "Try another ATM"

	local words = if not ok then "No answer" else (string.gsub(message, "%$(%d+)", function(n) return Money(tonumber(n) :: number) end))
	local sum = success and string.match(words, "%$[%d,]+")
	for i, line in { { ATMConfig.BankName, "" }, { os.date("%H:%M") :: string, "" }, { what :: string, sum or "" }, { "Balance", Money(player:GetAttribute("BankBalance") or 0) } } do
		slipLines[i][1].Text, slipLines[i][2].Text = line[1], line[2]
	end
	slip.Visible = success
	answer.Position = UDim2.fromOffset(20, if success then 106 else 70)
	answer.Text, answer.TextColor3 = words, if success then INK else RED
	Show("Done")
	if success and not GuiService.ReducedMotionEnabled then
		slip.Position = UDim2.fromOffset(68, -98)
		TweenService:Create(slip, TweenInfo.new(0.45, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(68, 0) }):Play()
	end
	title.Text = if not success then "Sorry" elseif action == "Withdraw" then "Take your cash" else "Paid in"
	Play("Beep", if success then 2 else 0.6)
	if success then Play("Clunk", 1) end
	if success and action == "Withdraw" then
		for i, note in notes do TweenService:Create(note, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, i * 0.07), { Position = UDim2.fromOffset((i - 1) * 3, i) }):Play() end
	end
end

local function TakeOut()
	local amount = tonumber(typed)
	if not amount or amount < 1 then
		most.Text, most.TextColor3 = "Enter an amount", RED
		Play("Beep", 0.6)
		return
	end
	Ask("Withdraw", amount)
end


local GOOD_LATER = { ["Slow down"] = true, ["Play more"] = true, ["Try again"] = true, Used = true }
local function Redeem()
	if busy or codeBox.Text == "" then
		Play("Beep", 0.6)
		return
	end
	busy, doing = true, "Code"
	local mine = visit
	result.Text, result.TextColor3 = "Checking", FAINT
	local ok, success, message = pcall(codesRF.InvokeServer, codesRF, codeBox.Text)
	success = ok and success
	if visit == mine then
		result.Text = if ok then message else "No answer"
		result.TextColor3 = if success then GREEN elseif GOOD_LATER[message] then AMBER else RED
		if success then codeBox.Text = "" end
		Play("Beep", if success then 2 else 0.6)
		if success then Play("Clunk", 1) end
	end
	task.wait(0.2)
	busy, doing = false, nil
end

local function JoinGroup()
	local ok, status = pcall(GroupService.PromptJoinAsync, GroupService, game.CreatorId)
	if not ok or page ~= "Codes" then return end
	if status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember then result.Text, result.TextColor3 = "Joined", GREEN
	elseif status == Enum.GroupMembershipStatus.JoinRequestPending then result.Text, result.TextColor3 = "Asked", AMBER end
end

local function Back()
	if page == "Wait" then return end
	if page == "Main" then Close()
	elseif page == "Amount" then Show("Withdraw")
	else Show("Main") end
end

local function DrawLog()
	for i, row in logRows do
		local entry = log[logFrom + i]
		row.Row.Visible = entry ~= nil
		if not entry then continue end
		row.At.Text, row.What.Text = entry.At, entry.What
		row.Money.Text, row.Money.TextColor3 = (if entry.Change > 0 then "+" else "") .. Money(entry.Change), if entry.Change > 0 then GREEN else INK
	end
	nothing.Visible = #log == 0
end

local home: Option = { Text = "Main menu", Run = function() Show("Main") end, Quiet = true }
local leave: Option = { Text = "Take card", Run = function() Close() end, Quiet = true }
local back: Option = { Text = "Back", Run = Back, Quiet = true }

local function Route()
	if (require(Client:WaitForChild("Places")) :: any).RoutePay() then Close() else Play("Beep", 0.6) end
end

local PAGES: { [string]: { Title: string, First: number?, Options: () -> { [number]: Option } } } = {
	Main = { Title = "Welcome", First = 3, Options = function()
		local due = player:GetAttribute("PayDue") or 0
		return { [6] = if due > 0 then { Text = "Collect " .. Money(due), Run = function() Ask("Collect") end } else nil :: any, [3] = { Text = "Withdraw", Run = function() Show("Withdraw") end }, [4] = { Text = "Pay in all", Run = function() Ask("Deposit") end },
			[7] = { Text = "Transactions", Run = function() logFrom = 0 Show("Log") end }, [8] = leave }
	end },
	Withdraw = { Title = "Withdraw", First = 1, Options = function()
		local list: { [number]: Option } = { [5] = { Text = "Other amount", Run = function() typed = "" Show("Amount") end }, [8] = back }
		for i, amount in QUICK do list[i] = { Text = Money(amount), Run = function() Ask("Withdraw", amount) end } end
		return list
	end },
	Amount = { Title = "Withdraw", First = 8, Options = function() return { [4] = back, [8] = { Text = "Take out", Run = TakeOut } } end },
	Codes = { Title = "", First = 0, Options = function()
		return { [3] = { Text = "Join group", Run = JoinGroup }, [7] = { Text = "Redeem", Run = Redeem }, [8] = leave }
	end },
	Wait = { Title = "", Options = function() return {} end },
	Done = { Title = "", First = 8, Options = function() return { [3] = if elsewhere then { Text = "Route", Run = Route } else nil :: any, [4] = home, [8] = leave } end },
	Log = { Title = "Transactions", First = 8, Options = function()
		return { [4] = if #log > logFrom + LOG_ROWS then { Text = "Older", Run = function() logFrom += LOG_ROWS Show("Log") end } else nil :: any, [8] = back }
	end },
}

local function Keys()
	options = PAGES[page].Options()
	for i, side in sides do
		local option = options[i]
		side.Hit.Visible = option ~= nil
		if option then side.Label.Text, side.Tab.BackgroundColor3 = option.Text, if option.Quiet then GREY else NAVY end
	end
	StarterGun.Ring(sides[4].Tab, page == "Main" and GuideSteps.Need(GuideSteps.Step()) == GuideSteps.PAID)
end
player:GetAttributeChangedSignal("PayDue"):Connect(function() if page == "Main" then Keys() end end)

function Show(name: string)
	page = name
	local info = PAGES[name]
	local top = tabKeys[name] ~= nil
	title.Text = if top then "Welcome, " .. (ShownAs.Also(player) or ShownAs.Name(player)) else info.Title
	title.Size = UDim2.fromOffset(if top then GLASS.W - 24 else 170, 38)
	headBalance.Visible = not top and name ~= "Wait"
	tabs.Visible = top and not Hell.On()
	for other, tab in tabKeys do
		local here = other == name
		tab.Hit.BackgroundColor3, tab.Hit.TextColor3, tab.Line.Visible = if here then PAPER else GREY, if here then INK else WHITE, here
	end
	if name == "Codes" then result.Text = "" else codeBox:ReleaseFocus() end
	for other, frame in pages do frame.Visible = other == name end
	Keys()
	for _, key in padKeys do key.Selectable = name == "Amount" end
	if name == "Main" then carried.Text = "On you " .. Money((CarriedMoney.Of(player)))
	elseif name == "Amount" then ShowTyped()
	elseif name == "Log" then DrawLog()
	elseif name == "Wait" then
		waitBar.Size = UDim2.fromOffset(0, 8)
		TweenService:Create(waitBar, TweenInfo.new(WAIT, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(GLASS.W - 176, 8) }):Play()
	end
	if name ~= "Done" then for i, note in notes do note.Position = UDim2.fromOffset((i - 1) * 3, -26) end end

	local picked = GuiService.SelectedObject
	if picked and picked:IsDescendantOf(gui) then
		local first = if name == "Main" and CarriedMoney.Of(player) > 0 then 4 else info.First
		GuiService.SelectedObject = if name == "Amount" and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then padKeys["5"] elseif first == 0 then codeBox elseif first then sides[first].Hit else nil
	end
end

for name, tab in tabKeys do
	tab.Hit.Activated:Connect(function()
		if name == page and not GuiService.SelectedObject then return end
		Play("Beep", 1.7)
		Show(name)
	end)
end

codeBox:GetPropertyChangedSignal("Text"):Connect(function()
	local text = string.sub((string.gsub(string.upper(codeBox.Text), "[^%w]", "")), 1, CODE_LONG)
	if text ~= codeBox.Text then codeBox.Text = text end
end)
codeBox.FocusLost:Connect(function(enter: boolean)
	if enter and page == "Codes" and gui.Enabled then Redeem() end
end)



local function Digits(more: string)
	if page == "Codes" then
		codeBox.Text ..= more
		Play("Beep", 1.35)
		return
	end
	if page == "Withdraw" then
		typed = ""
		Show("Amount")
	end
	if page ~= "Amount" then return end
	local whole = tonumber(typed .. more) :: number
	if whole > ATMConfig.MaxWithdraw then
		Play("Beep", 0.6)
		return
	end
	typed = if whole == 0 then "" else tostring(whole)
	ShowTyped()
	Play("Beep", 1.35)
end
local function Enter()
	if page == "Amount" then TakeOut() elseif page == "Codes" then Redeem() elseif page == "Done" then Show("Main") end
end
local FUNCTIONS = {
	Cancel = Back,
	Clear = function()
		typed, codeBox.Text = "", ""
		if page == "Amount" then ShowTyped() end
	end,
	Enter = Enter,
}
local function PadKey(text: string, column: number, row: number, high: number, colour: Color3, ink: Color3)
	local key = New("TextButton", { Name = "Pad" .. text, Text = text, TextSize = if FUNCTIONS[text] then 13 else 21, FontFace = BOLD, TextColor3 = ink, AutoButtonColor = false, BackgroundColor3 = colour, BorderSizePixel = 0,
		Position = UDim2.fromOffset(PAD_X + (column - 1) * (PAD_W + PAD_GAP), PAD_Y + (row - 1) * (PAD_H + PAD_GAP)), Size = UDim2.fromOffset(PAD_W, PAD_H * high + PAD_GAP * (high - 1)), Selectable = false }, {
		New("UICorner", { CornerRadius = UDim.new(0, 5) }),
		New("UIStroke", { Color = DARK, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	Raise(key)
	key.Parent = machine
	Hover(key, key, 5)
	padKeys[text] = key
	key.Activated:Connect(function()
		Sink(key, colour)
		if FUNCTIONS[text] then
			Play("Beep", 1.7)
			FUNCTIONS[text]()
		else Digits(text) end
	end)
end
for i, text in { "1", "2", "3", "4", "5", "6", "7", "8", "9", "00", "0", "000" } do PadKey(text, (i - 1) % 3 + 1, (i - 1) // 3 + 1, 1, METAL, INK) end
PadKey("Cancel", 4, 1, 1, RED, WHITE)
PadKey("Clear", 4, 2, 1, Color3.fromRGB(222, 172, 58), INK)
PadKey("Enter", 4, 3, 2, GREEN, WHITE)


local NUMBERS: { [Enum.KeyCode]: string } = {}
for i, name in { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero" } do
	NUMBERS[(Enum.KeyCode :: any)[name]] = tostring(i % 10)
	NUMBERS[(Enum.KeyCode :: any)["Keypad" .. name]] = tostring(i % 10)
end
local function OnKey(_, state: Enum.UserInputState, input: InputObject)
	if UserInputService:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	local digit = NUMBERS[input.KeyCode]
	if not digit and KeyMenu.On() and input.KeyCode == Enum.KeyCode.Return then return Enum.ContextActionResult.Pass end
	if not digit and page ~= "Amount" and page ~= "Done" then return Enum.ContextActionResult.Pass end
	if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
	Sink(padKeys[digit or "Enter"], if digit then METAL else GREEN)
	if digit then
		Digits(digit)
		if KeyMenu.On() and page == "Amount" then GuiService.SelectedObject = sides[8].Hit end
	else task.spawn(Enter) end
	return Enum.ContextActionResult.Sink
end

require(Client:WaitForChild("PadClose"))(gui, "Enabled", function()
	if page == "Amount" and typed ~= "" and UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		typed = string.sub(typed, 1, -2)
		ShowTyped()
		Play("Beep", 1.35)
	elseif page == "Codes" and codeBox.Text ~= "" and UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		codeBox.Text = string.sub(codeBox.Text, 1, -2)
	else Back() end
end)
KeyMenu.OnHit(gui, function() Close() end)
UIStyle.CloseButton(machine, function()
	Play("Beep", 1.7)
	Close()
end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0, 18), BackgroundTransparency = 1, TextSize = 20, TextColor3 = Color3.new(1, 1, 1) })




local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	local across, high = math.min(view.X, gui.AbsoluteSize.X), if UIStyle.Touch() then view.Y - 10 else math.min(view.Y * 0.84, math.max(660, view.Y * 0.62))
	fit.Scale = math.max(0.5, math.min((across - 16) / WIDE, high / TALL))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)



local function Lift()
	local up = 0
	if UserInputService.OnScreenKeyboardVisible and codeBox:IsFocused() then
		local scale, middle = fit.Scale, gui.AbsoluteSize.Y / 2
		local function At(y: number): number return middle + (GLASS.Y + y - TALL / 2) * scale end
		local need = At(ROW_TOP + 2 * ROW_EACH + ROW) + 8 - UserInputService.OnScreenKeyboardPosition.Y
		up = math.clamp(need, 0, math.max(0, At(38 + 74) - 8))
	end
	machine.Position = UDim2.new(0.5, 0, 0.5, -up)
end
for _, name in { "OnScreenKeyboardVisible", "OnScreenKeyboardPosition" } do
	UserInputService:GetPropertyChangedSignal(name):Connect(function()
		if UserInputService.OnScreenKeyboardVisible and codeBox:IsFocused() then Lift() else task.delay(0.35, Lift) end
	end)
end
codeBox.Focused:Connect(Lift)

function Close()
	visit += 1
	ContextActionService:UnbindAction("ATMKeys")
	codeBox:ReleaseFocus()
	gui.Enabled = false
end

local function Near(part: BasePart?): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and part ~= nil and part.Parent ~= nil and (root.Position - part.Position).Magnitude <= REACH
end



local usePrompt: ProximityPrompt? = nil
ProximityPromptService.PromptShown:Connect(function(prompt) if prompt.Name == "Deposit" then usePrompt = prompt end end)
ProximityPromptService.PromptHidden:Connect(function(prompt) if prompt == usePrompt then usePrompt = nil end end)
local asked: { Action: string, Amount: number?, At: number }? = nil
local function FromChat(action: string): (amount: number | string) -> string?
	return function(amount)
		local sum: number? = if type(amount) == "number" then amount
			elseif action == "Withdraw" then math.min(player:GetAttribute("BankBalance") or 0, ATMConfig.MaxWithdraw) else nil
		if gui.Enabled then
			task.spawn(Ask, action, sum)
			return nil
		end
		local prompt = usePrompt
		if not (prompt and prompt.Parent and prompt.Enabled) then return "Not at an ATM" end
		asked = { Action = action, Amount = sum, At = os.clock() }
		prompt:InputHoldBegin()
		prompt:InputHoldEnd()
		return nil
	end
end
ChatCommands.Provide("Deposit", FromChat("Deposit"))
ChatCommands.Provide("Withdraw", FromChat("Withdraw"))

menuRE.OnClientEvent:Connect(function(part: BasePart?)
	visit += 1
	local mine = visit
	ShowBalance()
	codeBox.Text = ""
	Show("Main")
	local onPad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local carrying = (CarriedMoney.Of(player)) > 0
	sides[3].Hit:SetAttribute("PadFirst", (onPad and not carrying) or nil)
	sides[4].Hit:SetAttribute("PadFirst", (onPad and carrying) or nil)
	Fit()
	gui.Enabled = true
	Play("Clunk", 1.5)
	if not GuiService.ReducedMotionEnabled then
		machine.Position = UDim2.new(0.5, 0, 0.5, 30)
		TweenService:Create(machine, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	end
	local keys = { Enum.KeyCode.Return, Enum.KeyCode.KeypadEnter }
	for key in NUMBERS do table.insert(keys, key) end
	ContextActionService:BindActionAtPriority("ATMKeys", OnKey, false, Enum.ContextActionPriority.High.Value + 10, table.unpack(keys))
	if asked and os.clock() - asked.At < 3 then task.spawn(Ask, asked.Action, asked.Amount) end
	asked = nil

	while visit == mine do
		if not Near(part) then Close() break end
		task.wait(0.25)
	end
end)
