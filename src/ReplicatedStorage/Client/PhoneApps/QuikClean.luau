

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TvSize = require(script.Parent.Parent:WaitForChild("TvSize"))
local TweenService = game:GetService("TweenService")

local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PhoneWash")

local RGB = Color3.fromRGB
local PAGE, WHITE, TEAL, TEAL_DOWN = RGB(222, 243, 242), Color3.new(1, 1, 1), RGB(0, 110, 118), RGB(0, 82, 90)
local INK, SOFT, STEEL, GLASS = RGB(12, 56, 62), RGB(66, 104, 108), RGB(188, 210, 212), RGB(24, 52, 60)
local WATER, OFF, RED, GREEN = RGB(44, 168, 178), RGB(110, 146, 150), RGB(178, 36, 44), RGB(12, 110, 72)
local SPIN = TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local SUDS = { { 0.27, 0.76, 0.09 }, { 0.47, 0.88, 0.12 }, { 0.69, 0.79, 0.08 }, { 0.84, 0.62, 0.06 }, { 0.15, 0.6, 0.05 } }

return function(App: any)
	local New, Corner = App.New, App.Corner
	local ROUND, HEAVY = App.Font("Nunito", Enum.FontWeight.SemiBold), App.Font("Nunito", Enum.FontWeight.Heavy)
	local Text = App.Writer(ROUND, INK)

	local page = App.Screen("QuikClean", PAGE, PAGE)
	App.Splash("QuikClean", TEAL, function(cover)
		Text("QuikClean", 40, { FontFace = HEAVY, TextColor3 = WHITE, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, -26), Size = UDim2.new(1, 0, 0, 52), Parent = cover })
		for i, sud in { { -92, -52, 26 }, { 70, -74, 40 }, { 104, 44, 18 }, { -70, 58, 34 }, { -30, -86, 12 } } do
			New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.65 + i * 0.04, AnchorPoint = App.Middle, Position = UDim2.new(0.5, sud[1], 0.5, sud[2]), Size = UDim2.fromOffset(sud[3], sud[3]), Parent = cover },
				{ Corner(sud[3] // 2) })
		end
	end)

	Text("QuikClean", 24, { FontFace = HEAVY, TextColor3 = TEAL, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 0, 34), Parent = page })

	local ring = New("Frame", { BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0), Parent = page }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), New("UIStroke", { Color = STEEL }) })
	local waterline = New("UIGradient", { Rotation = 90 })
	local door = New("Frame", { BackgroundColor3 = WHITE, AnchorPoint = App.Middle, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), Parent = ring }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }), waterline })
	local drum = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = door })
	for _, sud in SUDS do
		New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, AnchorPoint = App.Middle, Position = UDim2.fromScale(sud[1], sud[2]), Size = UDim2.fromScale(sud[3], sud[3]), Parent = drum },
			{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	local count = Text("0", 58, { FontFace = HEAVY, TextColor3 = WHITE, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = door })
	local word = Text("", 18, { FontFace = HEAVY, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 24), Parent = page })
	local rates = Text("", 15, { TextColor3 = SOFT, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 20), Parent = page })

	local send, Paint = App.Button({ Name = "Send", BackgroundColor3 = TEAL, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -32, 0, 48), Parent = page }, TEAL_DOWN, { Corner(24) })
	send:SetAttribute("PadFirst", true)
	local sendText = Text("", 18, { FontFace = HEAVY, TextColor3 = WHITE, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = send })
	local status = Text("", 16, { TextColor3 = SOFT, TextWrapped = true, TextXAlignment = App.Centre, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -62), Size = UDim2.new(1, -32, 0, 38), Parent = page })

	local short, told = false, 0
	local function Tell(text: string, colour: Color3?): ()
		told += 1
		local mine = told
		status.Text, status.TextColor3 = text, colour or SOFT
		rates.Visible = text == "" or not short
		if text ~= "" then task.delay(8, function() if told == mine then Tell("") end end) end
	end
	local function Fit()
		local room = page.AbsoluteSize.Y / TvSize.Inside(page)
		local size = math.clamp(room - 214, 84, 210)
		local top = 42 + math.max(0, room - 214 - size) // 2
		ring.Size, ring.Position = UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, top)
		word.Position, rates.Position = UDim2.fromOffset(0, top + size + 8), UDim2.fromOffset(0, top + size + 32)
		count.TextSize = if size < 110 then 38 else 58
		short = top + size + 52 > room - 100
	end
	page:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)
	Fit()

	local function Fill(share: number)
		local top = 1 - math.clamp(share, 0.02, 0.98)
		waterline.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GLASS), ColorSequenceKeypoint.new(top, GLASS), ColorSequenceKeypoint.new(top + 0.01, WATER), ColorSequenceKeypoint.new(1, WATER) })
		drum.Visible = share > 0.3
	end
	Fill(0)
	local info: any, readyAt, washing = nil, 0, false
	local function Say()
		if washing then
			sendText.Text = "Cleaning"
			return
		end
		local wait, going = math.ceil(readyAt - os.clock()), if info then math.min(info.Bundles, info.Max) else 0
		if wait > 0 then sendText.Text = ("Wait %d:%02d"):format(wait // 60, wait % 60)
		elseif going == 0 then sendText.Text = "No dirty cash"
		else sendText.Text = ("Clean %d for ~%s"):format(going, App.Money(going * info.Rate)) end
		local ready = wait <= 0 and going > 0
		Paint(if ready then TEAL else OFF, if ready then TEAL_DOWN else OFF)
	end
	local function ShowWash()
		local ok, new = pcall(remote.InvokeServer, remote, "Info")
		if not ok or type(new) ~= "table" then return end
		info, readyAt = new, os.clock() + new.Wait
		count.Text, word.Text = tostring(info.Bundles), if info.Bundles == 1 then "bundle of dirty cash" else "bundles of dirty cash"
		rates.Text = ("~$%d a bundle. Laundromats ~$%d"):format(info.Rate, info.Best)
		Fill(if info.Bundles == 0 then 0 else 0.35 + 0.45 * math.min(info.Bundles, info.Max) / info.Max)
		Say()
	end
	Say()
	task.spawn(function()
		local i = 0
		while true do
			i += 1
			task.wait(1)
			if not App.Up("QuikClean") or washing then continue end
			if i % 5 == 0 then ShowWash() else Say() end
		end
	end)

	send.Activated:Connect(function()
		if washing or not info or info.Bundles == 0 or readyAt > os.clock() then return end
		washing = true
		Tell("")
		Say()
		local spin = TweenService:Create(drum, SPIN, { Rotation = 1080 })
		spin:Play()
		local ok, success, message = pcall(remote.InvokeServer, remote, "Send")
		washing = false
		spin:Cancel()
		drum.Rotation = 0
		Tell(if ok then message or "" else "No signal. Try again", if ok and success then GREEN else RED)
		ShowWash()
	end)

	return {
		Show = function()
			if not washing then Tell("") end
			App.Go("QuikClean")
			ShowWash()
		end,
	}
end
