



local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local GuideGoals = require(script.Parent:WaitForChild("GuideGoals"))
local GuideRing = require(script.Parent:WaitForChild("GuideRing"))
local GuideSteps = require(script.Parent:WaitForChild("GuideSteps"))
local WikiMenu = require(script.Parent:WaitForChild("WikiMenu"))

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("TutorialStep")


local PAPER, PRESS, INK, LIFT = Color3.fromRGB(250, 220, 208), Color3.fromRGB(240, 196, 180), Color3.fromRGB(31, 27, 38), Color3.fromRGB(62, 55, 74)
local CORAL, CORAL_DOWN, SOFT, PALE = Color3.fromRGB(255, 122, 92), Color3.fromRGB(214, 88, 62), Color3.fromRGB(112, 78, 74), Color3.fromRGB(202, 190, 198)
local STOP = 52
local JOB = GuideSteps.JOB
local Step = GuideSteps.Step
local HINTS = { "Box delivery", "At the truck", "Follow the map", "Mo' Guns & Ammo", "Aim at the clerk", "Bottom Dollar Cleaning", "Out of the washer", "Pay in at an ATM", "Bin at the laundromat" }
local SKIP_WIDTH, GUIDE_WIDTH = 84, 62

return function(kit: any)
	local App, New, Corner, Icon = kit.App, kit.New, kit.Corner, kit.App.Icon
	local PLAIN, BOLD, BLACK = App.Font("Montserrat", Enum.FontWeight.Medium), App.Font("Montserrat", Enum.FontWeight.Bold), App.Font("Montserrat", Enum.FontWeight.Heavy)
	local Text = App.Writer(PLAIN, INK)
	local page = App.Screen("Guide", PAPER, INK, PAPER)
	App.Splash("Guide", PAPER, function(cover)

		New("Frame", { BackgroundColor3 = INK, BorderSizePixel = 0, AnchorPoint = App.Middle, Position = UDim2.new(0.5, 0, 0.5, -24), Size = UDim2.fromOffset(110, 6), Parent = cover })
		for x, colour in { [-55] = PAPER, [55] = CORAL } do
			New("Frame", { BackgroundColor3 = colour, AnchorPoint = App.Middle, Position = UDim2.new(0.5, x, 0.5, -24), Size = UDim2.fromOffset(26, 26), Parent = cover }, { Corner(13), New("UIStroke", { Color = INK, Thickness = 5 }) })
		end
		Text("Brimsdon Guide", 24, { FontFace = BLACK, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, 8), Size = UDim2.new(1, 0, 0, 34), Parent = cover })
	end)
	local list = App.List({ Parent = page })


	local head = New("Frame", { LayoutOrder = 1, BackgroundColor3 = INK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 44), Parent = list })
	Text("Brimsdon Guide", 16, { FontFace = BLACK, TextColor3 = PAPER, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -90, 1, 0), Parent = head })
	local wiki = App.Button({ Name = "Wiki", BackgroundColor3 = INK, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(64, 44), Parent = head }, LIFT)
	Text("Wiki", 15, { FontFace = BOLD, TextColor3 = CORAL, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = wiki })

	local card = New("Frame", { Name = "Now", LayoutOrder = 2, BackgroundColor3 = INK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = list }, {
		New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 16) }),
	})
	local track = New("Frame", { LayoutOrder = 0, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 12), Parent = card })
	local pieces = {}
	for i = 1, GuideSteps.COUNT do
		pieces[i] = New("Frame", { BorderSizePixel = 0, Position = UDim2.new((i - 1) / GuideSteps.COUNT, if i == 1 then 0 else 2, 0, 0), Size = UDim2.new(1 / GuideSteps.COUNT, if i == 1 or i == GuideSteps.COUNT then -2 else -4, 0, 4), Parent = track })
	end
	local top = New("Frame", { LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), Parent = card })
	local tag = Text("", 13, { Size = UDim2.new(1, 0, 0, 16), FontFace = BOLD, TextColor3 = CORAL, Parent = top })
	local title = Text("", 23, { Position = UDim2.fromOffset(0, 17), Size = UDim2.new(1, 0, 0, 30), FontFace = BLACK, TextColor3 = App.White, TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
	local how = App.Button({ Name = "Guide", BackgroundColor3 = LIFT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(GUIDE_WIDTH, 44), Parent = top }, SOFT, { Corner(6) })
	Text("Guide", 15, { FontFace = BOLD, TextColor3 = App.White, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = how })
	local hint = Text("", 16, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 20), TextColor3 = PALE, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	local gap = New("Frame", { LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 8), Parent = card })
	local buttons = New("Frame", { LayoutOrder = 5, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), Parent = card })
	local go, colourGo = App.Button({ Name = "Go", BackgroundColor3 = CORAL, Size = UDim2.fromScale(1, 1), Parent = buttons }, CORAL_DOWN, { Corner(6) })
	local goText = Text("", 18, { FontFace = BLACK, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = go })
	go:SetAttribute("PadFirst", true)

	local skip = App.Button({ Name = "Skip", BackgroundColor3 = LIFT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, SKIP_WIDTH, 1, 0), Parent = buttons }, SOFT, { Corner(6) })
	local skipText = Text("Skip", 15, { FontFace = BOLD, TextColor3 = App.White, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = skip })

	local function GoTo(goal: GuideGoals.Goal)
		if ShopCatalog.PlayerLevel(player) < goal.Level then return end
		local menu = goal.Now().Menu
		if menu then
			kit.Run(menu)
		elseif GuideSteps.Go(goal) then
			kit.Close()
		else
			hint.Text, hint.Visible = "None found", true
			list.CanvasPosition = Vector2.zero
		end
	end

	local function OpenWiki(article: string?, part: string?)
		kit.Close()
		WikiMenu.Open(article, part)
	end
	wiki.Activated:Connect(function() OpenWiki() end)


	New("Frame", { LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 8), Parent = list })
	local rows = {}
	for i, goal in GuideGoals do
		local row = New("Frame", { Name = goal.Key, LayoutOrder = 3 + i, BackgroundColor3 = PAPER, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, STOP), Parent = list })
		local first, last = i == 1, i == #GuideGoals
		New("Frame", { BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.new(0, 26, if first then 0.5 else 0, 0), Size = UDim2.new(0, 4, if first or last then 0.5 else 1, 0), Parent = row })
		local stop = New("Frame", { AnchorPoint = App.Middle, Position = UDim2.new(0, 28, 0.5, 0), Size = UDim2.fromOffset(18, 18), Parent = row }, { Corner(9), New("UIStroke", { Color = INK, Thickness = 4 }) })
		local tick = Icon("Check", 15, PAPER, { Parent = stop })
		local name = Text(goal.Text, 16, { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -164, 1, 0), FontFace = BOLD, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local page = App.Button({ Name = "Guide", BackgroundColor3 = PRESS, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -60, 0.5, 0), Size = UDim2.fromOffset(54, 44), Parent = row }, CORAL, { Corner(6) })
		Text("Guide", 14, { FontFace = BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = page })
		page.Activated:Connect(function() OpenWiki(goal.Article, goal.Part) end)
		local route = App.Button({ Name = "Route", BackgroundColor3 = CORAL, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(44, 44), Parent = row }, CORAL_DOWN, { Corner(6) })
		Icon("Arrow", 19, INK, { Rotation = 180, Parent = route })
		route.Activated:Connect(function() GoTo(goal) end)
		local level = Text("Lv " .. goal.Level, 14, { TextColor3 = SOFT, TextXAlignment = App.Centre, Position = UDim2.new(1, -56, 0, 0), Size = UDim2.new(0, 48, 1, 0), Parent = row })
		rows[goal.Key] = { Name = name, Stop = stop, Tick = tick, Level = level, Route = route }
	end
	local foot = New("Frame", { LayoutOrder = 100, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 68), Parent = list })
	local replay = App.Button({ Name = "Replay", BackgroundColor3 = PAPER, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 46), Parent = foot }, PRESS,
		{ Corner(6), New("UIStroke", { Color = INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	Text("Replay", 16, { FontFace = BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = replay })

	local nextGoal: GuideGoals.Goal?, ready = nil, false
	local article: string?, part: string? = nil, nil
	how.Activated:Connect(function() OpenWiki(article, part) end)


	local function Point()
		local at, step = player:GetAttribute("PhonePage"), Step()
		local button: GuiObject? = nil
		if at == "Guide" then
			if step == JOB then button = go end
		elseif at == "Home" then
			if step == JOB then button = kit.Home.Find("Guide") end
		end
		local on = GuideRing.On()
		if button then
			if on == button then return end
			GuideRing.Ring(button)
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = button end
		elseif on and on:IsDescendantOf(kit.Screen) then
			GuideRing.Clear()
		end
	end

	local function Show()
		local step, hidden = Step(), player:GetAttribute("TutorialHidden") == true
		local level = ShopCatalog.PlayerLevel(player)
		local done: { [string]: boolean } = {}
		for key in (player:GetAttribute("GoalsDone") or ""):gmatch("[^,]+") do done[key] = true end

		nextGoal, ready = nil, false
		if step == 0 and not hidden then nextGoal, ready = GuideSteps.NextGoal() end

		card.Visible = player:GetAttribute("TutorialStep") ~= nil
		local locked = nextGoal ~= nil and not ready
		hint.Text = ""
		article, part = nextGoal and nextGoal.Article, nextGoal and nextGoal.Part
		if hidden then
			tag.Text, title.Text = "SKIPPED", "Tutorial"
		elseif step > 0 then
			tag.Text = ("STEP %d OF %d"):format(step, GuideSteps.COUNT)
			local need = GuideSteps.Need(step)
			title.Text, hint.Text = GuideSteps.Title(need), HINTS[need]
			article, part = GuideSteps.Pages[need][1], GuideSteps.Pages[need][2]
		else
			tag.Text = if nextGoal then "NEXT" else "GOALS"
			title.Text = if nextGoal then nextGoal.Now().Text else "All done"
			if nextGoal and title.Text ~= nextGoal.Text then hint.Text = nextGoal.Text end
		end
		hint.Visible = hint.Text ~= ""
		how.Visible = article ~= nil
		track.Visible = step > 0
		for i, piece in pieces do piece.BackgroundColor3 = if i <= step then CORAL else LIFT end
		title.Size = UDim2.new(1, if how.Visible then -GUIDE_WIDTH - 8 else 0, 0, 28)
		go.Visible = hidden or step > 0 or nextGoal ~= nil
		skip.Visible = step > 0 or GuideSteps.Offered() ~= nil
		skipText.Text = if step > 0 then GuideSteps.SkipText() else "Hide"
		go.Size = UDim2.new(1, if skip.Visible then -SKIP_WIDTH - 8 else 0, 1, 0)
		gap.Visible, buttons.Visible = go.Visible, go.Visible
		goText.Text = if hidden then "Resume" elseif locked then "Level " .. (nextGoal :: GuideGoals.Goal).Level
			elseif nextGoal then GuideSteps.Button(nextGoal) elseif step == JOB then "Start" else "Show me"
		colourGo(if locked then LIFT else CORAL, if locked then LIFT else CORAL_DOWN)
		goText.TextColor3 = if locked then PALE else INK

		for _, goal in GuideGoals do
			local row = rows[goal.Key]
			local open, over = level >= goal.Level, done[goal.Key] == true
			row.Name.TextColor3 = if open and not over then INK else SOFT
			row.Stop.BackgroundColor3 = if over then INK elseif goal == nextGoal then CORAL else PAPER
			row.Tick.Visible = over
			row.Level.Visible = not open and not over
			row.Route.Visible = open and not over
		end
		foot.Visible = step == 0 and not hidden and player:GetAttribute("TutorialFinished") == true
		Point()
	end

	go.Activated:Connect(function()
		local step = Step()
		if player:GetAttribute("TutorialHidden") then
			remote:FireServer("Resume")
		elseif step == 0 then
			if nextGoal then GoTo(nextGoal) end
		else
			if step == JOB then remote:FireServer("Go") end
			kit.Close()
		end
	end)
	skip.Activated:Connect(function()
		if Step() > 0 then
			GuideSteps.Skip()
			task.delay(3.1, Show)
		else
			GuideSteps.PutAway()
			if GuiService.SelectedObject == skip then GuiService.SelectedObject = go end
		end
		Show()
	end)
	replay.Activated:Connect(function()
		remote:FireServer("Replay")
		list.CanvasPosition = Vector2.zero
	end)

	for _, name in { "TutorialStep", "TutorialHidden", "TutorialFinished", "TutorialStuck", "GoalsDone", "GoalsPutAway", "CarryingCrate", "LaundryStage", "BankBalance", "XP", "PhonePage" } do
		player:GetAttributeChangedSignal(name):Connect(Show)
	end
	Show()

	return {

		Wanted = function(): boolean
			local step = Step()
			return step == JOB or (step > 0 and player:GetAttribute("TutorialStuck") == true)
		end,
	}
end
