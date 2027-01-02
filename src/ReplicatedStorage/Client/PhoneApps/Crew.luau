

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local ActionRF, StateRE = remotes:WaitForChild("Crew"), remotes:WaitForChild("CrewState")
local player = Players.LocalPlayer

local RGB = Color3.fromRGB
local WINE, DARK, LIFT, LIFT_DOWN = RGB(62, 14, 26), RGB(44, 9, 18), RGB(88, 26, 40), RGB(112, 38, 54)
local BONE, SOFT, INK = RGB(243, 232, 214), RGB(206, 172, 166), RGB(48, 12, 20)
local BONE_DOWN = RGB(214, 200, 178)
local STATUS = {
	Alive = { "Alive", RGB(142, 222, 132) },
	Downed = { "Down", RGB(246, 212, 84) },
	Dead = { "Dead", RGB(255, 134, 122) },
	Away = { "Away", RGB(170, 128, 128) },
}
local SEATS, SEAT_H = 8, 84
local ORDER = { Alive = 1, Downed = 2, Dead = 3, Away = 4 }

return function(App: any)
	local New, Corner, Icon = App.New, App.Corner, App.Icon
	local WIDE, WIDER = App.Font("BuilderExtended"), App.Font("BuilderExtended", Enum.FontWeight.Bold)
	local BODY, BODY_BOLD = App.Font("BuilderSans", Enum.FontWeight.Medium), App.Font("BuilderSans", Enum.FontWeight.Bold)
	local NARROW = App.Font("RobotoCondensed")
	local Text = App.Writer(BODY, BONE)

	local page = App.Screen("Crew", WINE, WINE)
	App.Splash("Crew", BONE, function(cover)
		Text("ROLL", 46, { FontFace = WIDER, TextColor3 = WINE, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, -46), Size = UDim2.new(1, 0, 0, 46), Parent = cover })
		Text("CALL", 46, { FontFace = WIDER, TextColor3 = WINE, TextXAlignment = App.Centre, Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 46), Parent = cover })
	end)

	local crew, start, invite = App.View(page, "Crew"), App.View(page, "Start"), App.View(page, "Invite")
	local state: any = nil
	local Refresh: () -> ()

	local busy = false
	local says: { any } = {}
	local function Say(text: string)
		for _, label in says do
			label.Text, label.Visible = text, text ~= ""
			if text ~= "" and label.Parent:IsA("ScrollingFrame") then label.Parent.CanvasPosition = Vector2.zero end
		end
	end
	local function Act(action: string, value: any): boolean
		if busy then return false end
		busy = true
		Say("")
		local ok, problem = pcall(ActionRF.InvokeServer, ActionRF, action, value)
		busy = false
		if not ok then Say("No signal. Try again") elseif problem then Say(problem) end
		return ok and not problem
	end
	local function Problem(props: { [string]: any })
		props.TextColor3, props.TextWrapped, props.Visible = STATUS.Dead[2], true, false
		table.insert(says, Text("", 14, props))
	end



	local startScroll = App.List({ Parent = start })
	local startBody = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 252), Parent = startScroll })
	Text("Roll Call", 24, { FontFace = WIDER, Position = UDim2.fromOffset(18, 4), Size = UDim2.new(1, -36, 0, 34), Parent = startBody })

	for i = 0, SEATS - 1 do
		New("Frame", { BackgroundTransparency = 1, Position = UDim2.new((i % 4) / 4, 16, 0, 50 + i // 4 * 44), Size = UDim2.fromOffset(36, 36), Parent = startBody },
			{ Corner(18), New("UIStroke", { Color = if i == 0 then BONE else LIFT_DOWN, Thickness = 2 }) })
	end
	App.Face(player.UserId, ShownAs.Name(player), 32, LIFT, BONE, { Position = UDim2.fromOffset(18, 52), Parent = startBody })
	local box = New("TextBox", { Text = "", PlaceholderText = "Crew name", ClearTextOnFocus = false, FontFace = BODY, TextSize = 17, TextColor3 = BONE, PlaceholderColor3 = SOFT, BackgroundColor3 = DARK,
		Position = UDim2.fromOffset(16, 144), Size = UDim2.new(1, -32, 0, 46), TextXAlignment = App.Left, Parent = startBody }, { Corner(4), New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }) })
	local create = App.Button({ Name = "Start", BackgroundColor3 = BONE, Position = UDim2.fromOffset(16, 198), Size = UDim2.new(1, -32, 0, 46), Parent = startBody }, BONE_DOWN, { Corner(4) })
	local createText = Text("Start a crew", 17, { FontFace = BODY_BOLD, TextColor3 = INK, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = create })
	Problem({ TextXAlignment = App.Right, Position = UDim2.fromOffset(112, 4), Size = UDim2.new(1, -128, 0, 36), Parent = startBody })
	create.Activated:Connect(function()
		createText.Text = "Starting"
		if Act("Create", box.Text) then box.Text = "" end
		if not busy then createText.Text = "Start a crew" end
	end)



	local scroll = App.List({ Parent = crew })
	local head = New("Frame", { LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), Parent = scroll })
	local crewName = Text("", 20, { FontFace = WIDER, Position = UDim2.fromOffset(18, 4), Size = UDim2.new(1, -88, 0, 34), TextTruncate = Enum.TextTruncate.AtEnd, Parent = head })
	local count = Text("", 15, { FontFace = WIDE, TextColor3 = SOFT, TextXAlignment = App.Right, Position = UDim2.new(1, -66, 0, 4), Size = UDim2.fromOffset(48, 34), Parent = head })
	Problem({ LayoutOrder = 2, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 34), Parent = scroll })
	local grid = New("Frame", { LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, SEAT_H * 2 + 4), Parent = scroll })

	local picked: number? = nil
	local invited = false
	local seats = {}
	for i = 0, SEATS - 1 do
		local seat = App.Button({ Name = "Seat" .. i + 1, BackgroundColor3 = WINE, Position = UDim2.new((i % 4) / 4, 1, 0, i // 4 * (SEAT_H + 4)), Size = UDim2.new(0.25, -2, 0, SEAT_H), Parent = grid }, LIFT, { Corner(6) })
		local face = New("ImageLabel", { BackgroundColor3 = LIFT, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(44, 44), Parent = seat }, { Corner(22) })
		local ring = New("UIStroke", { Thickness = 2.5, Parent = face })
		local plus = Icon("Plus", 18, SOFT, { Parent = face })
		local star = Text("★", 15, { TextXAlignment = App.Centre, AnchorPoint = App.Middle, Position = UDim2.new(0.5, 19, 0, 9), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 0, BackgroundColor3 = WINE, Parent = seat })
		Corner(9).Parent = star
		local name = Text("", 16, { FontFace = NARROW, TextXAlignment = App.Centre, Position = UDim2.fromOffset(1, 51), Size = UDim2.new(1, -2, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = seat })
		local word = Text("", 12, { TextXAlignment = App.Centre, Position = UDim2.fromOffset(1, 66), Size = UDim2.new(1, -2, 0, 15), Parent = seat })
		seats[i + 1] = { Button = seat, Face = face, Ring = ring, Plus = plus, Star = star, Name = name, Word = word, Id = nil :: number? }
		seat.Activated:Connect(function()
			picked = seats[i + 1].Id
			if not picked and state and state.Leader == player.UserId then invited = true end
			Say("")
			Refresh()
		end)
	end

	local split = App.Button({ Name = "Split", LayoutOrder = 4, BackgroundColor3 = DARK, Size = UDim2.new(1, 0, 0, 48), Parent = scroll }, LIFT)
	Text("Money split", 16, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -90, 1, 0), Parent = split })
	local switch = New("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(44, 24), Parent = split }, { Corner(12) })
	local knob = New("Frame", { BackgroundColor3 = BONE, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), Parent = switch }, { Corner(9) })
	local splitWord = Text("", 15, { TextColor3 = SOFT, TextXAlignment = App.Right, Position = UDim2.new(1, -118, 0, 0), Size = UDim2.new(0, 48, 1, 0), Parent = split })
	split.Activated:Connect(function() if state and state.Leader == player.UserId then Act("Split", not state.Split) end end)
	local leave = App.Button({ Name = "Leave", LayoutOrder = 5, BackgroundColor3 = WINE, Size = UDim2.new(1, 0, 0, 46), Parent = scroll }, LIFT)
	local leaveText = Text("", 16, { TextColor3 = STATUS.Dead[2], Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, 0), Parent = leave })
	local sure = false
	leave.Activated:Connect(function()
		if not sure then
			sure = true
			Refresh()
			task.delay(4, function()
				sure = false
				Refresh()
			end)
			return
		end
		sure = false
		Act("Leave")
	end)


	local sheet = New("Frame", { Name = "Sheet", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = crew })
	local shade = New("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.4, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = sheet })
	local panel = New("Frame", { Active = true, BackgroundColor3 = BONE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 156), Parent = sheet })
	local sheetFace = New("ImageLabel", { BackgroundColor3 = BONE_DOWN, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(60, 60), Parent = panel }, { Corner(30) })
	local sheetName = Text("", 19, { FontFace = BODY_BOLD, TextColor3 = INK, Position = UDim2.fromOffset(92, 20), Size = UDim2.new(1, -108, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
	local sheetWord = Text("", 15, { TextColor3 = RGB(110, 62, 66), Position = UDim2.fromOffset(92, 46), Size = UDim2.new(1, -108, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
	local find = App.Button({ Name = "Find", BackgroundColor3 = WINE, Position = UDim2.fromOffset(16, 94), Parent = panel }, LIFT_DOWN, { Corner(4) })
	Text("Route", 16, { FontFace = BODY_BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = find })
	local kick = App.Button({ Name = "Kick", BackgroundColor3 = BONE, Position = UDim2.new(0.5, 4, 0, 94), Size = UDim2.new(0.5, -20, 0, 46), Parent = panel }, BONE_DOWN,
		{ Corner(4), New("UIStroke", { Color = RGB(150, 40, 48), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	Text("Kick", 16, { FontFace = BODY_BOLD, TextColor3 = RGB(150, 40, 48), TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = kick })
	local lead = App.Button({ Name = "Lead", BackgroundColor3 = BONE_DOWN, Size = UDim2.new(1, -32, 0, 46), Parent = panel }, BONE, { Corner(4) })
	local leadText = Text("", 16, { FontFace = BODY_BOLD, TextColor3 = INK, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = lead })
	local leading: number? = nil
	for _, object in sheet:GetDescendants() do
		if object:IsA("GuiObject") then object.ZIndex = if object == shade then 2 else 3 end
	end
	local function CloseSheet()
		picked, leading = nil, nil
		Refresh()
	end
	shade.Activated:Connect(CloseSheet)
	local function Picked(): any
		for _, member in if state then state.Members else {} do if member.Id == picked then return member end end
		return nil
	end
	find.Activated:Connect(function()
		local mate = Picked()
		if mate and mate.X then App.Route(Vector2.new(mate.X, mate.Z)) end
	end)
	kick.Activated:Connect(function()
		local mate = Picked()
		CloseSheet()
		if mate then Act("Kick", mate.Id) end
	end)

	lead.Activated:Connect(function()
		local mate = Picked()
		if not mate then return end
		if leading ~= mate.Id then
			leading = mate.Id
			Refresh()
			return
		end
		CloseSheet()
		Act("Lead", mate.Id)
	end)



	local bar = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), Parent = invite })
	local back = App.Button({ Name = "Back", BackgroundColor3 = WINE, Size = UDim2.fromOffset(50, 46), Parent = bar }, LIFT)
	Icon("Arrow", 21, BONE, { Parent = back })
	Text("Invite", 19, { FontFace = WIDER, Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -60, 1, 0), Parent = bar })
	Problem({ Position = UDim2.new(0, 18, 1, -38), Size = UDim2.new(1, -36, 0, 34), Parent = invite })
	local names = App.List({ Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -86), Parent = invite })
	local function DrawInvites()
		App.Clear(names)
		local n = 0
		for _, other in Players:GetPlayers() do
			if other == player or other:GetAttribute("CrewId") then continue end
			n += 1
			local name = ShownAs.Name(other)
			local row = App.Button({ Name = name, LayoutOrder = n, BackgroundColor3 = WINE, Size = UDim2.new(1, 0, 0, 58), Parent = names }, LIFT)
			App.Face(other.UserId, name, 38, LIFT, BONE, { Position = UDim2.fromOffset(18, 10), Parent = row })
			Text(name, 16, { Position = UDim2.fromOffset(68, 10), Size = UDim2.new(1, -124, 0, 21), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			Text("Level " .. ShopCatalog.ShownLevel(other), 13, { TextColor3 = SOFT, Position = UDim2.fromOffset(68, 31), Size = UDim2.new(1, -124, 0, 17), Parent = row })
			local mark = Icon("AddPerson", 24, BONE, { Position = UDim2.new(1, -32, 0.5, 0), Parent = row })
			row.Activated:Connect(function()
				if Act("Invite", other) then App.SetIcon(mark, "Check") end
			end)
		end
		if n == 0 then Text("Nobody without a crew", 16, { TextColor3 = SOFT, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 90), Parent = names }) end
	end
	local function CloseInvites()
		invited = false
		Refresh()
	end
	back.Activated:Connect(CloseInvites)



	function Refresh()
		if App.Current() ~= "Crew" then return end
		local view = if not state then start elseif invited then invite else crew
		if not view.Visible then
			App.Turn(page, view)
			if view == invite then DrawInvites() end
		end
		if not state or view == invite then return end
		local leader = state.Leader == player.UserId
		crewName.Text, count.Text = state.Name, ("%d/%d"):format(#state.Members, state.Max)
		local members = table.clone(state.Members)
		table.sort(members, function(a, b)
			if a.Leader ~= b.Leader then return a.Leader end
			if a.Status ~= b.Status then return (ORDER[a.Status] or 9) < (ORDER[b.Status] or 9) end
			return a.Name < b.Name
		end)
		for i, seat in seats do
			local member = members[i]
			local status = member and STATUS[member.Status]
			seat.Id = member and member.Id
			seat.Face.Image = if member then ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(member.Id) else ""
			seat.Face.ImageTransparency = if member and member.Status == "Away" then 0.55 else 0
			seat.Face.BackgroundTransparency = if member then 0 else 1
			seat.Ring.Color = if status then status[2] else LIFT_DOWN
			seat.Star.Visible = member ~= nil and member.Leader == true
			seat.Plus.Visible = not member and leader
			seat.Name.Text = if member then member.Name elseif leader then "Invite" else ""
			seat.Name.TextColor3 = if member then BONE else SOFT
			seat.Word.Text, seat.Word.TextColor3 = if status then status[1] else "", if status then status[2] else SOFT
			local can = member ~= nil or leader
			seat.Button.Interactable = can
			seat.Button.Visible = i <= state.Max
		end
		split.Interactable = leader
		splitWord.Text = if state.Split then "On" else "Off"
		switch.BackgroundColor3 = if state.Split then RGB(46, 134, 74) else LIFT_DOWN
		knob.Position = UDim2.fromOffset(if state.Split then 23 else 3, 3)
		leaveText.Text = if sure then "Sure?" elseif leader then "Disband the crew" else "Leave the crew"

		local mate = Picked()
		local new = mate ~= nil and not sheet.Visible
		sheet.Visible = mate ~= nil

		for _, seat in seats do seat.Button.Selectable = seat.Button.Interactable and not mate end
		split.Selectable, leave.Selectable = leader and not mate, not mate
		if not mate then return end
		sheetFace.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(mate.Id)
		sheetName.Text = mate.Name
		local far = mate.Id ~= player.UserId and mate.X and App.Far(Vector2.new(mate.X, mate.Z))
		local status = STATUS[mate.Status]
		sheetWord.Text = (if mate.Leader then "Leader, " else "") .. (if status then status[1]:lower() else "") .. (if far then ", " .. far .. " away" else "")
		sheetWord.Text = sheetWord.Text:sub(1, 1):upper() .. sheetWord.Text:sub(2)
		find.Visible = far ~= nil and far ~= false
		kick.Visible = leader and mate.Id ~= player.UserId
		find.Size = if kick.Visible then UDim2.new(0.5, -20, 0, 46) else UDim2.new(1, -32, 0, 46)
		kick.Position = if find.Visible then UDim2.new(0.5, 4, 0, 94) else UDim2.fromOffset(16, 94)
		lead.Visible = kick.Visible
		lead.Position = UDim2.fromOffset(16, 148)
		leadText.Text = if leading == mate.Id then "Sure?" else "Make leader"
		panel.Size = UDim2.new(1, 0, 0, if kick.Visible then 210 elseif find.Visible then 156 else 92)
		if new and GuiService.SelectedObject then GuiService.SelectedObject = if find.Visible then find elseif kick.Visible then kick else nil end
	end

	StateRE.OnClientEvent:Connect(function(kind: string, data: any)
		if kind ~= "State" then return end
		state = data
		if not state then picked, invited, sure = nil, false, false end
		if App.Up("Crew") then Refresh() end
	end)
	local function People() if App.Up("Crew") and invite.Visible then DrawInvites() end end
	Players.PlayerAdded:Connect(People)
	Players.PlayerRemoving:Connect(function() task.defer(People) end)

	return {
		Show = function()
			picked, invited, sure = nil, false, false
			Say("")
			App.Go("Crew")
			Refresh()
		end,
		Back = function(): boolean
			if picked then CloseSheet() return true end
			if invited then CloseInvites() return true end
			return false
		end,
	}
end
