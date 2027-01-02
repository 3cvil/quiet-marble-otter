


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local Places = require(script.Parent.Parent:WaitForChild("Places"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PhoneBank")
local player = Players.LocalPlayer

local RGB = Color3.fromRGB
local NAVY, DEEP, PAPER, CARD = RGB(20, 60, 110), RGB(14, 44, 84), RGB(243, 245, 248), Color3.new(1, 1, 1)
local INK, SOFT, LINE = RGB(22, 30, 44), RGB(98, 108, 124), RGB(222, 227, 234)
local PALE = RGB(178, 203, 234)
local GREEN, RED = RGB(20, 122, 74), RGB(190, 40, 44)
local FEE = 0.1
local KEEP = 30
local CHIPS = { 50, 100, 500, 1000 }

type Payment = { Amount: number, Time: string, At: number, Who: string? }

return function(App: any)
	local New, Corner, Icon, Money = App.New, App.Corner, App.Icon, App.Money
	local SANS, MEDIUM, BOLD = App.Font("BuilderSans"), App.Font("BuilderSans", Enum.FontWeight.Medium), App.Font("BuilderSans", Enum.FontWeight.Bold)
	local Text = App.Writer(SANS, INK)

	local page = App.Screen("Bank", PAPER, NAVY)
	App.Splash("Bank", NAVY, function(cover)
		Icon("Bank", 54, App.White, { Position = UDim2.new(0.5, 0, 0.5, -22), Parent = cover })
		Text("Brimsdon Savings", 22, { FontFace = BOLD, TextColor3 = App.White, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, 14), Size = UDim2.new(1, 0, 0, 28), Parent = cover })
	end)

	local account, people, amount, done = App.View(page, "Account"), App.View(page, "People"), App.View(page, "Amount"), App.View(page, "Done")
	local top = account
	local function Turn(view: any)
		top = view
		App.Turn(page, view)
	end



	local scroll = App.List({ Parent = account })
	local head = New("Frame", { LayoutOrder = 1, BackgroundColor3 = NAVY, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 170), Parent = scroll })
	Icon("Bank", 20, App.White, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(16, 20), Parent = head })
	Text("Brimsdon Savings", 16, { FontFace = BOLD, TextColor3 = App.White, Position = UDim2.fromOffset(43, 8), Size = UDim2.new(1, -60, 0, 24), Parent = head })
	Text("Balance", 14, { TextColor3 = PALE, Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 18), Parent = head })
	local balance = Text("", 40, { FontFace = BOLD, TextColor3 = App.White, TextScaled = true, Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 0, 42), Parent = head })
	New("UITextSizeConstraint", { MaxTextSize = 40, MinTextSize = 18, Parent = balance })

	local send = App.Button({ Name = "Send", BackgroundColor3 = CARD, Position = UDim2.fromOffset(16, 112), Size = UDim2.new(0.5, -21, 0, 44), Parent = head }, PALE, { Corner(8) })
	send:SetAttribute("PadFirst", true)
	Text("Send money", 15, { FontFace = BOLD, TextColor3 = NAVY, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = send })
	local machine = App.Button({ Name = "Machine", BackgroundColor3 = NAVY, Position = UDim2.new(0.5, 5, 0, 112), Size = UDim2.new(0.5, -21, 0, 44), Parent = head }, DEEP,
		{ Corner(8), New("UIStroke", { Color = PALE, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	Text("Find an ATM", 15, { FontFace = BOLD, TextColor3 = App.White, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = machine })
	machine.Activated:Connect(function()
		local at = if (player:GetAttribute("PayDue") or 0) > 0 then Places.PayATM() or Places.Nearest("ATM") else Places.Nearest("ATM")
		if at then App.Route(at) end
	end)


	local pay = New("Frame", { Name = "Pay", LayoutOrder = 2, BackgroundColor3 = CARD, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 52), Visible = false, Parent = scroll })
	Text("Pay for playing", 15, { FontFace = MEDIUM, Position = UDim2.fromOffset(16, 7), Size = UDim2.new(1, -132, 0, 20), Parent = pay })
	local payNext = Text("", 13, { TextColor3 = SOFT, Position = UDim2.fromOffset(16, 27), Size = UDim2.new(1, -132, 0, 17), Parent = pay })
	local payDue = Text("", 17, { FontFace = BOLD, TextXAlignment = App.Right, Position = UDim2.new(1, -106, 0, 0), Size = UDim2.new(0, 90, 1, 0), Parent = pay })
	local function DrawPay()
		local due, left = player:GetAttribute("PayDue"), player:GetAttribute("PayIn")
		pay.Visible = type(due) == "number" and type(left) == "number"
		if not pay.Visible then return end
		payNext.Text = if left > 0 then ("Next in %d min"):format(left) else "At an ATM"
		payDue.Text, payDue.TextColor3 = Money(due), if due > 0 then GREEN else SOFT
	end
	for _, name in { "PayDue", "PayIn" } do player:GetAttributeChangedSignal(name):Connect(DrawPay) end
	DrawPay()

	local heading = Text("Since you joined", 13, { LayoutOrder = 3, FontFace = BOLD, TextColor3 = SOFT, Size = UDim2.new(1, 0, 0, 36), Parent = scroll })
	New("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingTop = UDim.new(0, 6), Parent = heading })
	local statement = New("Frame", { LayoutOrder = 4, BackgroundColor3 = CARD, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll },
		{ New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })

	local payments: { Payment } = {}
	local sent: { Total: number, Who: string, At: number }? = nil
	local function DrawPayments()
		App.Clear(statement)
		for i, payment in payments do
			local into = payment.Amount > 0
			local row = New("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Parent = statement })
			local mark = New("Frame", { BackgroundColor3 = if into then RGB(219, 240, 228) else RGB(232, 236, 242), Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(36, 36), Parent = row }, { Corner(18) })
			Icon("Arrow", 18, if into then GREEN else SOFT, { Rotation = if into then -90 else 90, Parent = mark })
			Text(if payment.Who then "To " .. payment.Who elseif into then "Money in" else "Money out", 15, { FontFace = MEDIUM, Position = UDim2.fromOffset(62, 9),
				Size = UDim2.new(1, -164, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			Text(payment.Time, 13, { TextColor3 = SOFT, Position = UDim2.fromOffset(62, 29), Size = UDim2.new(1, -164, 0, 17), Parent = row })
			Text(if into then "+" .. Money(payment.Amount) else Money(payment.Amount), 15, { FontFace = BOLD, TextColor3 = if into then GREEN else INK, TextXAlignment = App.Right,
				Position = UDim2.new(1, -106, 0, 0), Size = UDim2.new(0, 90, 1, 0), Parent = row })
			if i < #payments then App.Line(LINE, { Position = UDim2.new(0, 62, 1, -1), Size = UDim2.new(1, -62, 0, 1), Parent = row }) end
		end
		if #payments > 0 then return end
		local empty = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 104), Parent = statement })
		Icon("Wallet", 30, RGB(160, 170, 186), { Position = UDim2.new(0.5, 0, 0, 38), Parent = empty })
		Text("No payments yet", 14, { TextColor3 = SOFT, TextXAlignment = App.Centre, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 20), Parent = empty })
	end

	local last: number? = nil
	local function Changed()
		local now = player:GetAttribute("BankBalance")
		if type(now) ~= "number" then return end
		balance.Text = Money(now)
		local by = if last then now - last else 0
		last = now
		if by == 0 then return end
		local mine = sent ~= nil and by == -sent.Total and os.clock() - sent.At < 10
		table.insert(payments, 1, { Amount = by, Time = App.Time(), At = os.clock(), Who = if mine then (sent :: any).Who else nil })
		if mine then sent = nil end
		if #payments > KEEP then table.remove(payments) end
		if App.Up("Bank") then DrawPayments() end
	end
	player:GetAttributeChangedSignal("BankBalance"):Connect(Changed)
	Changed()



	local function Header(view: any, title: string, back: () -> ()): any
		local bar = New("Frame", { BackgroundColor3 = NAVY, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 44), Parent = view })
		local key = App.Button({ Name = "Back", BackgroundColor3 = NAVY, Size = UDim2.fromOffset(48, 44), Parent = bar }, DEEP)
		Icon("Arrow", 20, App.White, { Parent = key })
		key.Activated:Connect(back)
		return Text(title, 17, { FontFace = BOLD, TextColor3 = App.White, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -60, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = bar })
	end
	Header(people, "Send to", function() Turn(account) end)
	local names = App.List({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), Parent = people })

	local to: Player? = nil
	local title = Header(amount, "", function() Turn(people) end)
	local box = New("TextBox", { Text = "", PlaceholderText = "$0", ClearTextOnFocus = false, FontFace = BOLD, TextSize = 46, TextColor3 = INK, PlaceholderColor3 = RGB(176, 184, 197),
		BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 0, 56), Parent = amount })
	local note = Text("", 14, { TextColor3 = SOFT, TextXAlignment = App.Centre, TextWrapped = true, Position = UDim2.fromOffset(16, 108), Size = UDim2.new(1, -32, 0, 34), Parent = amount })
	local chips = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 150), Size = UDim2.new(1, -32, 0, 44), Parent = amount })
	for i, value in CHIPS do
		local chip = App.Button({ BackgroundColor3 = CARD, Position = UDim2.new((i - 1) / #CHIPS, if i == 1 then 0 else 3, 0, 0), Size = UDim2.new(1 / #CHIPS, if i == 1 or i == #CHIPS then -3 else -6, 1, 0),
			Parent = chips }, LINE, { Corner(8), New("UIStroke", { Color = LINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
		Text(Money(value), 15, { FontFace = MEDIUM, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = chip })
		chip.Activated:Connect(function() box.Text = Money(value) end)
	end
	local go = App.Button({ Name = "Go", BackgroundColor3 = NAVY, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -32, 0, 48), Parent = amount }, DEEP, { Corner(8) })
	local goText = Text("Send", 17, { FontFace = BOLD, TextColor3 = App.White, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = go })

	local function Typed(): number?
		local value = tonumber((box.Text:gsub("[^%d%.]", "")))
		return value and math.floor(math.min(value, 1e9))
	end
	local function Fee(value: number): number return Hell.Price(math.ceil(value * FEE)) end
	local function Sum()
		local value = Typed()
		note.TextColor3 = SOFT
		note.Text = if value and value >= 1 then ("%s fee, %s in all"):format(Money(Fee(value)), Money(value + Fee(value))) else ("%d%% fee"):format(Hell.Price(FEE * 100))
		goText.Text = if value and value >= 1 then "Send " .. Money(value) else "Send"
	end
	box:GetPropertyChangedSignal("Text"):Connect(Sum)
	box.FocusLost:Connect(function()
		local value = Typed()
		if value and value >= 1 then box.Text = Money(value) end
	end)

	local tick = New("Frame", { BackgroundColor3 = GREEN, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(60, 60), Parent = done }, { Corner(30) })
	Icon("Check", 34, App.White, { Parent = tick })
	local doneSum = Text("", 30, { FontFace = BOLD, TextXAlignment = App.Centre, Position = UDim2.fromOffset(16, 104), Size = UDim2.new(1, -32, 0, 36), Parent = done })
	local doneTo = Text("", 15, { TextColor3 = SOFT, TextXAlignment = App.Centre, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 140), Size = UDim2.new(1, -32, 0, 22), Parent = done })
	local doneFee = Text("", 14, { TextColor3 = SOFT, TextXAlignment = App.Centre, Position = UDim2.fromOffset(16, 162), Size = UDim2.new(1, -32, 0, 20), Parent = done })
	local close = App.Button({ Name = "Done", BackgroundColor3 = CARD, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -32, 0, 48), Parent = done }, LINE,
		{ Corner(8), New("UIStroke", { Color = LINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	Text("Done", 17, { FontFace = BOLD, TextColor3 = NAVY, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = close })
	close.Activated:Connect(function() Turn(account) end)

	local sending = false
	go.Activated:Connect(function()
		if sending or not to then return end
		local value = Typed()
		if not value or value < 1 then
			note.Text, note.TextColor3 = "Type an amount first", RED
			return
		end
		local who = to
		sending = true
		goText.Text = "Sending"
		sent = { Total = value + Fee(value), Who = ShownAs.Name(who), At = os.clock() }
		local ok, success, message = pcall(remote.InvokeServer, remote, "Transfer", who.UserId, value)
		sending = false
		Sum()
		if ok and success then
			doneSum.Text, doneTo.Text, doneFee.Text = Money(value) .. " sent", "To " .. ShownAs.Name(who), Money(Fee(value)) .. " fee"
			box.Text = ""
			if top == amount then Turn(done) end
		else
			sent = nil
			note.Text, note.TextColor3 = if ok then message else "No signal. Try again", RED
		end
	end)

	local function DrawPeople()
		App.Clear(names)
		local others = Players:GetPlayers()
		table.sort(others, function(a, b) return ShownAs.Name(a):lower() < ShownAs.Name(b):lower() end)
		for i, other in others do
			if other == player then continue end
			local name = ShownAs.Name(other)
			local row = App.Button({ Name = name, LayoutOrder = i, BackgroundColor3 = CARD, Size = UDim2.new(1, 0, 0, 56), Parent = names }, LINE)
			App.Face(other.UserId, name, 36, LINE, NAVY, { Position = UDim2.fromOffset(16, 10), Parent = row })
			Text(name, 16, { FontFace = MEDIUM, Position = UDim2.fromOffset(64, 0), Size = UDim2.new(1, -100, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			Icon("Left", 15, SOFT, { Rotation = 180, Position = UDim2.new(1, -22, 0.5, 0), Parent = row })
			App.Line(LINE, { Position = UDim2.new(0, 64, 1, -1), Size = UDim2.new(1, -64, 0, 1), Parent = row })
			row.Activated:Connect(function()
				to, title.Text = other, "To " .. name
				Sum()
				Turn(amount)
			end)
		end
		if #others <= 1 then
			Text("Nobody else is here", 15, { TextColor3 = SOFT, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 120), Parent = names })
		end
	end
	send.Activated:Connect(function()
		DrawPeople()
		Turn(people)
	end)
	Players.PlayerAdded:Connect(function() if App.Up("Bank") and top == people then DrawPeople() end end)
	Players.PlayerRemoving:Connect(function(other)
		task.defer(function()
			if to == other then
				to = nil
				if top == amount and not sending then Turn(people) end
			end
			if App.Up("Bank") and top == people then DrawPeople() end
		end)
	end)

	return {
		Show = function()
			App.Go("Bank")
			scroll.CanvasPosition = Vector2.zero
			DrawPayments()
			Turn(account)
		end,
		Back = function(): boolean
			if top == account then return false end
			Turn(if top == amount then people else account)
			if top == people then DrawPeople() end
			return true
		end,
	}
end
